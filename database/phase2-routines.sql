
USE payroll_attendance_db;

-- =========================================
-- TRIGGER 1: VALIDATE ATTENDANCE INSERT
-- =========================================

DROP TRIGGER IF EXISTS trg_attendance_before_insert;

DELIMITER $$

CREATE TRIGGER trg_attendance_before_insert
BEFORE INSERT ON Attendance
FOR EACH ROW
BEGIN
    DECLARE v_leave_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_leave_count
    FROM Leave_Record
    WHERE employee_id = NEW.employee_id
      AND status = 'APPROVED'
      AND NEW.attendance_date BETWEEN start_date AND end_date;

    IF v_leave_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Attendance rejected: Employee is on approved leave';
    END IF;
END$$

DELIMITER ;

-- =========================================
-- TRIGGER 2: VALIDATE ATTENDANCE UPDATE
-- =========================================

DROP TRIGGER IF EXISTS trg_attendance_before_update;

DELIMITER $$

CREATE TRIGGER trg_attendance_before_update
BEFORE UPDATE ON Attendance
FOR EACH ROW
BEGIN
    DECLARE v_leave_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_leave_count
    FROM Leave_Record
    WHERE employee_id = NEW.employee_id
      AND status = 'APPROVED'
      AND NEW.attendance_date BETWEEN start_date AND end_date;

    IF v_leave_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Attendance update rejected: Employee is on approved leave';
    END IF;
END$$

DELIMITER ;

-- =========================================
-- TRIGGER 3: PREVENT OVERLAPPING APPROVED
-- LEAVE APPLICATIONS ON INSERT
-- =========================================

DROP TRIGGER IF EXISTS trg_leave_before_insert;

DELIMITER $$

CREATE TRIGGER trg_leave_before_insert
BEFORE INSERT ON Leave_Record
FOR EACH ROW
BEGIN
    DECLARE v_overlap_count INT DEFAULT 0;

    IF NEW.status = 'APPROVED' THEN

        SELECT COUNT(*)
        INTO v_overlap_count
        FROM Leave_Record
        WHERE employee_id = NEW.employee_id
          AND status = 'APPROVED'
          AND NEW.start_date <= end_date
          AND NEW.end_date >= start_date;

        IF v_overlap_count > 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
            'Leave rejected: Overlapping approved leave exists';
        END IF;

    END IF;
END$$

DELIMITER ;

-- =========================================
-- TRIGGER 4: PREVENT OVERLAPPING APPROVED
-- LEAVE APPLICATIONS ON UPDATE
-- =========================================

DROP TRIGGER IF EXISTS trg_leave_before_update;

DELIMITER $$

CREATE TRIGGER trg_leave_before_update
BEFORE UPDATE ON Leave_Record
FOR EACH ROW
BEGIN
    DECLARE v_overlap_count INT DEFAULT 0;

    IF NEW.status = 'APPROVED' THEN

        SELECT COUNT(*)
        INTO v_overlap_count
        FROM Leave_Record
        WHERE employee_id = NEW.employee_id
          AND status = 'APPROVED'
          AND leave_id <> OLD.leave_id
          AND NEW.start_date <= end_date
          AND NEW.end_date >= start_date;

        IF v_overlap_count > 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
            'Leave update rejected: Overlapping approved leave exists';
        END IF;

    END IF;
END$$

DELIMITER ;

-- =========================================
-- VERIFY TRIGGERS
-- =========================================

SHOW TRIGGERS;
