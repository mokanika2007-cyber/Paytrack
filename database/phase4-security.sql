
USE payroll_attendance_db;

-- 1. CREATE DATABASE ROLES
CREATE ROLE IF NOT EXISTS 'hr_admin_role';
CREATE ROLE IF NOT EXISTS 'employee_role';

-- 2. HR / ADMIN ACCESS
GRANT ALL PRIVILEGES
ON payroll_attendance_db.*
TO 'hr_admin_role';

-- 3. EMPLOYEE PERSONAL PROFILE VIEW
CREATE OR REPLACE VIEW v_my_profile AS
SELECT
    employee_id,
    employee_code,
    first_name,
    last_name,
    email,
    department,
    designation,
    hire_date
FROM Employee
WHERE employee_id = @app_employee_id;

-- 4. EMPLOYEE ATTENDANCE VIEW
CREATE OR REPLACE VIEW v_my_attendance AS
SELECT *
FROM Attendance
WHERE employee_id = @app_employee_id;

-- 5. EMPLOYEE LEAVE VIEW
CREATE OR REPLACE VIEW v_my_leave AS
SELECT *
FROM Leave_Record
WHERE employee_id = @app_employee_id;

-- 6. EMPLOYEE PAYROLL VIEW
CREATE OR REPLACE VIEW v_my_payroll AS
SELECT *
FROM Payroll
WHERE employee_id = @app_employee_id;

-- 7. READ-ONLY EMPLOYEE ACCESS
GRANT SELECT ON payroll_attendance_db.v_my_profile
TO 'employee_role';

GRANT SELECT ON payroll_attendance_db.v_my_attendance
TO 'employee_role';

GRANT SELECT ON payroll_attendance_db.v_my_leave
TO 'employee_role';

GRANT SELECT ON payroll_attendance_db.v_my_payroll
TO 'employee_role';

-- 8. VERIFY ROLES
SHOW GRANTS FOR 'hr_admin_role';
SHOW GRANTS FOR 'employee_role';

-- 9. TRANSACTION ROLLBACK DEMONSTRATION
START TRANSACTION;

UPDATE Salary
SET basic_salary = basic_salary + 1000
WHERE employee_id = 2;

ROLLBACK;

SELECT employee_id, basic_salary
FROM Salary
WHERE employee_id = 2;
