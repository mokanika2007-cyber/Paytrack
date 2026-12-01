
USE payroll_attendance_db;

-- SAMPLE EMPLOYEES
INSERT INTO Employee
(employee_code, first_name, last_name, email, phone,
 department, designation, hire_date, role, password_hash)
VALUES
('EMP001','Aarav','Sharma','aarav@company.com','9876500001',
 'HR','HR Manager','2025-01-10','HR_ADMIN','SAMPLE_ONLY_NOT_LOGIN'),

('EMP002','Moksha','Tyagi','moksha@company.com','9876500002',
 'IT','Software Developer','2025-02-01','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP003','Rohit','Verma','rohit@company.com','9876500003',
 'IT','Backend Developer','2025-02-15','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP004','Priya','Singh','priya@company.com','9876500004',
 'Finance','Accountant','2025-03-01','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP005','Ananya','Gupta','ananya@company.com','9876500005',
 'IT','Frontend Developer','2025-03-10','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP006','Karan','Malhotra','karan@company.com','9876500006',
 'Marketing','Marketing Executive','2025-04-01','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP007','Ishita','Mehta','ishita@company.com','9876500007',
 'Finance','Financial Analyst','2025-04-15','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP008','Aditya','Kumar','aditya@company.com','9876500008',
 'IT','Database Administrator','2025-05-01','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP009','Sneha','Kapoor','sneha@company.com','9876500009',
 'Sales','Sales Executive','2025-05-15','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN'),

('EMP010','Vikram','Reddy','vikram@company.com','9876500010',
 'IT','System Engineer','2025-06-01','EMPLOYEE','SAMPLE_ONLY_NOT_LOGIN');

SELECT employee_id, employee_code, first_name, last_name, role
FROM Employee;
