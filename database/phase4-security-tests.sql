USE payroll_attendance;
-- Database-level roles. Execute as a MySQL administrator.
CREATE ROLE IF NOT EXISTS 'payroll_hr_role';
CREATE ROLE IF NOT EXISTS 'payroll_employee_role';
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON payroll_attendance.* TO 'payroll_hr_role';

-- Employee-scoped views derive the employee ID from the authenticated MySQL account name.
-- Create one database account per employee using the naming convention payroll_emp_<employee_id>.
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_my_employee AS
  SELECT employee_id,employee_code,first_name,last_name,email,department,designation,date_joined,employment_status
  FROM Employee WHERE employee_id=CAST(REPLACE(SUBSTRING_INDEX(USER(),'@',1),'payroll_emp_','') AS UNSIGNED);
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_my_attendance AS
  SELECT attendance_id,employee_id,attendance_date,check_in,check_out,status,overtime_hours,remarks
  FROM Attendance WHERE employee_id=CAST(REPLACE(SUBSTRING_INDEX(USER(),'@',1),'payroll_emp_','') AS UNSIGNED);
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_my_leave AS
  SELECT leave_id,employee_id,leave_type,start_date,end_date,reason,status,applied_at,reviewed_at
  FROM `Leave` WHERE employee_id=CAST(REPLACE(SUBSTRING_INDEX(USER(),'@',1),'payroll_emp_','') AS UNSIGNED);
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_my_salary AS
  SELECT salary_id,employee_id,basic_salary,allowances,overtime_rate,tax_rate,effective_from
  FROM Salary WHERE employee_id=CAST(REPLACE(SUBSTRING_INDEX(USER(),'@',1),'payroll_emp_','') AS UNSIGNED);
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_my_payroll AS
  SELECT payroll_id,employee_id,pay_month,basic_salary,allowances,overtime_pay,gross_salary,
    absence_deduction,tax_deduction,net_salary,present_days,late_days,absent_days,approved_leave_days,generated_at
  FROM Payroll WHERE employee_id=CAST(REPLACE(SUBSTRING_INDEX(USER(),'@',1),'payroll_emp_','') AS UNSIGNED);
GRANT SELECT ON payroll_attendance.vw_my_employee TO 'payroll_employee_role';
GRANT SELECT ON payroll_attendance.vw_my_attendance TO 'payroll_employee_role';
GRANT SELECT ON payroll_attendance.vw_my_leave TO 'payroll_employee_role';
GRANT SELECT ON payroll_attendance.vw_my_salary TO 'payroll_employee_role';
GRANT SELECT ON payroll_attendance.vw_my_payroll TO 'payroll_employee_role';
-- Example employee DB account (repeat per employee with a unique password):
CREATE USER IF NOT EXISTS 'payroll_emp_2'@'localhost' IDENTIFIED BY 'ChangeThis-Employee-Password!';
GRANT 'payroll_employee_role' TO 'payroll_emp_2'@'localhost';
SET DEFAULT ROLE 'payroll_employee_role' TO 'payroll_emp_2'@'localhost';
-- Do not grant employee role direct SELECT on base tables. USER() inside the DEFINER views
-- identifies the authenticated database account, so an employee cannot change a session variable to read another employee's rows.
-- The Node app also scopes every employee-facing query by its authenticated session employee_id.

-- Transaction safety example: execute payroll generation atomically.
START TRANSACTION;
CALL sp_generate_payroll(2,'2026-12-01',1);
COMMIT;
-- Rollback demonstration (execute separately):
-- START TRANSACTION;
-- UPDATE Salary SET basic_salary=-100 WHERE employee_id=2; -- CHECK constraint rejects the update
-- ROLLBACK;

-- Test cases (execute individually; expected outcomes documented in docs/TEST-CASES.md)
-- Valid: SELECT COUNT(*) FROM Employee; -- 10
-- Invalid negative salary: UPDATE Salary SET basic_salary=-1 WHERE employee_id=2; -- rejected by CHECK
-- Duplicate attendance: INSERT INTO Attendance(employee_id,attendance_date,status) VALUES(2,'2026-09-01','PRESENT'); -- duplicate key
-- Invalid checkout: INSERT INTO Attendance(employee_id,attendance_date,check_in,check_out,status) VALUES(2,'2026-12-01','2026-12-01 18:00:00','2026-12-01 09:00:00','PRESENT'); -- trigger rejects
-- Overlapping approved leave: INSERT INTO `Leave`(employee_id,leave_type,start_date,end_date,reason,status) VALUES(2,'CASUAL','2026-09-15','2026-09-17','Overlap test','APPROVED'); -- trigger rejects
-- Boundary tax: SELECT fn_tax_deduction(10000,0), fn_tax_deduction(10000,100); -- 0.00, 10000.00
