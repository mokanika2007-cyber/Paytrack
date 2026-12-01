
USE payroll_attendance_db;

DROP PROCEDURE IF EXISTS sp_generate_payroll;

DELIMITER $$

CREATE PROCEDURE sp_generate_payroll(
    IN p_employee_id INT,
    IN p_payroll_month DATE,
    IN p_processed_by INT
)
BEGIN
    DECLARE v_salary_id INT;
    DECLARE v_basic DECIMAL(12,2);
    DECLARE v_allowances DECIMAL(12,2);
    DECLARE v_overtime_rate DECIMAL(10,2);
    DECLARE v_tax_rate DECIMAL(5,2);

    DECLARE v_working_days INT DEFAULT 0;
    DECLARE v_present_days INT DEFAULT 0;
    DECLARE v_leave_days INT DEFAULT 0;

    DECLARE v_overtime_hours DECIMAL(8,2) DEFAULT 0;
    DECLARE v_deduction_days DECIMAL(8,2) DEFAULT 0;

    DECLARE v_gross DECIMAL(12,2);
    DECLARE v_absence_deduction DECIMAL(12,2);
    DECLARE v_tax DECIMAL(12,2);
    DECLARE v_net DECIMAL(12,2);

    DECLARE v_attendance_status VARCHAR(20);
    DECLARE v_leave_type VARCHAR(20);

    DECLARE v_start_date DATE;
    DECLARE v_end_date DATE;
    DECLARE v_current_date DATE;

    DECLARE v_count INT DEFAULT 0;
    DECLARE v_existing INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate input
    IF p_employee_id IS NULL
       OR p_payroll_month IS NULL
       OR DAYOFMONTH(p_payroll_month) <> 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid employee or payroll month';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM Employee
    WHERE employee_id = p_employee_id
      AND is_active = TRUE;

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Employee not found or inactive';
    END IF;

    -- Validate HR/Admin processor if supplied
    IF p_processed_by IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
        FROM Employee
        WHERE employee_id = p_processed_by
          AND role = 'HR_ADMIN'
          AND is_active = TRUE;

        IF v_count = 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only active HR/Admin can process payroll';
        END IF;
    END IF;

    -- Prevent duplicate monthly payroll
    SELECT COUNT(*) INTO v_existing
    FROM Payroll
    WHERE employee_id = p_employee_id
      AND payroll_month = p_payroll_month;

    IF v_existing > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Payroll already generated for this month';
    END IF;

    SET v_start_date = p_payroll_month;
    SET v_end_date = LAST_DAY(p_payroll_month);

    -- Find applicable salary structure
    SELECT COUNT(*) INTO v_count
    FROM Salary
    WHERE employee_id = p_employee_id
      AND effective_from <= v_end_date
      AND (effective_to IS NULL OR effective_to >= v_start_date);

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No applicable salary structure found';
    END IF;

    SELECT salary_id, basic_salary, allowances,
           overtime_hourly_rate, tax_rate
    INTO v_salary_id, v_basic, v_allowances,
         v_overtime_rate, v_tax_rate
    FROM Salary
    WHERE employee_id = p_employee_id
      AND effective_from <= v_end_date
      AND (effective_to IS NULL OR effective_to >= v_start_date)
    ORDER BY effective_from DESC
    LIMIT 1;

    START TRANSACTION;

    -- Count weekdays and calculate deductions
    SET v_current_date = v_start_date;

    WHILE v_current_date <= v_end_date DO

        IF WEEKDAY(v_current_date) < 5 THEN

            SET v_working_days = v_working_days + 1;

            SELECT COALESCE(MAX(status), '')
            INTO v_attendance_status
            FROM Attendance
            WHERE employee_id = p_employee_id
              AND attendance_date = v_current_date;

            SELECT COALESCE(MAX(leave_type), '')
            INTO v_leave_type
            FROM Leave_Record
            WHERE employee_id = p_employee_id
              AND status = 'APPROVED'
              AND v_current_date BETWEEN start_date AND end_date;

            IF v_leave_type <> '' THEN
                SET v_leave_days = v_leave_days + 1;
            END IF;

            IF v_leave_type = 'UNPAID' THEN
                SET v_deduction_days = v_deduction_days + 1;

            ELSEIF v_leave_type IN ('CASUAL', 'SICK', 'EARNED') THEN
                SET v_deduction_days = v_deduction_days;

            ELSEIF v_attendance_status = 'PRESENT' THEN
                SET v_present_days = v_present_days + 1;

            ELSEIF v_attendance_status = 'HALF_DAY' THEN
                SET v_present_days = v_present_days + 1;
                SET v_deduction_days = v_deduction_days + 0.5;

            ELSE
                SET v_deduction_days = v_deduction_days + 1;
            END IF;

        END IF;

        SET v_current_date =
            DATE_ADD(v_current_date, INTERVAL 1 DAY);

    END WHILE;

    -- Calculate overtime beyond 8 hours per day
    SELECT COALESCE(
        SUM(
            GREATEST(
                TIMESTAMPDIFF(MINUTE, check_in, check_out) / 60.0 - 8,
                0
            )
        ), 0
    )
    INTO v_overtime_hours
    FROM Attendance
    WHERE employee_id = p_employee_id
      AND attendance_date BETWEEN v_start_date AND v_end_date
      AND status = 'PRESENT'
      AND check_in IS NOT NULL
      AND check_out IS NOT NULL;

    -- Gross salary
    SET v_gross = v_basic + v_allowances
                  + (v_overtime_hours * v_overtime_rate);

    -- Absence deduction
    SET v_absence_deduction =
        ROUND(
            (v_basic + v_allowances)
            / v_working_days * v_deduction_days,
            2
        );

    -- Tax calculation using Phase 2 function
    SET v_tax = fn_tax_deduction(
        v_gross - v_absence_deduction,
        v_tax_rate
    );

    -- Final salary
    SET v_net = v_gross
                - v_absence_deduction
                - v_tax;

    -- Insert payroll record
    INSERT INTO Payroll (
        employee_id,
        salary_id,
        payroll_month,
        working_days,
        present_days,
        leave_days,
        overtime_hours,
        gross_salary,
        absence_deduction,
        tax_deduction,
        other_deductions,
        net_salary,
        processed_by,
        status
    )
    VALUES (
        p_employee_id,
        v_salary_id,
        p_payroll_month,
        v_working_days,
        v_present_days,
        v_leave_days,
        v_overtime_hours,
        v_gross,
        v_absence_deduction,
        v_tax,
        0,
        v_net,
        p_processed_by,
        'PROCESSED'
    );

    COMMIT;

    -- Display generated payroll
    SELECT *
    FROM Payroll
    WHERE employee_id = p_employee_id
      AND payroll_month = p_payroll_month;

END$$

DELIMITER ;
