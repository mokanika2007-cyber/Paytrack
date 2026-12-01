
USE payroll_attendance_db;

-- ==========================================
-- REPORT 1: MONTHLY ATTENDANCE SUMMARY
-- ==========================================

SELECT
    e.employee_code,
    CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
    DATE_FORMAT(a.attendance_date, '%Y-%m') AS month,
    COUNT(*) AS total_records,
    SUM(a.status = 'PRESENT') AS present_days,
    SUM(a.status = 'ABSENT') AS absent_days,
    SUM(a.status = 'HALF_DAY') AS half_days,
    SUM(a.late_minutes > 0) AS late_days
FROM Employee e
JOIN Attendance a ON e.employee_id = a.employee_id
GROUP BY e.employee_id, month
ORDER BY month, e.employee_code;


-- ==========================================
-- REPORT 2: EMPLOYEE SALARY SLIP
-- Change employee ID and month as required
-- ==========================================

SELECT
    e.employee_code,
    CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
    p.payroll_month,
    p.working_days,
    p.present_days,
    p.leave_days,
    p.overtime_hours,
    p.gross_salary,
    p.absence_deduction,
    p.tax_deduction,
    p.other_deductions,
    p.net_salary,
    p.status
FROM Payroll p
JOIN Employee e ON p.employee_id = e.employee_id
WHERE p.employee_id = 2
AND p.payroll_month = '2026-09-01';


-- ==========================================
-- REPORT 3: LATE MARKS REPORT
-- ==========================================

SELECT
    e.employee_code,
    CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
    a.attendance_date,
    a.check_in,
    a.late_minutes
FROM Attendance a
JOIN Employee e ON a.employee_id = e.employee_id
WHERE a.late_minutes > 0
ORDER BY a.late_minutes DESC;


-- ==========================================
-- QUERY PLAN BEFORE INDEXING
-- ==========================================

EXPLAIN
SELECT employee_id, attendance_date, status
FROM Attendance
WHERE attendance_date BETWEEN '2026-09-01' AND '2026-09-30'
AND status = 'PRESENT';


-- ==========================================
-- CREATE REPORT INDEXES
-- ==========================================

CREATE INDEX idx_attendance_date_status
ON Attendance(attendance_date, status);

CREATE INDEX idx_attendance_late_date
ON Attendance(late_minutes, attendance_date);


-- ==========================================
-- QUERY PLAN AFTER INDEXING
-- ==========================================

EXPLAIN
SELECT employee_id, attendance_date, status
FROM Attendance
WHERE attendance_date BETWEEN '2026-09-01' AND '2026-09-30'
AND status = 'PRESENT';


-- ==========================================
-- PAYROLL EXPENDITURE REPORT
-- ==========================================

SELECT
    payroll_month,
    COUNT(*) AS employees_paid,
    SUM(gross_salary) AS total_gross,
    SUM(tax_deduction) AS total_tax,
    SUM(net_salary) AS total_expenditure
FROM Payroll
GROUP BY payroll_month
ORDER BY payroll_month;
