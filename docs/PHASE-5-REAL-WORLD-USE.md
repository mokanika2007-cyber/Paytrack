# Phase 5 — Real-world use and scalability

## Example use case
A medium-sized IT services firm can use PayTrack to maintain employee profiles, capture attendance, review leave applications, calculate monthly overtime and deductions, and provide employees with their own payslips. HR can use the monthly attendance and payroll reports to reconcile timesheets and payroll expenditure.

## Scaling to a larger organization
1. Add pagination and server-side filtering to employee, attendance and payroll lists.
2. Partition high-volume Attendance data by month or year after measuring workload and validating foreign-key/partition constraints.
3. Add a salary-history entity only as a formally approved future schema version; it must not silently replace this capstone's frozen schema.
4. Use a job queue for large payroll batches and generate one employee's payroll per transaction.
5. Add audit events for salary edits, payroll generation, leave decisions and permission changes.
6. Deploy behind HTTPS with a managed MySQL service, automated backups, monitoring and separate least-privilege service accounts.
7. Apply statutory tax slabs, overtime policy, holidays, paid/unpaid leave rules and approval workflows for the relevant jurisdiction.

## Current academic implementation boundaries
This capstone implements a simplified flat percentage tax and fixed monthly working-day deduction policy. It is a demonstrable database application, not production payroll compliance software.
