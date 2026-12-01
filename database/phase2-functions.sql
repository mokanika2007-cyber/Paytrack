
USE payroll_attendance_db;

DROP FUNCTION IF EXISTS fn_tax_deduction;

DELIMITER $$

CREATE FUNCTION fn_tax_deduction(
    p_gross_salary DECIMAL(12,2),
    p_tax_rate DECIMAL(5,2)
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_tax DECIMAL(12,2);

    IF p_gross_salary IS NULL OR p_tax_rate IS NULL
       OR p_gross_salary < 0
       OR p_tax_rate < 0 OR p_tax_rate > 100 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid salary or tax rate';
    END IF;

    SET v_tax = ROUND(
        p_gross_salary * p_tax_rate / 100, 2
    );

    RETURN v_tax;
END$$

DELIMITER ;

-- Test tax function
SELECT fn_tax_deduction(50000, 10) AS tax_amount;
