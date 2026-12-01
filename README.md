# PayTrack — Payroll & Attendance Management System

A connected five-phase DBMS capstone built with MySQL 8, Node.js, Express, EJS, HTML, CSS and JavaScript. It supports HR/Admin management and employee self-service.

## Features
- Employee records and one current salary structure per employee.
- Daily attendance, late marks, overtime hours and validation.
- Leave applications, HR approval/rejection and overlapping approved-leave prevention.
- Monthly payroll stored procedure with overtime pay, absence deductions, tax and net pay.
- Attendance summary, salary slip, late-marks and payroll expenditure SQL reports.
- Role-based web access: HR/Admin management; employees can access only their own records.
- SQL roles and employee-scoped views for a database-level least-privilege demonstration.
- Transactional employee creation and payroll generation.

## Requirements
- Node.js 18+
- MySQL 8.0+
- MySQL Workbench (recommended for running SQL scripts and capturing EXPLAIN plans)

## Setup (Windows)
1. Extract this project folder.
2. Open MySQL Workbench and connect to your local MySQL server.
3. Run the SQL files in this exact order:
   1. `database/phase1-schema.sql`
   2. `database/phase2-routines.sql`
   3. `database/phase2-seed.sql`
   4. `database/phase3-reports.sql`
   5. `database/phase4-security-tests.sql` (optional DB-role demonstration; requires an admin account)
4. Open the project folder in VS Code.
5. Copy `.env.example` to `.env` and enter your MySQL username/password and a long random `SESSION_SECRET`.
6. In the VS Code terminal run:

   ```bash
   npm install
   npm run seed:users
   npm start
   ```

7. Open `http://localhost:3000`.

`npm run seed:users` creates bcrypt password hashes for the demo accounts. Run it after the SQL seed and before first login.

## Demo login accounts

| Role | Email | Password |
|---|---|---|
| HR/Admin | admin@company.com | Admin@123 |
| Employee | moksha@company.com | Employee@123 |

Change demo passwords before any deployment beyond a local classroom demo. Do not commit `.env` to GitHub.

## Project structure

```text
payroll-attendance-capstone/
├── database/
│   ├── phase1-schema.sql
│   ├── phase2-routines.sql
│   ├── phase2-seed.sql
│   ├── phase3-reports.sql
│   └── phase4-security-tests.sql
├── docs/
│   ├── PHASE-1-DESIGN.md
│   └── TEST-CASES.md
├── scripts/
│   └── bootstrap-users.js
├── src/
│   ├── public/style.css
│   ├── views/                  # EJS screens
│   ├── db.js
│   ├── middleware.js
│   └── server.js
├── .env.example
├── .gitignore
├── package.json
└── README.md
```

## Phase deliverables
- **Phase 1:** `database/phase1-schema.sql`, `docs/PHASE-1-DESIGN.md`
- **Phase 2:** `database/phase2-routines.sql`, `database/phase2-seed.sql`
- **Phase 3:** `database/phase3-reports.sql` (includes index and EXPLAIN instructions)
- **Phase 4:** `database/phase4-security-tests.sql`, `docs/TEST-CASES.md`, app role middleware
- **Phase 5:** `src/`, `README.md`

## Salary policy used in this academic demo
- Monthly basic salary and allowances come from Salary.
- Overtime pay = recorded overtime hours × configured overtime rate.
- Absence deduction = (basic + allowances) ÷ configured monthly working days × recorded ABSENT days.
- Tax deduction = gross salary × configured tax rate.
- Net salary = gross salary − tax deduction.
- Approved non-unpaid leave days are reported separately. The sample dataset excludes approved leave dates from attendance entries.

This is a simplified configurable classroom policy, not a jurisdiction-specific payroll/tax engine. Real deployments need statutory tax slabs, payslip rules, salary history/effective dating, holiday calendars, audit logs, stronger session storage, CSRF protection and privacy controls.

## Reports and query optimization
Run the report queries in `database/phase3-reports.sql`. To demonstrate optimization, capture `EXPLAIN` for the indicated attendance filter before creating report indexes, create the indexes, then capture `EXPLAIN ANALYZE` after. Query plans depend on your local MySQL version and table statistics; document the actual plan rather than inventing performance numbers.

## Notes
- The five core tables are fixed across all phases. Later phases add routines, indexes, views and application code only.
- The web application enforces employee ownership in each employee-facing query. The SQL employee role is designed to access employee-scoped views after setting `@app_employee_id` on its database connection.
- For classroom demonstration, the Node application uses one configured database account. For production, use separate least-privilege database credentials, secure session storage, HTTPS, CSRF protection, audit trails and formal payroll review.
