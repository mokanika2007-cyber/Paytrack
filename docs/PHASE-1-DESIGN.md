# Phase 1 — Data Modeling & Schema Design

## Scope and assumptions
The system manages one employee's current salary structure and monthly payroll snapshots. Attendance is recorded once per employee per calendar date. Leave requests may be pending, approved or rejected. Approved leave ranges for the same employee cannot overlap. HR/Admin has management privileges; an employee can read only their own records.

## ER diagram

```mermaid
erDiagram
    EMPLOYEE ||--o| SALARY : "has current salary structure"
    EMPLOYEE ||--o{ ATTENDANCE : "records"
    EMPLOYEE ||--o{ LEAVE : "applies"
    EMPLOYEE ||--o{ PAYROLL : "receives"
    EMPLOYEE o|--o{ LEAVE : "reviews"
    EMPLOYEE ||--o{ PAYROLL : "generates"

    EMPLOYEE {
      int employee_id PK
      varchar employee_code UK
      varchar email UK
      varchar role
      varchar password_hash
    }
    SALARY {
      int salary_id PK
      int employee_id FK_UK
      decimal basic_salary
      decimal allowances
      decimal overtime_rate
      decimal tax_rate
    }
    ATTENDANCE {
      bigint attendance_id PK
      int employee_id FK
      date attendance_date
      enum status
      decimal overtime_hours
    }
    LEAVE {
      int leave_id PK
      int employee_id FK
      int reviewed_by FK
      date start_date
      date end_date
      enum status
    }
    PAYROLL {
      bigint payroll_id PK
      int employee_id FK
      int generated_by FK
      date pay_month
      decimal gross_salary
      decimal net_salary
    }
```

## Relationships and cardinalities
- Employee to Salary: 1:0..1. An employee may initially have no salary row; a salary row belongs to exactly one employee. `Salary.employee_id` is both FK and UNIQUE.
- Employee to Attendance: 1:0..N. Each attendance row belongs to one employee. `(employee_id, attendance_date)` is unique.
- Employee to Leave: 1:0..N as applicant. `reviewed_by` is an optional Employee FK for the HR/Admin reviewer.
- Employee to Payroll: 1:0..N. A payroll snapshot belongs to one employee. `(employee_id, pay_month)` is unique.
- Employee also has two role relationships: `Leave.reviewed_by` and `Payroll.generated_by` identify the employee/admin who performed the action.

## Normalization to 3NF
1. **1NF:** All attributes are atomic. There are no repeating employee, attendance-date, leave-date or payroll-month columns. One row represents one attendance day, one leave request or one monthly payroll.
2. **2NF:** Tables with single-column primary keys have no partial dependencies. The natural uniqueness rules for attendance and payroll are enforced using composite UNIQUE constraints; non-key attributes depend on the complete business key.
3. **3NF:** Employee contact/role data is stored only in Employee; salary terms only in Salary; daily timekeeping only in Attendance; leave workflow only in Leave; calculated monthly pay snapshot only in Payroll. Non-key attributes do not depend transitively on another non-key attribute. Payroll repeats salary amounts intentionally as a historical snapshot, so later salary changes do not rewrite prior payslips.

## Final relational schema (frozen)
- `Employee(employee_id PK, employee_code UQ, first_name, last_name, email UQ, phone, department, designation, date_joined, employment_status, role, password_hash, created_at)`
- `Salary(salary_id PK, employee_id FK+UQ, basic_salary, allowances, overtime_rate, tax_rate, monthly_working_days, standard_daily_hours, effective_from)`
- `Attendance(attendance_id PK, employee_id FK, attendance_date, check_in, check_out, status, overtime_hours, remarks, created_at, UQ(employee_id, attendance_date))`
- `Leave(leave_id PK, employee_id FK, leave_type, start_date, end_date, reason, status, applied_at, reviewed_by FK nullable, reviewed_at)`
- `Payroll(payroll_id PK, employee_id FK, pay_month, basic_salary, allowances, overtime_pay, gross_salary, absence_deduction, tax_deduction, net_salary, present_days, late_days, absent_days, approved_leave_days, generated_at, generated_by FK, UQ(employee_id, pay_month))`

The executable DDL is `database/phase1-schema.sql`. This schema is the source of truth for Phases 2–5; later phases add routines, indexes, views and application code, not replacement entities or changed table structures.
