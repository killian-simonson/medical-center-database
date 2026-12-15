USE MedicalCenter;
set @current_user_id = 7;
INSERT INTO RecordLock (patient_id, locking_user_id) VALUES (2, 7);
UPDATE RecordLock SET status='RELEASED' WHERE lock_id = LAST_INSERT_ID();
set @current_user_id = 6;
UPDATE Patient SET address='nowhere' WHERE patient_id=2;

