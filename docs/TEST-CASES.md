# Phase 4 — Test plan and expected results

Run tests against a disposable/local database after loading schema, routines and seed data. Record the actual output in your submission screenshots.

| ID | Test input/action | Expected result | Area |
|---|---|---|---|
| T01 | Login with `admin@company.com` / `Admin@123` | HR/Admin dashboard opens | Authentication |
| T02 | Login with `moksha@company.com` / `Employee@123` | Employee dashboard opens | Authentication |
| T03 | Employee requests `/employees` | HTTP 403 / access denied | RBAC |
| T04 | Employee views `/payroll` | Only employee's own payslips appear | RBAC |
| T05 | Insert valid attendance for a new employee/date | Insert succeeds | Valid boundary |
| T06 | Insert second attendance for same employee/date | Unique-key error | Duplicate prevention |
| T07 | Insert attendance with check-out earlier than check-in | Trigger rejects row | Validation |
| T08 | Insert approved leave overlapping another approved leave | Trigger rejects row | Leave validation |
| T09 | Approve leave that overlaps an existing non-absent attendance | Trigger rejects approval | Cross-table validation |
| T10 | Set salary basic amount to -1 | CHECK constraint rejects update | Boundary validation |
| T11 | `SELECT fn_tax_deduction(10000,0)` | `0.00` | Tax lower boundary |
| T12 | `SELECT fn_tax_deduction(10000,100)` | `10000.00` | Tax upper boundary |
| T13 | Generate same employee/month payroll twice | One row due to unique key; second call refreshes snapshot | Idempotency |
| T14 | Cause payroll generation to fail inside app transaction | Transaction rolls back; no partial payroll write | Transaction safety |

## Important demo note
The SQL statements in `phase4-security-tests.sql` are deliberately commented where they are expected to fail. Uncomment and execute one at a time. Some SQL clients stop a script at the first expected error. Use screenshots of both the statement and the resulting MySQL error/output.

## Optimization evidence
In MySQL Workbench, run the baseline `EXPLAIN` query in `phase3-reports.sql` before creating the report indexes. Save the plan screenshot. Run the index creation statements and then `EXPLAIN ANALYZE` for the same query; save the second screenshot. The exact cost/row estimates depend on MySQL version and data volume, so do not fabricate a numeric improvement. Note that the schema already has a unique `(employee_id, attendance_date)` index; MySQL may choose that existing index for employee-scoped monthly lookups.
