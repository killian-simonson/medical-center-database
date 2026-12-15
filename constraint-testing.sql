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

