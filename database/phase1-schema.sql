USE payroll_attendance_db;

SHOW DATABASES;

USE payroll_attendance_db;

-- ==========================================
-- TABLE 1: EMPLOYEE
-- ==========================================

CREATE TABLE Employee (
    employee_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_code VARCHAR(20) NOT NULL UNIQUE,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(15),
    department VARCHAR(50),
    designation VARCHAR(50),
    hire_date DATE NOT NULL,
    role ENUM('HR_ADMIN', 'EMPLOYEE') NOT NULL DEFAULT 'EMPLOYEE',
    password_hash VARCHAR(255) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ==========================================
-- TABLE 2: ATTENDANCE
-- ==========================================

CREATE TABLE Attendance (
    attendance_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    attendance_date DATE NOT NULL,
    check_in TIME,
    check_out TIME,
    status ENUM('PRESENT', 'ABSENT', 'HALF_DAY') NOT NULL,
    late_minutes INT DEFAULT 0,
    remarks VARCHAR(255),

    CONSTRAINT fk_attendance_employee
        FOREIGN KEY (employee_id)
        REFERENCES Employee(employee_id),

    CONSTRAINT uq_employee_attendance
        UNIQUE (employee_id, attendance_date),

    CONSTRAINT chk_late_minutes
        CHECK (late_minutes >= 0),

    CONSTRAINT chk_attendance_time
        CHECK (check_out IS NULL OR check_in IS NULL
               OR check_out > check_in)
);

-- ==========================================
-- TABLE 3: LEAVE
-- ==========================================

CREATE TABLE Leave_Record (
    leave_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    leave_type ENUM('CASUAL', 'SICK', 'EARNED', 'UNPAID') NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    reason VARCHAR(255),
    status ENUM('PENDING', 'APPROVED', 'REJECTED')
        DEFAULT 'PENDING',
    approved_by INT,
    applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reviewed_at DATETIME,

    CONSTRAINT fk_leave_employee
        FOREIGN KEY (employee_id)
        REFERENCES Employee(employee_id),

    CONSTRAINT fk_leave_approver
        FOREIGN KEY (approved_by)
        REFERENCES Employee(employee_id),

    CONSTRAINT chk_leave_dates
        CHECK (end_date >= start_date)
);

-- ==========================================
-- TABLE 4: SALARY
-- ==========================================

CREATE TABLE Salary (
    salary_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    basic_salary DECIMAL(12,2) NOT NULL,
    allowances DECIMAL(12,2) DEFAULT 0.00,
    overtime_hourly_rate DECIMAL(10,2) DEFAULT 0.00,
    tax_rate DECIMAL(5,2) DEFAULT 0.00,
    effective_from DATE NOT NULL,
    effective_to DATE,

    CONSTRAINT fk_salary_employee
        FOREIGN KEY (employee_id)
        REFERENCES Employee(employee_id),

    CONSTRAINT uq_salary_effective_date
        UNIQUE (employee_id, effective_from),

    CONSTRAINT uq_salary_employee_pair
        UNIQUE (salary_id, employee_id),

    CONSTRAINT chk_basic_salary
        CHECK (basic_salary > 0),

    CONSTRAINT chk_salary_allowances
        CHECK (allowances >= 0),

    CONSTRAINT chk_overtime_rate
        CHECK (overtime_hourly_rate >= 0),

    CONSTRAINT chk_tax_rate
        CHECK (tax_rate BETWEEN 0 AND 100),

    CONSTRAINT chk_salary_dates
        CHECK (effective_to IS NULL OR effective_to > effective_from)
);

-- ==========================================
-- TABLE 5: PAYROLL
-- ==========================================

CREATE TABLE Payroll (
    payroll_id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    salary_id INT NOT NULL,
    payroll_month DATE NOT NULL,
    working_days INT NOT NULL,
    present_days INT NOT NULL,
    leave_days INT DEFAULT 0,
    overtime_hours DECIMAL(8,2) DEFAULT 0.00,
    gross_salary DECIMAL(12,2) NOT NULL,
    absence_deduction DECIMAL(12,2) DEFAULT 0.00,
    tax_deduction DECIMAL(12,2) DEFAULT 0.00,
    other_deductions DECIMAL(12,2) DEFAULT 0.00,
    net_salary DECIMAL(12,2) NOT NULL,
    processed_by INT,
    processed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status ENUM('PROCESSED', 'PAID') DEFAULT 'PROCESSED',

    CONSTRAINT fk_payroll_employee
        FOREIGN KEY (employee_id)
        REFERENCES Employee(employee_id),

    CONSTRAINT fk_payroll_salary
        FOREIGN KEY (salary_id, employee_id)
        REFERENCES Salary(salary_id, employee_id),

    CONSTRAINT fk_payroll_processor
        FOREIGN KEY (processed_by)
        REFERENCES Employee(employee_id),

    CONSTRAINT uq_employee_payroll_month
        UNIQUE (employee_id, payroll_month),

    CONSTRAINT chk_payroll_month
        CHECK (DAYOFMONTH(payroll_month) = 1),

    CONSTRAINT chk_payroll_days
        CHECK (
            working_days > 0
            AND present_days >= 0
            AND present_days <= working_days
            AND leave_days >= 0
            AND overtime_hours >= 0
        ),

    CONSTRAINT chk_payroll_amounts
        CHECK (
            gross_salary >= 0
            AND absence_deduction >= 0
            AND tax_deduction >= 0
            AND other_deductions >= 0
            AND net_salary >= 0
        ),

    CONSTRAINT chk_net_salary
        CHECK (
            net_salary = gross_salary
            - absence_deduction
            - tax_deduction
            - other_deductions
        )
);

-- ==========================================
-- VERIFY ALL FIVE TABLES
-- ==========================================

SHOW TABLES;
