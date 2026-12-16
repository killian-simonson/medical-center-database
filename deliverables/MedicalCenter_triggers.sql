-- MedicalCenter triggers only. Run after creating the tables, before inserting data.
-- Existing triggers must not already exist.
USE MedicalCenter;
DELIMITER $$

-- Validate current user; reject future birth dates and set registration date.
CREATE TRIGGER Patient_before_insert
BEFORE INSERT ON `Patient`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    IF NEW.dob > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Future birth date';
    END IF;
    SET NEW.reg_date = CURRENT_DATE();
END$$

-- Validate current user and reject conflicting effective patient locks; reject future birth dates.
CREATE TRIGGER Patient_before_update
BEFORE UPDATE ON `Patient`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SET new_patient = NEW.patient_id;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF NEW.dob > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Future birth date';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER Patient_before_delete
BEFORE DELETE ON `Patient`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER Case_before_insert
BEFORE INSERT ON `Case`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET new_patient = NEW.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients; prohibit changing the patient.
CREATE TRIGGER Case_before_update
BEFORE UPDATE ON `Case`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SET new_patient = NEW.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
    IF OLD.patient_id <> NEW.patient_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Case patient cannot change';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER Case_before_delete
BEFORE DELETE ON `Case`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER ClinicalRecord_before_insert
BEFORE INSERT ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients.
CREATE TRIGGER ClinicalRecord_before_update
BEFORE UPDATE ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER ClinicalRecord_before_delete
BEFORE DELETE ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks; require future datetime and matching case patient.
CREATE TRIGGER Appointment_before_insert
BEFORE INSERT ON `Appointment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET new_patient = NEW.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF NEW.`datetime` <= NOW() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Appointment must be in the future';
    END IF;
    IF NEW.case_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM `Case` WHERE case_id = NEW.case_id AND patient_id = NEW.patient_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Appointment patient does not match case';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients; validate changed datetime and matching case patient.
CREATE TRIGGER Appointment_before_update
BEFORE UPDATE ON `Appointment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SET new_patient = NEW.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
    IF NOT (OLD.`datetime` <=> NEW.`datetime`) AND NEW.`datetime` <= NOW() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Appointment must be in the future';
    END IF;
    IF NEW.case_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM `Case` WHERE case_id = NEW.case_id AND patient_id = NEW.patient_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Appointment patient does not match case';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER Appointment_before_delete
BEFORE DELETE ON `Appointment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER FinancialTransaction_before_insert
BEFORE INSERT ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients.
CREATE TRIGGER FinancialTransaction_before_update
BEFORE UPDATE ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER FinancialTransaction_before_delete
BEFORE DELETE ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks; set upload time.
CREATE TRIGGER Attachment_before_insert
BEFORE INSERT ON `Attachment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    SET NEW.upload_time = NOW();
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients.
CREATE TRIGGER Attachment_before_update
BEFORE UPDATE ON `Attachment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER Attachment_before_delete
BEFORE DELETE ON `Attachment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks; calculate total amount.
CREATE TRIGGER SpecialistPayment_before_insert
BEFORE INSERT ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    SET NEW.total_amount = ROUND(NEW.hourly_rate * NEW.hours, 2);
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients; recalculate total amount.
CREATE TRIGGER SpecialistPayment_before_update
BEFORE UPDATE ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
    SET NEW.total_amount = ROUND(NEW.hourly_rate * NEW.hours, 2);
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER SpecialistPayment_before_delete
BEFORE DELETE ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks; set approval time.
CREATE TRIGGER Budget_before_insert
BEFORE INSERT ON `Budget`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET new_patient = NEW.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    SET NEW.approved_at = NOW();
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients.
CREATE TRIGGER Budget_before_update
BEFORE UPDATE ON `Budget`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SET new_patient = NEW.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER Budget_before_delete
BEFORE DELETE ON `Budget`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SET old_patient = OLD.patient_id;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER TreatmentPlan_before_insert
BEFORE INSERT ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = new_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = new_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks for both original and new patients.
CREATE TRIGGER TreatmentPlan_before_update
BEFORE UPDATE ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO new_patient FROM `Case` WHERE case_id = NEW.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = LEAST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = LEAST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    IF old_patient <> new_patient THEN
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = GREATEST(old_patient, new_patient) FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = GREATEST(old_patient, new_patient) AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
    END IF;
END$$

-- Validate current user and reject conflicting effective patient locks.
CREATE TRIGGER TreatmentPlan_before_delete
BEFORE DELETE ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    DECLARE old_patient INT;
    DECLARE new_patient INT;
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    SELECT patient_id INTO old_patient FROM `Case` WHERE case_id = OLD.case_id FOR SHARE;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = old_patient FOR UPDATE;
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = old_patient AND status = 'ACTIVE' AND expires_at > NOW() AND locking_user_id <> @current_user_id FOR UPDATE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient locked by another user';
    END IF;
END$$

-- Require the associated User to have the SPECIALIST role.
CREATE TRIGGER Specialist_before_insert
BEFORE INSERT ON `Specialist`
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = NEW.user_id AND role = 'SPECIALIST' FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User must have specialist role';
    END IF;
END$$

-- Require the associated User to have the SPECIALIST role.
CREATE TRIGGER Specialist_before_update
BEFORE UPDATE ON `Specialist`
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = NEW.user_id AND role = 'SPECIALIST' FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User must have specialist role';
    END IF;
END$$

-- Prevent changing the role of a User associated with a Specialist.
CREATE TRIGGER User_before_update
BEFORE UPDATE ON `User`
FOR EACH ROW
BEGIN
    IF NEW.role <> 'SPECIALIST' AND EXISTS (SELECT 1 FROM Specialist WHERE user_id = OLD.user_id FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existing specialist requires specialist role';
    END IF;
END$$

-- Validate owner, reject existing effective locks, and initialize a ten-minute lock.
CREATE TRIGGER RecordLock_before_insert
BEFORE INSERT ON `RecordLock`
FOR EACH ROW
BEGIN
    DECLARE locked_patient INT;
    DECLARE conflicts INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    IF NEW.locking_user_id <> @current_user_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lock owner must be current user';
    END IF;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = NEW.patient_id FOR UPDATE;
    -- Patient row serializes acquisitions. A shared current read avoids stale snapshots.
    SELECT COUNT(*) INTO conflicts FROM RecordLock WHERE patient_id = NEW.patient_id AND status = 'ACTIVE' AND expires_at > NOW() FOR SHARE;
    IF conflicts > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient already locked';
    END IF;
    SET NEW.`start` = NOW();
    SET NEW.expires_at = NEW.`start` + INTERVAL 10 MINUTE;
    SET NEW.status = 'ACTIVE';
END$$

-- Validate lock identity and user; enforce renewal, release, expiration and history rules.
CREATE TRIGGER RecordLock_before_update
BEFORE UPDATE ON `RecordLock`
FOR EACH ROW
BEGIN
    DECLARE locked_patient INT;
    IF @current_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = @current_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid current user';
    END IF;
    IF NEW.lock_id <> OLD.lock_id OR NEW.patient_id <> OLD.patient_id OR NEW.locking_user_id <> OLD.locking_user_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lock identity cannot change';
    END IF;
    SELECT patient_id INTO locked_patient FROM Patient WHERE patient_id = OLD.patient_id FOR UPDATE;
    IF NOT (NEW.expires_at <=> OLD.expires_at) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot set expiration directly';
    END IF;
    IF OLD.status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Historical lock cannot change';
    END IF;
    IF OLD.expires_at <= NOW() THEN
    IF NEW.status <> 'EXPIRED' OR NOT (NEW.`start` <=> OLD.`start`) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Expired lock cannot be renewed';
    END IF;
    ELSE
    IF OLD.locking_user_id <> @current_user_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only owner can modify effective lock';
    END IF;
        IF NEW.status = 'RELEASED' THEN
    IF NOT (NEW.`start` <=> OLD.`start`) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot renew and release together';
    END IF;
        ELSEIF NEW.status = 'ACTIVE' THEN
            SET NEW.`start` = NOW();
            SET NEW.expires_at = NEW.`start` + INTERVAL 10 MINUTE;
        ELSE
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Effective lock cannot be expired manually';
        END IF;
    END IF;
END$$

-- Prevent deletion of lock history.
CREATE TRIGGER RecordLock_before_delete
BEFORE DELETE ON `RecordLock`
FOR EACH ROW
BEGIN
    IF TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lock history cannot be deleted';
    END IF;
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER Patient_after_insert
AFTER INSERT ON `Patient`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER Patient_after_update
AFTER UPDATE ON `Patient`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`patient_id` <=> BINARY NEW.`patient_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'patient_id', OLD.`patient_id`, NEW.`patient_id`);
    END IF;
    IF NOT (BINARY OLD.`first_name` <=> BINARY NEW.`first_name`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'first_name', OLD.`first_name`, NEW.`first_name`);
    END IF;
    IF NOT (BINARY OLD.`last_name` <=> BINARY NEW.`last_name`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'last_name', OLD.`last_name`, NEW.`last_name`);
    END IF;
    IF NOT (BINARY OLD.`dob` <=> BINARY NEW.`dob`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'dob', OLD.`dob`, NEW.`dob`);
    END IF;
    IF NOT (BINARY OLD.`address` <=> BINARY NEW.`address`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'address', OLD.`address`, NEW.`address`);
    END IF;
    IF NOT (BINARY OLD.`phone` <=> BINARY NEW.`phone`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'phone', OLD.`phone`, NEW.`phone`);
    END IF;
    IF NOT (BINARY OLD.`email` <=> BINARY NEW.`email`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'email', OLD.`email`, NEW.`email`);
    END IF;
    IF NOT (BINARY OLD.`emergency_contact_name` <=> BINARY NEW.`emergency_contact_name`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'emergency_contact_name', OLD.`emergency_contact_name`, NEW.`emergency_contact_name`);
    END IF;
    IF NOT (BINARY OLD.`emergency_contact_phone` <=> BINARY NEW.`emergency_contact_phone`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'emergency_contact_phone', OLD.`emergency_contact_phone`, NEW.`emergency_contact_phone`);
    END IF;
    IF NOT (BINARY OLD.`medical_history` <=> BINARY NEW.`medical_history`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'medical_history', OLD.`medical_history`, NEW.`medical_history`);
    END IF;
    IF NOT (BINARY OLD.`reg_date` <=> BINARY NEW.`reg_date`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'UPDATE', NOW(), 'reg_date', OLD.`reg_date`, NEW.`reg_date`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER Patient_after_delete
AFTER DELETE ON `Patient`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', OLD.patient_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER Case_after_insert
AFTER INSERT ON `Case`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER Case_after_update
AFTER UPDATE ON `Case`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`case_id` <=> BINARY NEW.`case_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'UPDATE', NOW(), 'case_id', OLD.`case_id`, NEW.`case_id`);
    END IF;
    IF NOT (BINARY OLD.`patient_id` <=> BINARY NEW.`patient_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'UPDATE', NOW(), 'patient_id', OLD.`patient_id`, NEW.`patient_id`);
    END IF;
    IF NOT (BINARY OLD.`specialist_user_id` <=> BINARY NEW.`specialist_user_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'UPDATE', NOW(), 'specialist_user_id', OLD.`specialist_user_id`, NEW.`specialist_user_id`);
    END IF;
    IF NOT (BINARY OLD.`diagnosis` <=> BINARY NEW.`diagnosis`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'UPDATE', NOW(), 'diagnosis', OLD.`diagnosis`, NEW.`diagnosis`);
    END IF;
    IF NOT (BINARY OLD.`status` <=> BINARY NEW.`status`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'UPDATE', NOW(), 'status', OLD.`status`, NEW.`status`);
    END IF;
    IF NOT (BINARY OLD.`start_date` <=> BINARY NEW.`start_date`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'UPDATE', NOW(), 'start_date', OLD.`start_date`, NEW.`start_date`);
    END IF;
    IF NOT (BINARY OLD.`end_date` <=> BINARY NEW.`end_date`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'UPDATE', NOW(), 'end_date', OLD.`end_date`, NEW.`end_date`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER Case_after_delete
AFTER DELETE ON `Case`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', OLD.case_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER ClinicalRecord_after_insert
AFTER INSERT ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', NEW.record_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER ClinicalRecord_after_update
AFTER UPDATE ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`record_id` <=> BINARY NEW.`record_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', NEW.record_id, 'UPDATE', NOW(), 'record_id', OLD.`record_id`, NEW.`record_id`);
    END IF;
    IF NOT (BINARY OLD.`case_id` <=> BINARY NEW.`case_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', NEW.record_id, 'UPDATE', NOW(), 'case_id', OLD.`case_id`, NEW.`case_id`);
    END IF;
    IF NOT (BINARY OLD.`observations` <=> BINARY NEW.`observations`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', NEW.record_id, 'UPDATE', NOW(), 'observations', OLD.`observations`, NEW.`observations`);
    END IF;
    IF NOT (BINARY OLD.`notes` <=> BINARY NEW.`notes`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', NEW.record_id, 'UPDATE', NOW(), 'notes', OLD.`notes`, NEW.`notes`);
    END IF;
    IF NOT (BINARY OLD.`clinical_fields` <=> BINARY NEW.`clinical_fields`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', NEW.record_id, 'UPDATE', NOW(), 'clinical_fields', OLD.`clinical_fields`, NEW.`clinical_fields`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER ClinicalRecord_after_delete
AFTER DELETE ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', OLD.record_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER Appointment_after_insert
AFTER INSERT ON `Appointment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER Appointment_after_update
AFTER UPDATE ON `Appointment`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`appointment_id` <=> BINARY NEW.`appointment_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'appointment_id', OLD.`appointment_id`, NEW.`appointment_id`);
    END IF;
    IF NOT (BINARY OLD.`patient_id` <=> BINARY NEW.`patient_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'patient_id', OLD.`patient_id`, NEW.`patient_id`);
    END IF;
    IF NOT (BINARY OLD.`specialist_user_id` <=> BINARY NEW.`specialist_user_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'specialist_user_id', OLD.`specialist_user_id`, NEW.`specialist_user_id`);
    END IF;
    IF NOT (BINARY OLD.`case_id` <=> BINARY NEW.`case_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'case_id', OLD.`case_id`, NEW.`case_id`);
    END IF;
    IF NOT (BINARY OLD.`appointment_type` <=> BINARY NEW.`appointment_type`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'appointment_type', OLD.`appointment_type`, NEW.`appointment_type`);
    END IF;
    IF NOT (BINARY OLD.`datetime` <=> BINARY NEW.`datetime`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'datetime', OLD.`datetime`, NEW.`datetime`);
    END IF;
    IF NOT (BINARY OLD.`status` <=> BINARY NEW.`status`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'status', OLD.`status`, NEW.`status`);
    END IF;
    IF NOT (BINARY OLD.`reminder_method` <=> BINARY NEW.`reminder_method`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'reminder_method', OLD.`reminder_method`, NEW.`reminder_method`);
    END IF;
    IF NOT (BINARY OLD.`reminder_offset` <=> BINARY NEW.`reminder_offset`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'reminder_offset', OLD.`reminder_offset`, NEW.`reminder_offset`);
    END IF;
    IF NOT (BINARY OLD.`reminder_status` <=> BINARY NEW.`reminder_status`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'reminder_status', OLD.`reminder_status`, NEW.`reminder_status`);
    END IF;
    IF NOT (BINARY OLD.`room` <=> BINARY NEW.`room`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'UPDATE', NOW(), 'room', OLD.`room`, NEW.`room`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER Appointment_after_delete
AFTER DELETE ON `Appointment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', OLD.appointment_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER FinancialTransaction_after_insert
AFTER INSERT ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER FinancialTransaction_after_update
AFTER UPDATE ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`transaction_id` <=> BINARY NEW.`transaction_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'transaction_id', OLD.`transaction_id`, NEW.`transaction_id`);
    END IF;
    IF NOT (BINARY OLD.`case_id` <=> BINARY NEW.`case_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'case_id', OLD.`case_id`, NEW.`case_id`);
    END IF;
    IF NOT (BINARY OLD.`transaction_type` <=> BINARY NEW.`transaction_type`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'transaction_type', OLD.`transaction_type`, NEW.`transaction_type`);
    END IF;
    IF NOT (BINARY OLD.`amount` <=> BINARY NEW.`amount`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'amount', OLD.`amount`, NEW.`amount`);
    END IF;
    IF NOT (BINARY OLD.`date` <=> BINARY NEW.`date`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'date', OLD.`date`, NEW.`date`);
    END IF;
    IF NOT (BINARY OLD.`description` <=> BINARY NEW.`description`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'description', OLD.`description`, NEW.`description`);
    END IF;
    IF NOT (BINARY OLD.`reference` <=> BINARY NEW.`reference`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'reference', OLD.`reference`, NEW.`reference`);
    END IF;
    IF NOT (BINARY OLD.`status` <=> BINARY NEW.`status`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'UPDATE', NOW(), 'status', OLD.`status`, NEW.`status`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER FinancialTransaction_after_delete
AFTER DELETE ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', OLD.transaction_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER SpecialistPayment_after_insert
AFTER INSERT ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER SpecialistPayment_after_update
AFTER UPDATE ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`payment_id` <=> BINARY NEW.`payment_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'UPDATE', NOW(), 'payment_id', OLD.`payment_id`, NEW.`payment_id`);
    END IF;
    IF NOT (BINARY OLD.`case_id` <=> BINARY NEW.`case_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'UPDATE', NOW(), 'case_id', OLD.`case_id`, NEW.`case_id`);
    END IF;
    IF NOT (BINARY OLD.`hourly_rate` <=> BINARY NEW.`hourly_rate`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'UPDATE', NOW(), 'hourly_rate', OLD.`hourly_rate`, NEW.`hourly_rate`);
    END IF;
    IF NOT (BINARY OLD.`hours` <=> BINARY NEW.`hours`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'UPDATE', NOW(), 'hours', OLD.`hours`, NEW.`hours`);
    END IF;
    IF NOT (BINARY OLD.`total_amount` <=> BINARY NEW.`total_amount`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'UPDATE', NOW(), 'total_amount', OLD.`total_amount`, NEW.`total_amount`);
    END IF;
    IF NOT (BINARY OLD.`status` <=> BINARY NEW.`status`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'UPDATE', NOW(), 'status', OLD.`status`, NEW.`status`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER SpecialistPayment_after_delete
AFTER DELETE ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', OLD.payment_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER Budget_after_insert
AFTER INSERT ON `Budget`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER Budget_after_update
AFTER UPDATE ON `Budget`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`budget_id` <=> BINARY NEW.`budget_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'budget_id', OLD.`budget_id`, NEW.`budget_id`);
    END IF;
    IF NOT (BINARY OLD.`patient_id` <=> BINARY NEW.`patient_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'patient_id', OLD.`patient_id`, NEW.`patient_id`);
    END IF;
    IF NOT (BINARY OLD.`approver_id` <=> BINARY NEW.`approver_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'approver_id', OLD.`approver_id`, NEW.`approver_id`);
    END IF;
    IF NOT (BINARY OLD.`approved_amount` <=> BINARY NEW.`approved_amount`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'approved_amount', OLD.`approved_amount`, NEW.`approved_amount`);
    END IF;
    IF NOT (BINARY OLD.`start_date` <=> BINARY NEW.`start_date`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'start_date', OLD.`start_date`, NEW.`start_date`);
    END IF;
    IF NOT (BINARY OLD.`end_date` <=> BINARY NEW.`end_date`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'end_date', OLD.`end_date`, NEW.`end_date`);
    END IF;
    IF NOT (BINARY OLD.`details` <=> BINARY NEW.`details`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'details', OLD.`details`, NEW.`details`);
    END IF;
    IF NOT (BINARY OLD.`approved_at` <=> BINARY NEW.`approved_at`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'UPDATE', NOW(), 'approved_at', OLD.`approved_at`, NEW.`approved_at`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER Budget_after_delete
AFTER DELETE ON `Budget`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', OLD.budget_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Log the inserted record in AuditLog.
CREATE TRIGGER TreatmentPlan_after_insert
AFTER INSERT ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

-- Log each changed attribute with its old and new values in AuditLog.
CREATE TRIGGER TreatmentPlan_after_update
AFTER UPDATE ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    IF NOT (BINARY OLD.`plan_id` <=> BINARY NEW.`plan_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'UPDATE', NOW(), 'plan_id', OLD.`plan_id`, NEW.`plan_id`);
    END IF;
    IF NOT (BINARY OLD.`case_id` <=> BINARY NEW.`case_id`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'UPDATE', NOW(), 'case_id', OLD.`case_id`, NEW.`case_id`);
    END IF;
    IF NOT (BINARY OLD.`procedures` <=> BINARY NEW.`procedures`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'UPDATE', NOW(), 'procedures', OLD.`procedures`, NEW.`procedures`);
    END IF;
    IF NOT (BINARY OLD.`num_sessions` <=> BINARY NEW.`num_sessions`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'UPDATE', NOW(), 'num_sessions', OLD.`num_sessions`, NEW.`num_sessions`);
    END IF;
    IF NOT (BINARY OLD.`est_cost` <=> BINARY NEW.`est_cost`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'UPDATE', NOW(), 'est_cost', OLD.`est_cost`, NEW.`est_cost`);
    END IF;
    IF NOT (BINARY OLD.`approval_status` <=> BINARY NEW.`approval_status`) THEN
        INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'UPDATE', NOW(), 'approval_status', OLD.`approval_status`, NEW.`approval_status`);
    END IF;
END$$

-- Log the deleted record in AuditLog.
CREATE TRIGGER TreatmentPlan_after_delete
AFTER DELETE ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', OLD.plan_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

-- Prevent modification of audit history.
CREATE TRIGGER AuditLog_before_update
BEFORE UPDATE ON `AuditLog`
FOR EACH ROW
BEGIN
    IF TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit history cannot be modified or deleted';
    END IF;
END$$

-- Prevent deletion of audit history.
CREATE TRIGGER AuditLog_before_delete
BEFORE DELETE ON `AuditLog`
FOR EACH ROW
BEGIN
    IF TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit history cannot be modified or deleted';
    END IF;
END$$

DELIMITER ;
