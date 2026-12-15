
-- ============================================================
-- SECTION 1: DATABASE INITIALIZATION
-- ============================================================

-- WARNING: This deletes MedicalCenter and all its contents.
DROP DATABASE IF EXISTS MedicalCenter;
CREATE DATABASE MedicalCenter CHARACTER SET utf8mb4;
USE MedicalCenter;
-- Defaults for trigger-populated fields allow omission under strict mode.
-- Triggers replace these defaults before storing rows.
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,ONLY_FULL_GROUP_BY,NO_ENGINE_SUBSTITUTION';

-- ============================================================
-- SECTION 2: TABLE CREATION
-- ============================================================


-- Patient
CREATE TABLE `Patient` (
    `patient_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `first_name` VARCHAR(30) NOT NULL,
    `last_name` VARCHAR(30) NOT NULL,
    `dob` DATE NOT NULL,
    `address` VARCHAR(50) NOT NULL,
    `phone` INT NOT NULL,
    `email` VARCHAR(30) NOT NULL,
    `emergency_contact_name` VARCHAR(60) NOT NULL,
    `emergency_contact_phone` INT NOT NULL,
    `medical_history` VARCHAR(5000) NOT NULL DEFAULT 'NONE',
    `reg_date` DATE NOT NULL DEFAULT '2000-01-01',
    CONSTRAINT chk_Patient_1 CHECK (phone BETWEEN 100000000 AND 999999999),
    CONSTRAINT chk_Patient_2 CHECK (emergency_contact_phone BETWEEN 100000000 AND 999999999),
    CONSTRAINT chk_Patient_3 CHECK (email REGEXP '^[^@[:space:]]+@[^@[:space:].]+[.][^@[:space:]]+$')
);

-- User
CREATE TABLE `User` (
    `user_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(100) NOT NULL,
    `passwd_salt` VARCHAR(255) NOT NULL,
    `passwd_hash` VARCHAR(255) NOT NULL UNIQUE,
    `role` VARCHAR(50) NOT NULL,
    `active_status` BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT chk_User_1 CHECK (role IN ('ADMIN','SPECIALIST','RECEPTIONIST','ACCOUNTANT')),
    CONSTRAINT chk_User_2 CHECK (active_status IN (0,1))
);

-- Specialty
CREATE TABLE `Specialty` (
    `specialty_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(200) NOT NULL UNIQUE,
    `description` VARCHAR(1000) NOT NULL
);

-- Specialist
CREATE TABLE `Specialist` (
    `user_id` INT NOT NULL PRIMARY KEY,
    `specialty_id` INT NOT NULL,
    `professional_details` VARCHAR(5000),
    `payment_rule` VARCHAR(200) NOT NULL,
    CONSTRAINT fk_Specialist_user_id FOREIGN KEY (`user_id`) REFERENCES `User` (`user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_Specialist_specialty_id FOREIGN KEY (`specialty_id`) REFERENCES `Specialty` (`specialty_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- RecordLock
CREATE TABLE `RecordLock` (
    `lock_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `patient_id` INT NOT NULL,
    `locking_user_id` INT NOT NULL,
    `start` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `expires_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `status` VARCHAR(10) NOT NULL DEFAULT 'ACTIVE',
    CONSTRAINT fk_RecordLock_patient_id FOREIGN KEY (`patient_id`) REFERENCES `Patient` (`patient_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_RecordLock_locking_user_id FOREIGN KEY (`locking_user_id`) REFERENCES `User` (`user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_RecordLock_1 CHECK (status IN ('ACTIVE','RELEASED','EXPIRED')),
    CONSTRAINT chk_RecordLock_2 CHECK (expires_at > `start`)
);

-- Case
CREATE TABLE `Case` (
    `case_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `patient_id` INT NOT NULL,
    `specialist_user_id` INT NOT NULL,
    `diagnosis` VARCHAR(500),
    `status` VARCHAR(20) NOT NULL DEFAULT 'OPEN',
    `start_date` DATE NOT NULL,
    `end_date` DATE,
    CONSTRAINT fk_Case_patient_id FOREIGN KEY (`patient_id`) REFERENCES `Patient` (`patient_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_Case_specialist_user_id FOREIGN KEY (`specialist_user_id`) REFERENCES `Specialist` (`user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_Case_1 CHECK (status IN ('OPEN','CLOSED')),
    CONSTRAINT chk_Case_2 CHECK (end_date >= start_date),
    CONSTRAINT chk_Case_3 CHECK ((status = 'OPEN' AND end_date IS NULL) OR (status = 'CLOSED' AND end_date IS NOT NULL))
);

-- ClinicalRecord
CREATE TABLE `ClinicalRecord` (
    `record_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `case_id` INT NOT NULL,
    `observations` VARCHAR(5000) NOT NULL DEFAULT 'None',
    `notes` VARCHAR(5000) NOT NULL DEFAULT 'None',
    `clinical_fields` VARCHAR(2000) NOT NULL DEFAULT 'None',
    CONSTRAINT fk_ClinicalRecord_case_id FOREIGN KEY (`case_id`) REFERENCES `Case` (`case_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- Appointment
CREATE TABLE `Appointment` (
    `appointment_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `patient_id` INT NOT NULL,
    `specialist_user_id` INT NOT NULL,
    `case_id` INT,
    `appointment_type` VARCHAR(200) NOT NULL,
    `datetime` DATETIME NOT NULL,
    `status` VARCHAR(20) NOT NULL DEFAULT 'SCHEDULED',
    `reminder_method` VARCHAR(10) NOT NULL DEFAULT 'EMAIL',
    `reminder_offset` INT NOT NULL DEFAULT 1,
    `reminder_status` BOOLEAN NOT NULL DEFAULT TRUE,
    `room` VARCHAR(200),
    CONSTRAINT fk_Appointment_patient_id FOREIGN KEY (`patient_id`) REFERENCES `Patient` (`patient_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_Appointment_specialist_user_id FOREIGN KEY (`specialist_user_id`) REFERENCES `Specialist` (`user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_Appointment_case_id FOREIGN KEY (`case_id`) REFERENCES `Case` (`case_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    UNIQUE (specialist_user_id, `datetime`),
    UNIQUE (patient_id, `datetime`),
    CONSTRAINT chk_Appointment_1 CHECK (status IN ('SCHEDULED','COMPLETE')),
    CONSTRAINT chk_Appointment_2 CHECK (reminder_method IN ('EMAIL','PHONE')),
    CONSTRAINT chk_Appointment_3 CHECK (reminder_offset > 0),
    CONSTRAINT chk_Appointment_4 CHECK (reminder_status IN (0,1))
);

-- FinancialTransaction
CREATE TABLE `FinancialTransaction` (
    `transaction_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `case_id` INT NOT NULL,
    `transaction_type` VARCHAR(100) NOT NULL,
    `amount` DECIMAL(12,2) NOT NULL,
    `date` DATE NOT NULL,
    `description` VARCHAR(1000) NOT NULL,
    `reference` VARCHAR(200),
    `status` VARCHAR(25) NOT NULL,
    CONSTRAINT fk_FinancialTransaction_case_id FOREIGN KEY (`case_id`) REFERENCES `Case` (`case_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_FinancialTransaction_1 CHECK (status IN ('PENDING','REJECTED','PAID'))
);

-- Attachment
CREATE TABLE `Attachment` (
    `attachment_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `case_id` INT NOT NULL,
    `file_location` VARCHAR(150) NOT NULL,
    `file_type` VARCHAR(20) NOT NULL,
    `description` VARCHAR(100),
    `upload_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `uploader_id` INT NOT NULL,
    CONSTRAINT fk_Attachment_case_id FOREIGN KEY (`case_id`) REFERENCES `Case` (`case_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_Attachment_uploader_id FOREIGN KEY (`uploader_id`) REFERENCES `User` (`user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- SpecialistPayment
CREATE TABLE `SpecialistPayment` (
    `payment_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `case_id` INT NOT NULL,
    `hourly_rate` DECIMAL(10,2) NOT NULL,
    `hours` DECIMAL(6,2) NOT NULL,
    `total_amount` DECIMAL(10,2) NOT NULL DEFAULT 0,
    `status` VARCHAR(20) NOT NULL,
    CONSTRAINT fk_SpecialistPayment_case_id FOREIGN KEY (`case_id`) REFERENCES `Case` (`case_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_SpecialistPayment_1 CHECK (hourly_rate > 0),
    CONSTRAINT chk_SpecialistPayment_2 CHECK (hours > 0),
    CONSTRAINT chk_SpecialistPayment_3 CHECK (status IN ('UNPAID','PENDING','PAID'))
);

-- Budget
CREATE TABLE `Budget` (
    `budget_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `patient_id` INT NOT NULL,
    `approver_id` INT NOT NULL,
    `approved_amount` DECIMAL(10,2) NOT NULL,
    `start_date` DATE NOT NULL,
    `end_date` DATE NOT NULL,
    `details` VARCHAR(2000) NOT NULL,
    `approved_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_Budget_patient_id FOREIGN KEY (`patient_id`) REFERENCES `Patient` (`patient_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_Budget_approver_id FOREIGN KEY (`approver_id`) REFERENCES `User` (`user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_Budget_1 CHECK (approved_amount > 0),
    CONSTRAINT chk_Budget_2 CHECK (end_date >= start_date)
);

-- TreatmentPlan
CREATE TABLE `TreatmentPlan` (
    `plan_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `case_id` INT NOT NULL UNIQUE,
    `procedures` VARCHAR(5000),
    `num_sessions` INT NOT NULL,
    `est_cost` DECIMAL(10,2) NOT NULL,
    `approval_status` BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_TreatmentPlan_case_id FOREIGN KEY (`case_id`) REFERENCES `Case` (`case_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_TreatmentPlan_1 CHECK (num_sessions >= 0 AND num_sessions < 200),
    CONSTRAINT chk_TreatmentPlan_2 CHECK (est_cost >= 0),
    CONSTRAINT chk_TreatmentPlan_3 CHECK (approval_status IN (0,1))
);

-- AuditLog
CREATE TABLE `AuditLog` (
    `audit_id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `user_id` INT NOT NULL,
    `entity` VARCHAR(30) NOT NULL,
    `entry_id` INT NOT NULL,
    `action` VARCHAR(10) NOT NULL,
    `timestamp` DATETIME NOT NULL,
    `attribute_name` VARCHAR(50),
    `old_value` VARCHAR(5000),
    `new_value` VARCHAR(5000),
    CONSTRAINT fk_AuditLog_user_id FOREIGN KEY (`user_id`) REFERENCES `User` (`user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_AuditLog_1 CHECK (action IN ('INSERT','UPDATE','DELETE'))
);

-- ============================================================
-- SECTION 3: TRIGGER CREATION
-- ============================================================

-- Validation and locking are combined in BEFORE triggers; audit triggers follow.
-- Locking reads may deadlock under competing writes; retry the transaction.
DELIMITER $$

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

CREATE TRIGGER Specialist_before_insert
BEFORE INSERT ON `Specialist`
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = NEW.user_id AND role = 'SPECIALIST' FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User must have specialist role';
    END IF;
END$$

CREATE TRIGGER Specialist_before_update
BEFORE UPDATE ON `Specialist`
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM `User` WHERE user_id = NEW.user_id AND role = 'SPECIALIST' FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User must have specialist role';
    END IF;
END$$

CREATE TRIGGER User_before_update
BEFORE UPDATE ON `User`
FOR EACH ROW
BEGIN
    IF NEW.role <> 'SPECIALIST' AND EXISTS (SELECT 1 FROM Specialist WHERE user_id = OLD.user_id FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existing specialist requires specialist role';
    END IF;
END$$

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

CREATE TRIGGER RecordLock_before_delete
BEFORE DELETE ON `RecordLock`
FOR EACH ROW
BEGIN
    IF TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lock history cannot be deleted';
    END IF;
END$$

CREATE TRIGGER Patient_after_insert
AFTER INSERT ON `Patient`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', NEW.patient_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER Patient_after_delete
AFTER DELETE ON `Patient`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Patient', OLD.patient_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER Case_after_insert
AFTER INSERT ON `Case`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', NEW.case_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER Case_after_delete
AFTER DELETE ON `Case`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Case', OLD.case_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER ClinicalRecord_after_insert
AFTER INSERT ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', NEW.record_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER ClinicalRecord_after_delete
AFTER DELETE ON `ClinicalRecord`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'ClinicalRecord', OLD.record_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER Appointment_after_insert
AFTER INSERT ON `Appointment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', NEW.appointment_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER Appointment_after_delete
AFTER DELETE ON `Appointment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Appointment', OLD.appointment_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER FinancialTransaction_after_insert
AFTER INSERT ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', NEW.transaction_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER FinancialTransaction_after_delete
AFTER DELETE ON `FinancialTransaction`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'FinancialTransaction', OLD.transaction_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER SpecialistPayment_after_insert
AFTER INSERT ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', NEW.payment_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER SpecialistPayment_after_delete
AFTER DELETE ON `SpecialistPayment`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'SpecialistPayment', OLD.payment_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER Budget_after_insert
AFTER INSERT ON `Budget`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', NEW.budget_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER Budget_after_delete
AFTER DELETE ON `Budget`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'Budget', OLD.budget_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER TreatmentPlan_after_insert
AFTER INSERT ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', NEW.plan_id, 'INSERT', NOW(), NULL, NULL, NULL);
END$$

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

CREATE TRIGGER TreatmentPlan_after_delete
AFTER DELETE ON `TreatmentPlan`
FOR EACH ROW
BEGIN
    INSERT INTO AuditLog (user_id, entity, entry_id, action, `timestamp`, attribute_name, old_value, new_value)
    VALUES (@current_user_id, 'TreatmentPlan', OLD.plan_id, 'DELETE', NOW(), NULL, NULL, NULL);
END$$

CREATE TRIGGER AuditLog_before_update
BEFORE UPDATE ON `AuditLog`
FOR EACH ROW
BEGIN
    IF TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit history cannot be modified or deleted';
    END IF;
END$$

CREATE TRIGGER AuditLog_before_delete
BEFORE DELETE ON `AuditLog`
FOR EACH ROW
BEGIN
    IF TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit history cannot be modified or deleted';
    END IF;
END$$
DELIMITER ;

-- ============================================================
-- SECTION 4: SAMPLE DATA
-- ============================================================

INSERT INTO `User` (`name`, `passwd_salt`, `passwd_hash`, `role`, `active_status`) VALUES
    ('Lucía Martín', 'demo-salt-1', 'demo-hash-1', 'ADMIN', 1),
    ('Pablo Ruiz', 'demo-salt-2', 'demo-hash-2', 'SPECIALIST', 1),
    ('Elena García', 'demo-salt-3', 'demo-hash-3', 'SPECIALIST', 1),
    ('Diego López', 'demo-salt-4', 'demo-hash-4', 'SPECIALIST', 1),
    ('Ana Romero', 'demo-salt-5', 'demo-hash-5', 'SPECIALIST', 1),
    ('Javier Díaz', 'demo-salt-6', 'demo-hash-6', 'SPECIALIST', 1),
    ('María Torres', 'demo-salt-7', 'demo-hash-7', 'RECEPTIONIST', 1),
    ('Sergio Gil', 'demo-salt-8', 'demo-hash-8', 'RECEPTIONIST', 1),
    ('Carmen Vega', 'demo-salt-9', 'demo-hash-9', 'ACCOUNTANT', 1),
    ('Luis Cano', 'demo-salt-10', 'demo-hash-10', 'ACCOUNTANT', 0);
SET @current_user_id = 1;
INSERT INTO `Specialty` (`name`, `description`) VALUES
    ('Cardiology', 'Heart care'),
    ('Dermatology', 'Skin care'),
    ('Neurology', 'Nervous system care'),
    ('Orthopedics', 'Musculoskeletal care'),
    ('General Medicine', 'Primary care');
INSERT INTO `Specialist` (`user_id`, `specialty_id`, `professional_details`, `payment_rule`) VALUES
    (2, 1, 'Consultant in cardiology', 'Hourly rate by case'),
    (3, 2, 'Consultant in dermatology', 'Hourly rate by case'),
    (4, 3, 'Consultant in neurology', 'Hourly rate by case'),
    (5, 4, 'Consultant in orthopedics', 'Hourly rate by case'),
    (6, 5, 'Consultant in general medicine', 'Hourly rate by case');
INSERT INTO `Patient` (`first_name`, `last_name`, `dob`, `address`, `phone`, `email`, `emergency_contact_name`, `emergency_contact_phone`, `medical_history`) VALUES
    ('Alba', 'Sanz', '1974-05-12', 'Calle Mayor 1, Madrid', 610000001, 'demo1@example.test', 'Contacto Sanz', 620000001, 'Asthma'),
    ('Hugo', 'Mora', '1978-05-12', 'Calle Mayor 2, Madrid', 610000002, 'demo2@example.test', 'Contacto Mora', 620000002, 'Seasonal allergies'),
    ('Inés', 'Ríos', '1982-05-12', 'Calle Mayor 3, Madrid', 610000003, 'demo3@example.test', 'Contacto Ríos', 620000003, 'NONE'),
    ('Mateo', 'Rey', '1986-05-12', 'Calle Mayor 4, Madrid', 610000004, 'demo4@example.test', 'Contacto Rey', 620000004, 'Asthma'),
    ('Sofía', 'Vidal', '1990-05-12', 'Calle Mayor 5, Madrid', 610000005, 'demo5@example.test', 'Contacto Vidal', 620000005, 'Seasonal allergies'),
    ('Leo', 'Soto', '1994-05-12', 'Calle Mayor 6, Madrid', 610000006, 'demo6@example.test', 'Contacto Soto', 620000006, 'NONE'),
    ('Nuria', 'Paz', '1998-05-12', 'Calle Mayor 7, Madrid', 610000007, 'demo7@example.test', 'Contacto Paz', 620000007, 'Asthma'),
    ('Mario', 'León', '2002-05-12', 'Calle Mayor 8, Madrid', 610000008, 'demo8@example.test', 'Contacto León', 620000008, 'Seasonal allergies'),
    ('Clara', 'Sol', '2006-05-12', 'Calle Mayor 9, Madrid', 610000009, 'demo9@example.test', 'Contacto Sol', 620000009, 'NONE'),
    ('Eva', 'Luna', '2010-05-12', 'Calle Mayor 10, Madrid', 610000010, 'demo10@example.test', 'Contacto Luna', 620000010, 'Asthma');
SET @current_user_id = 2;
INSERT INTO `Case` (`patient_id`, `specialist_user_id`, `diagnosis`, `status`, `start_date`, `end_date`) VALUES
    (1, 2, 'Hypertension', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (2, 3, 'Dermatitis', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (3, 4, 'Migraine', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (4, 5, 'Knee pain', 'CLOSED', CURRENT_DATE - INTERVAL 30 DAY, CURRENT_DATE - INTERVAL 2 DAY),
    (5, 6, 'Routine review', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (6, 2, 'Hypertension', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (7, 3, 'Dermatitis', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (8, 4, 'Migraine', 'CLOSED', CURRENT_DATE - INTERVAL 30 DAY, CURRENT_DATE - INTERVAL 2 DAY),
    (9, 5, 'Knee pain', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (1, 6, 'Routine review', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (2, 2, 'Hypertension', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (3, 3, 'Dermatitis', 'CLOSED', CURRENT_DATE - INTERVAL 30 DAY, CURRENT_DATE - INTERVAL 2 DAY),
    (4, 4, 'Migraine', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (5, 5, 'Knee pain', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL),
    (6, 6, 'Routine review', 'OPEN', CURRENT_DATE - INTERVAL 30 DAY, NULL);
INSERT INTO `ClinicalRecord` (`case_id`, `observations`, `notes`) VALUES
    (1, 'Stable condition', 'Fictional consultation 1'),
    (2, 'Follow-up advised', 'Fictional consultation 2'),
    (3, 'Symptoms improving', 'Fictional consultation 3'),
    (4, 'Stable condition', 'Fictional consultation 4'),
    (5, 'Follow-up advised', 'Fictional consultation 5'),
    (6, 'Symptoms improving', 'Fictional consultation 6'),
    (7, 'Stable condition', 'Fictional consultation 7'),
    (8, 'Follow-up advised', 'Fictional consultation 8'),
    (9, 'Symptoms improving', 'Fictional consultation 9'),
    (10, 'Stable condition', 'Fictional consultation 10'),
    (11, 'Follow-up advised', 'Fictional consultation 11'),
    (12, 'Symptoms improving', 'Fictional consultation 12'),
    (13, 'Stable condition', 'Fictional consultation 13'),
    (14, 'Follow-up advised', 'Fictional consultation 14'),
    (15, 'Symptoms improving', 'Fictional consultation 15'),
    (1, 'Stable condition', 'Fictional consultation 16'),
    (2, 'Follow-up advised', 'Fictional consultation 17'),
    (3, 'Symptoms improving', 'Fictional consultation 18'),
    (4, 'Stable condition', 'Fictional consultation 19'),
    (5, 'Follow-up advised', 'Fictional consultation 20'),
    (6, 'Symptoms improving', 'Fictional consultation 21'),
    (7, 'Stable condition', 'Fictional consultation 22');
SET @current_user_id = 7;
INSERT INTO `Appointment` (`patient_id`, `specialist_user_id`, `case_id`, `appointment_type`, `datetime`, `reminder_method`, `reminder_offset`, `reminder_status`, `room`) VALUES
    (1, 2, 1, 'Follow-up', NOW() + INTERVAL 1 DAY, 'EMAIL', 2, 1, 'Room 2'),
    (2, 3, 2, 'Follow-up', NOW() + INTERVAL 2 DAY, 'PHONE', 3, 0, 'Room 3'),
    (3, 4, 3, 'Follow-up', NOW() + INTERVAL 3 DAY, 'EMAIL', 1, 1, 'Room 4'),
    (4, 5, 4, 'Follow-up', NOW() + INTERVAL 4 DAY, 'PHONE', 2, 0, 'Room 5'),
    (5, 6, 5, 'Follow-up', NOW() + INTERVAL 5 DAY, 'EMAIL', 3, 1, 'Room 1'),
    (6, 2, 6, 'Follow-up', NOW() + INTERVAL 6 DAY, 'PHONE', 1, 0, 'Room 2'),
    (7, 3, 7, 'Follow-up', NOW() + INTERVAL 7 DAY, 'EMAIL', 2, 1, 'Room 3'),
    (8, 4, 8, 'Follow-up', NOW() + INTERVAL 8 DAY, 'PHONE', 3, 0, 'Room 4'),
    (9, 5, 9, 'Follow-up', NOW() + INTERVAL 9 DAY, 'EMAIL', 1, 1, 'Room 5'),
    (1, 6, 10, 'Follow-up', NOW() + INTERVAL 10 DAY, 'PHONE', 2, 0, 'Room 1'),
    (2, 2, 11, 'Follow-up', NOW() + INTERVAL 11 DAY, 'EMAIL', 3, 1, 'Room 2'),
    (3, 3, 12, 'Follow-up', NOW() + INTERVAL 12 DAY, 'PHONE', 1, 0, 'Room 3'),
    (4, 4, 13, 'Follow-up', NOW() + INTERVAL 13 DAY, 'EMAIL', 2, 1, 'Room 4'),
    (5, 5, 14, 'Follow-up', NOW() + INTERVAL 14 DAY, 'PHONE', 3, 0, 'Room 5'),
    (6, 6, 15, 'Follow-up', NOW() + INTERVAL 15 DAY, 'EMAIL', 1, 1, 'Room 1'),
    (7, 2, NULL, 'Consultation', NOW() + INTERVAL 16 DAY, 'PHONE', 2, 0, 'Room 2'),
    (8, 3, NULL, 'Consultation', NOW() + INTERVAL 17 DAY, 'EMAIL', 3, 1, 'Room 3'),
    (9, 4, NULL, 'Consultation', NOW() + INTERVAL 18 DAY, 'PHONE', 1, 0, 'Room 4');
SET @current_user_id = 9;
INSERT INTO `FinancialTransaction` (`case_id`, `transaction_type`, `amount`, `date`, `description`, `status`) VALUES
    (1, 'Consultation', 85, CURRENT_DATE, 'Fictional billing entry', 'PENDING'),
    (2, 'Consultation', 95, CURRENT_DATE, 'Fictional billing entry', 'REJECTED'),
    (3, 'Consultation', 105, CURRENT_DATE, 'Fictional billing entry', 'PAID'),
    (4, 'Consultation', 115, CURRENT_DATE, 'Fictional billing entry', 'PENDING'),
    (5, 'Refund', -25, CURRENT_DATE, 'Fictional billing entry', 'REJECTED'),
    (6, 'Consultation', 135, CURRENT_DATE, 'Fictional billing entry', 'PAID'),
    (7, 'Consultation', 145, CURRENT_DATE, 'Fictional billing entry', 'PENDING'),
    (8, 'Consultation', 155, CURRENT_DATE, 'Fictional billing entry', 'REJECTED'),
    (9, 'Consultation', 165, CURRENT_DATE, 'Fictional billing entry', 'PAID'),
    (10, 'Refund', -25, CURRENT_DATE, 'Fictional billing entry', 'PENDING'),
    (11, 'Consultation', 185, CURRENT_DATE, 'Fictional billing entry', 'REJECTED'),
    (12, 'Consultation', 195, CURRENT_DATE, 'Fictional billing entry', 'PAID'),
    (13, 'Consultation', 205, CURRENT_DATE, 'Fictional billing entry', 'PENDING'),
    (14, 'Consultation', 215, CURRENT_DATE, 'Fictional billing entry', 'REJECTED'),
    (15, 'Refund', -25, CURRENT_DATE, 'Fictional billing entry', 'PAID'),
    (1, 'Consultation', 235, CURRENT_DATE, 'Fictional billing entry', 'PENDING'),
    (2, 'Consultation', 245, CURRENT_DATE, 'Fictional billing entry', 'REJECTED'),
    (3, 'Consultation', 255, CURRENT_DATE, 'Fictional billing entry', 'PAID');
INSERT INTO `SpecialistPayment` (`case_id`, `hourly_rate`, `hours`, `status`) VALUES
    (1, 65, 1.5, 'PENDING'),
    (2, 70, 2.0, 'UNPAID'),
    (3, 75, 2.5, 'PAID'),
    (4, 80, 3.0, 'PENDING'),
    (5, 85, 3.5, 'UNPAID'),
    (6, 90, 4.0, 'PAID'),
    (7, 95, 4.5, 'PENDING'),
    (8, 100, 5.0, 'UNPAID'),
    (9, 105, 5.5, 'PAID'),
    (10, 110, 6.0, 'PENDING'),
    (11, 115, 6.5, 'UNPAID'),
    (12, 120, 7.0, 'PAID');
INSERT INTO `Budget` (`patient_id`, `approver_id`, `approved_amount`, `start_date`, `end_date`, `details`) VALUES
    (1, 9, 600, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (2, 9, 700, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (3, 9, 800, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (4, 9, 900, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (5, 9, 1000, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (6, 9, 1100, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (7, 9, 1200, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (8, 9, 1300, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (1, 9, 1400, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation'),
    (2, 9, 1500, CURRENT_DATE, CURRENT_DATE + INTERVAL 90 DAY, 'Approved care allocation');
SET @current_user_id = 3;
INSERT INTO `Attachment` (`case_id`, `file_location`, `file_type`, `description`, `uploader_id`) VALUES
    (1, '/demo/case1/report.pdf', 'PDF', 'Medical report', 3),
    (2, '/demo/case2/report.pdf', 'PDF', 'Diagnostic image report', 3),
    (3, '/demo/case3/report.pdf', 'PDF', 'Administrative document', 3),
    (4, '/demo/case4/report.pdf', 'PDF', 'Lab result', 3),
    (5, '/demo/case5/report.pdf', 'PDF', 'Medical report', 3),
    (6, '/demo/case6/report.pdf', 'PDF', 'Diagnostic image report', 3),
    (7, '/demo/case7/report.pdf', 'PDF', 'Administrative document', 3),
    (8, '/demo/case8/report.pdf', 'PDF', 'Lab result', 3),
    (9, '/demo/case9/report.pdf', 'PDF', 'Medical report', 3),
    (10, '/demo/case10/report.pdf', 'PDF', 'Diagnostic image report', 3),
    (11, '/demo/case11/report.pdf', 'PDF', 'Administrative document', 3),
    (12, '/demo/case12/report.pdf', 'PDF', 'Lab result', 3);
INSERT INTO `TreatmentPlan` (`case_id`, `procedures`, `num_sessions`, `est_cost`, `approval_status`) VALUES
    (1, 'Follow-up and monitoring', 1, 100, 1),
    (2, 'Follow-up and monitoring', 2, 200, 0),
    (3, 'Follow-up and monitoring', 3, 300, 1),
    (4, 'Follow-up and monitoring', 4, 400, 0),
    (5, 'Follow-up and monitoring', 5, 500, 1),
    (6, 'Follow-up and monitoring', 0, 600, 0),
    (7, 'Follow-up and monitoring', 1, 700, 1),
    (8, 'Follow-up and monitoring', 2, 800, 0),
    (9, 'Follow-up and monitoring', 3, 900, 1),
    (10, 'Follow-up and monitoring', 4, 1000, 0),
    (11, 'Follow-up and monitoring', 5, 1100, 1);
SET @current_user_id = 3;
INSERT INTO RecordLock (patient_id, locking_user_id) VALUES (1, 3);
UPDATE RecordLock SET status = 'RELEASED' WHERE lock_id = LAST_INSERT_ID();
SET @current_user_id = 2;
INSERT INTO RecordLock (patient_id, locking_user_id) VALUES (1, 2);
UPDATE RecordLock SET status = 'RELEASED' WHERE lock_id = LAST_INSERT_ID();
SET @current_user_id = 3;
INSERT INTO RecordLock (patient_id, locking_user_id) VALUES (1, 3);
UPDATE RecordLock SET status = 'RELEASED' WHERE lock_id = LAST_INSERT_ID();
SET @current_user_id = 2;
INSERT INTO RecordLock (patient_id, locking_user_id) VALUES (1, 2);
UPDATE RecordLock SET status = 'RELEASED' WHERE lock_id = LAST_INSERT_ID();
SET @current_user_id = 3;
INSERT INTO RecordLock (patient_id, locking_user_id) VALUES (5, 3);
UPDATE RecordLock SET status = 'RELEASED' WHERE lock_id = LAST_INSERT_ID();
SET @current_user_id = 2;
INSERT INTO RecordLock (patient_id, locking_user_id) VALUES (6, 2);

-- ============================================================
-- SECTION 5: DEMONSTRATION OPERATIONS
-- ============================================================

SET @current_user_id = 7;
INSERT INTO Patient (first_name,last_name,dob,address,phone,email,emergency_contact_name,emergency_contact_phone) VALUES ('Irene','Costa','1990-04-12','Calle Sol 11, Madrid',610000011,'demo11@example.test','Contacto Costa',620000011);
INSERT INTO `Case` (patient_id,specialist_user_id,start_date) VALUES (11,2,CURRENT_DATE);
INSERT INTO ClinicalRecord (case_id,observations) VALUES (16,'Initial assessment');
INSERT INTO Appointment (patient_id,specialist_user_id,case_id,appointment_type,`datetime`) VALUES (11,2,16,'Review',NOW()+INTERVAL 30 DAY);
INSERT INTO TreatmentPlan (case_id,num_sessions,est_cost) VALUES (16,3,300);
INSERT INTO FinancialTransaction (case_id,transaction_type,amount,`date`,description,status) VALUES (16,'Consultation',100,CURRENT_DATE,'Initial visit','PAID');
INSERT INTO SpecialistPayment (case_id,hourly_rate,hours,status) VALUES (16,80,2,'UNPAID');
SELECT * FROM SpecialistPayment WHERE case_id=16;
UPDATE SpecialistPayment SET hours=3 WHERE case_id=16;
SELECT * FROM SpecialistPayment WHERE case_id=16;
UPDATE TreatmentPlan SET approval_status=TRUE WHERE case_id=16;
UPDATE `Case` SET status='CLOSED',end_date=CURRENT_DATE,diagnosis='Routine review' WHERE case_id=16;
UPDATE Patient SET phone=630000011,email='irene@example.test' WHERE patient_id=11;
DELETE FROM ClinicalRecord WHERE record_id=22;
SET @current_user_id=2;
INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (11,2);
SET @demo_lock=LAST_INSERT_ID();
UPDATE Patient SET medical_history='Routine review completed' WHERE patient_id=11;
UPDATE RecordLock SET `start`=NOW() WHERE lock_id=@demo_lock;
UPDATE RecordLock SET status='RELEASED' WHERE lock_id=@demo_lock;
SET @current_user_id=3;
INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (11,3);
SELECT * FROM RecordLock WHERE patient_id=11;
SELECT * FROM AuditLog WHERE entity='Patient' AND entry_id=11;


-- ============================================================
-- SECTION 6: DEMONSTRATION QUERIES
-- ============================================================

-- Query 1
SELECT * FROM Patient;

-- Query 2
SELECT Specialist.user_id, `User`.name, Specialty.name AS specialty FROM Specialist JOIN `User` USING(user_id) JOIN Specialty USING(specialty_id);

-- Query 3
SELECT c.*, p.first_name,p.last_name,u.name AS specialist FROM `Case` c JOIN Patient p USING(patient_id) JOIN `User` u ON u.user_id=c.specialist_user_id;

-- Query 4
SELECT * FROM `Case` WHERE status='OPEN';

-- Query 5
SELECT r.* FROM ClinicalRecord r JOIN `Case` c USING(case_id) WHERE c.patient_id=1;

-- Query 6
SELECT a.*,p.first_name,p.last_name,u.name AS specialist FROM Appointment a JOIN Patient p USING(patient_id) JOIN `User` u ON u.user_id=a.specialist_user_id WHERE a.`datetime`>NOW() ORDER BY a.`datetime`;

-- Query 7
SELECT * FROM Appointment WHERE specialist_user_id=2;

-- Query 8
SELECT s.user_id,COUNT(c.case_id) AS case_count FROM Specialist s LEFT JOIN `Case` c ON c.specialist_user_id=s.user_id GROUP BY s.user_id;

-- Query 9
SELECT s.user_id,COUNT(DISTINCT c.patient_id) AS patient_count FROM Specialist s LEFT JOIN `Case` c ON c.specialist_user_id=s.user_id GROUP BY s.user_id;

-- Query 10
SELECT p.* FROM Patient p LEFT JOIN `Case` c USING(patient_id) WHERE c.case_id IS NULL;

-- Query 11
SELECT c.* FROM `Case` c LEFT JOIN TreatmentPlan t USING(case_id) WHERE t.plan_id IS NULL;

-- Query 12
SELECT * FROM TreatmentPlan WHERE approval_status=FALSE;

-- Query 13
SELECT p.patient_id,COALESCE(SUM(f.amount),0) AS paid_total FROM Patient p LEFT JOIN `Case` c USING(patient_id) LEFT JOIN FinancialTransaction f ON f.case_id=c.case_id AND f.status='PAID' GROUP BY p.patient_id;

-- Query 14
SELECT s.user_id,COALESCE(SUM(p.total_amount),0) AS unpaid_total FROM Specialist s LEFT JOIN `Case` c ON c.specialist_user_id=s.user_id LEFT JOIN SpecialistPayment p ON p.case_id=c.case_id AND p.status='UNPAID' GROUP BY s.user_id;

-- Query 15
SELECT p.first_name,p.last_name,b.* FROM Patient p LEFT JOIN Budget b USING(patient_id);

-- Query 16
SELECT a.* FROM Attachment a JOIN `Case` c USING(case_id) WHERE c.patient_id=1;

-- Query 17
SELECT l.*,u.name FROM RecordLock l JOIN `User` u ON u.user_id=l.locking_user_id WHERE l.status='ACTIVE' AND l.expires_at>NOW();

-- Query 18
SELECT l.*,CASE WHEN status='ACTIVE' AND expires_at<=NOW() THEN 'EXPIRED' ELSE status END AS effective_status FROM RecordLock l;

-- Query 19
SELECT * FROM AuditLog WHERE entity='Patient' AND entry_id=11 ORDER BY audit_id;

-- Query 20
SELECT u.user_id,u.name,SUM(CASE WHEN a.action='INSERT' THEN 1 ELSE 0 END) AS inserts,SUM(CASE WHEN a.action='UPDATE' THEN 1 ELSE 0 END) AS attribute_updates,SUM(CASE WHEN a.action='DELETE' THEN 1 ELSE 0 END) AS deletes FROM `User` u LEFT JOIN AuditLog a USING(user_id) GROUP BY u.user_id,u.name;


-- ============================================================
-- SECTION 7: CONSTRAINT AND TRIGGER TESTING
-- ============================================================

-- Run each commented test independently. Roll back after testing.
-- Use a fresh execution for predictable IDs. Tests using effective locks require fresh locks.

-- Duplicate PK
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE Specialty SET specialty_id=2 WHERE specialty_id=1;
-- ROLLBACK;

-- Foreign key
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE Specialist SET specialty_id=999 WHERE user_id=2;
-- ROLLBACK;

-- NOT NULL
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE Specialty SET description=NULL WHERE specialty_id=1;
-- ROLLBACK;

-- Unique specialty
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE Specialty SET name='Cardiology' WHERE specialty_id=2;
-- ROLLBACK;

-- Unique hash
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `User` SET passwd_hash='demo-hash-1' WHERE user_id=2;
-- ROLLBACK;

-- Role CHECK
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `User` SET role='OTHER' WHERE user_id=7;
-- ROLLBACK;

-- Boolean CHECK
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `User` SET active_status=2 WHERE user_id=7;
-- ROLLBACK;

-- Restrictive FK
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- DELETE FROM Specialty WHERE specialty_id=1;
-- ROLLBACK;

-- Specialist role insert
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- INSERT INTO Specialist (user_id,specialty_id,payment_rule) VALUES (7,1,'Hourly');
-- ROLLBACK;

-- Specialist role update
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `User` SET role='ADMIN' WHERE user_id=2;
-- ROLLBACK;

-- Patient future DOB
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Patient` SET dob=CURRENT_DATE+INTERVAL 1 DAY WHERE patient_id=1;
-- ROLLBACK;

-- Patient short phone
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Patient` SET phone=123 WHERE patient_id=1;
-- ROLLBACK;

-- Patient long phone
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Patient` SET phone=1234567890 WHERE patient_id=1;
-- ROLLBACK;

-- Patient emergency phone
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Patient` SET emergency_contact_phone=12 WHERE patient_id=1;
-- ROLLBACK;

-- Patient email
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Patient` SET email='bad' WHERE patient_id=1;
-- ROLLBACK;

-- Case status
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Case` SET status='BAD' WHERE case_id=1;
-- ROLLBACK;

-- Case date order
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Case` SET status='CLOSED',end_date=start_date-INTERVAL 1 DAY WHERE case_id=1;
-- ROLLBACK;

-- Case open end date
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Case` SET end_date=CURRENT_DATE WHERE case_id=1;
-- ROLLBACK;

-- Case closed no end
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Case` SET status='CLOSED' WHERE case_id=1;
-- ROLLBACK;

-- Case immutable patient
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Case` SET patient_id=2 WHERE case_id=1;
-- ROLLBACK;

-- Appointment past update
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Appointment` SET `datetime`=NOW()-INTERVAL 1 DAY WHERE appointment_id=1;
-- ROLLBACK;

-- Appointment patient mismatch
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Appointment` SET patient_id=2 WHERE appointment_id=1;
-- ROLLBACK;

-- Appointment status
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Appointment` SET status='BAD' WHERE appointment_id=1;
-- ROLLBACK;

-- Appointment method
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Appointment` SET reminder_method='BAD' WHERE appointment_id=1;
-- ROLLBACK;

-- Appointment negative offset
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Appointment` SET reminder_offset=-1 WHERE appointment_id=1;
-- ROLLBACK;

-- Appointment zero offset
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Appointment` SET reminder_offset=0 WHERE appointment_id=1;
-- ROLLBACK;

-- FinancialTransaction status
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `FinancialTransaction` SET status='BAD' WHERE transaction_id=1;
-- ROLLBACK;

-- SpecialistPayment negative rate
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `SpecialistPayment` SET hourly_rate=-1 WHERE payment_id=1;
-- ROLLBACK;

-- SpecialistPayment zero hours
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `SpecialistPayment` SET hours=0 WHERE payment_id=1;
-- ROLLBACK;

-- SpecialistPayment status
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `SpecialistPayment` SET status='BAD' WHERE payment_id=1;
-- ROLLBACK;

-- Budget amount
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Budget` SET approved_amount=0 WHERE budget_id=1;
-- ROLLBACK;

-- Budget dates
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `Budget` SET end_date=start_date-INTERVAL 1 DAY WHERE budget_id=1;
-- ROLLBACK;

-- TreatmentPlan cost
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `TreatmentPlan` SET est_cost=-1 WHERE plan_id=1;
-- ROLLBACK;

-- TreatmentPlan negative sessions
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `TreatmentPlan` SET num_sessions=-1 WHERE plan_id=1;
-- ROLLBACK;

-- TreatmentPlan too many sessions
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE `TreatmentPlan` SET num_sessions=200 WHERE plan_id=1;
-- ROLLBACK;

-- Past appointment insert
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- INSERT INTO Appointment (patient_id,specialist_user_id,appointment_type,`datetime`) VALUES (1,2,'Review',NOW()-INTERVAL 1 DAY);
-- ROLLBACK;

-- Duplicate specialist
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- INSERT INTO Appointment (patient_id,specialist_user_id,appointment_type,`datetime`) SELECT 2,2,'Review',`datetime` FROM Appointment WHERE appointment_id=1;
-- ROLLBACK;

-- Duplicate patient
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- INSERT INTO Appointment (patient_id,specialist_user_id,appointment_type,`datetime`) SELECT 1,3,'Review',`datetime` FROM Appointment WHERE appointment_id=1;
-- ROLLBACK;

-- Duplicate treatment plan
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- INSERT INTO TreatmentPlan (case_id,num_sessions,est_cost) VALUES (1,1,1);
-- ROLLBACK;

-- Success calculated amount correction
-- Expected: success
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE SpecialistPayment SET total_amount=1 WHERE payment_id=1;
-- SELECT * FROM SpecialistPayment WHERE payment_id=1;
-- ROLLBACK;

-- Missing actor
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=NULL;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- ROLLBACK;

-- Wrong owner
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- ROLLBACK;

-- Second lock
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- ROLLBACK;

-- Reactivate released
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=3;
-- UPDATE RecordLock SET status='ACTIVE' WHERE lock_id=1;
-- ROLLBACK;

-- Delete history
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=3;
-- DELETE FROM RecordLock WHERE lock_id=1;
-- ROLLBACK;

-- Other owner renewal
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE RecordLock SET `start`=NOW() WHERE lock_id=@test_lock;
-- ROLLBACK;

-- Other owner release
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE RecordLock SET status='RELEASED' WHERE lock_id=@test_lock;
-- ROLLBACK;

-- Change lock patient
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=2;
-- UPDATE RecordLock SET patient_id=2 WHERE lock_id=@test_lock;
-- ROLLBACK;

-- Change lock owner
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=2;
-- UPDATE RecordLock SET locking_user_id=3 WHERE lock_id=@test_lock;
-- ROLLBACK;

-- Direct expiration
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=2;
-- UPDATE RecordLock SET expires_at=NOW()+INTERVAL 1 HOUR WHERE lock_id=@test_lock;
-- ROLLBACK;

-- Premature expiration
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=2;
-- UPDATE RecordLock SET status='EXPIRED' WHERE lock_id=@test_lock;
-- ROLLBACK;

-- Locked Patient update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `Patient` SET phone=phone WHERE patient_id=1;
-- ROLLBACK;

-- Locked Case update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `Case` SET diagnosis=diagnosis WHERE case_id=1;
-- ROLLBACK;

-- Locked Case delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `Case` WHERE case_id=1;
-- ROLLBACK;

-- Locked ClinicalRecord update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `ClinicalRecord` SET notes=notes WHERE record_id=1;
-- ROLLBACK;

-- Locked ClinicalRecord delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `ClinicalRecord` WHERE record_id=1;
-- ROLLBACK;

-- Locked Appointment update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `Appointment` SET room=room WHERE appointment_id=1;
-- ROLLBACK;

-- Locked Appointment delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `Appointment` WHERE appointment_id=1;
-- ROLLBACK;

-- Locked FinancialTransaction update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `FinancialTransaction` SET description=description WHERE transaction_id=1;
-- ROLLBACK;

-- Locked FinancialTransaction delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `FinancialTransaction` WHERE transaction_id=1;
-- ROLLBACK;

-- Locked Attachment update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `Attachment` SET description=description WHERE attachment_id=1;
-- ROLLBACK;

-- Locked Attachment delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `Attachment` WHERE attachment_id=1;
-- ROLLBACK;

-- Locked SpecialistPayment update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `SpecialistPayment` SET hours=hours WHERE payment_id=1;
-- ROLLBACK;

-- Locked SpecialistPayment delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `SpecialistPayment` WHERE payment_id=1;
-- ROLLBACK;

-- Locked Budget update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `Budget` SET details=details WHERE budget_id=1;
-- ROLLBACK;

-- Locked Budget delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `Budget` WHERE budget_id=1;
-- ROLLBACK;

-- Locked TreatmentPlan update (administrator cannot override)
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE `TreatmentPlan` SET procedures=procedures WHERE plan_id=1;
-- ROLLBACK;

-- Locked TreatmentPlan delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM `TreatmentPlan` WHERE plan_id=1;
-- ROLLBACK;

-- Locked patient delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (10,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- DELETE FROM Patient WHERE patient_id=10;
-- ROLLBACK;

-- Locked clinical insert
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- INSERT INTO ClinicalRecord (case_id) VALUES (1);
-- ROLLBACK;

-- Move out of locked case
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE ClinicalRecord SET case_id=2 WHERE record_id=1;
-- ROLLBACK;

-- Move into locked case
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (1,2);
-- SET @test_lock=LAST_INSERT_ID();
-- SET @current_user_id=1;
-- UPDATE ClinicalRecord SET case_id=1 WHERE record_id=2;
-- ROLLBACK;

-- Invalid audit actor NULL
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=NULL;
-- UPDATE Patient SET phone=640000001 WHERE patient_id=1;
-- ROLLBACK;

-- Invalid audit actor 99999
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=99999;
-- UPDATE Patient SET phone=640000001 WHERE patient_id=1;
-- ROLLBACK;

-- Audit update
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- UPDATE AuditLog SET entity='Fake' WHERE audit_id=1;
-- ROLLBACK;

-- Audit delete
-- Expected: rejection by the indicated constraint or trigger
-- START TRANSACTION;
-- SET @current_user_id=1;
-- DELETE FROM AuditLog WHERE audit_id=1;
-- ROLLBACK;

-- Success audit no-op and NULL change
-- Expected: success
-- START TRANSACTION;
-- SET @current_user_id=1;
-- SELECT COUNT(*) FROM AuditLog;
-- UPDATE `Case` SET diagnosis=diagnosis WHERE case_id=1;
-- SELECT COUNT(*) FROM AuditLog;
-- UPDATE `Case` SET diagnosis=NULL WHERE case_id=1;
-- SELECT * FROM AuditLog WHERE entity='Case' AND entry_id=1 ORDER BY audit_id;
-- ROLLBACK;
-- Manual expiration test (run outside a transaction):
-- SET @current_user_id=2;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (10,2);
-- SET @expired_lock=LAST_INSERT_ID();
-- Wait until expires_at has passed (ten minutes).
-- UPDATE RecordLock SET `start`=NOW() WHERE lock_id=@expired_lock; -- must fail
-- SET @current_user_id=3;
-- INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (10,3); -- succeeds
-- SELECT * FROM RecordLock WHERE patient_id=10;
-- Two-session test (use patient 9, initially unlocked):
-- Session A: SET @current_user_id=2; START TRANSACTION;
-- Session A: INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (9,2);
-- Session B: SET @current_user_id=3; START TRANSACTION;
-- Session B: INSERT INTO RecordLock (patient_id,locking_user_id) VALUES (9,3);
-- Session A: COMMIT;
-- Session B should wait then reject the conflicting acquisition (or encounter a deadlock).
-- Session B: ROLLBACK;
-- Session A: UPDATE RecordLock SET status='RELEASED' WHERE patient_id=9 AND status='ACTIVE';
-- Audit rollback test: record count before and after the following transaction must match.
-- SET @current_user_id=1;
-- SELECT COUNT(*) FROM AuditLog;
-- START TRANSACTION;
-- UPDATE Patient SET phone=640000001 WHERE patient_id=1;
-- ROLLBACK;
-- SELECT COUNT(*) FROM AuditLog;

