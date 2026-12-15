# MedicalCenter — MySQL Database Implementation

## 1. Objective

Generate a complete, functional MySQL script implementing a medical center management database called `MedicalCenter`, based on the attached ER diagram and relational schema and the specifications outlined in this prompt.

The project is a demonstration of a relational database, not the development of a functional application. All functionality should be implemented and demonstrable directly through MySQL Workbench.

The script must include:

- Creation of the database.
- Creation of all 13 tables in the appropriate dependency order.
- Primary keys, foreign keys, candidate keys, and unique constraints.
- NOT NULL restrictions and default values.
- CHECK constraints.
- Triggers for validation, calculations, record locking, and audit logging.
- Comprehensive, realistic sample data.
- Demonstration queries.
- Commented-out tests demonstrating the enforcement of constraints and triggers.

The final deliverable should be one complete, self-contained SQL file named `MedicalCenter.sql`.

## 2. General Programming and Formatting Requirements

The SQL should be compatible with MySQL 8.0.16 or later and executable through MySQL Workbench.

The code should be written at the level of an undergraduate computer science database course. It should be straightforward, understandable, and appropriately commented.

Adhere to the following programming principles:

- Prioritize readability over brevity. Do not sacrifice readability to reduce the number of characters or lines.
- Retain all table names and attribute names exactly as specified.
- Do not introduce unnecessary tables or attributes.
- Use descriptive names for triggers, constraints, and local variables.
- Capitalize SQL keywords consistently.
- Use consistent indentation throughout the script.
- Place individual attributes, constraints, and foreign keys on separate lines where appropriate.
- Use explicit column names in INSERT statements.
- Use descriptive aliases in queries rather than unnecessarily abbreviated aliases.
- Use straightforward IF statements, SELECT statements, JOINs, and other conventional SQL mechanisms.
- Avoid dynamic SQL, cursors, unnecessary nesting, and unnecessarily complex programming techniques.
- Do not create stored procedures, stored functions, views, or scheduled events.
- Do not explicitly specify a storage engine in the CREATE TABLE statements. Assume InnoDB is the default storage engine.- Use `utf8mb4` as the character set.
- Use backticks around identifiers where necessary to avoid conflicts with MySQL keywords, particularly `Case`.
- Use restrictive foreign key deletion and update behavior. Do not automatically cascade deletions of medical or financial records.
- Do not disable foreign key checks to circumvent dependency requirements.
- Do not introduce additional business rules beyond those specified in this prompt.

The relational schema takes precedence over the ER diagram where the two disagree. However, the explicit specifications in this prompt take precedence over both documents, as some decisions have been made since their creation.

If any requirement cannot be implemented as specified in MySQL, explain the limitation and propose the simplest appropriate alternative. Do not silently omit a requirement.

## 3. Script Organization

Organize the SQL script into the following clearly labeled sections, in this order:

1. Database initialization
2. Table creation
3. Trigger creation
   - Attribute validation and automatic calculations
   - RecordLock management
   - Enforcement of patient record locks
   - AuditLog generation and protection
4. Sample data insertion
5. Demonstration of database operations
6. Demonstration queries
7. Constraint and trigger testing

Use prominent comment separators for each major section and smaller comment headings for individual tables and groups of triggers.

For example:

```sql
-- ============================================================
-- SECTION 2: TABLE CREATION
-- ============================================================

-- ------------------------------------------------------------
-- Patient
-- ------------------------------------------------------------
```

Create all tables before creating any triggers. Create all triggers before inserting sample data so that the sample data is subject to the same constraints and auditing mechanisms as subsequent database operations.

## 4. Database Initialization

Name the database `MedicalCenter`.

The script should delete and recreate the database upon execution, allowing it to be run repeatedly from a clean state.

Include a prominent warning in the comments that executing the script will delete any existing database named `MedicalCenter` and all of its contents.

Use the following general structure:

```sql
DROP DATABASE IF EXISTS MedicalCenter;
CREATE DATABASE MedicalCenter
    CHARACTER SET utf8mb4;
USE MedicalCenter;
```

## 5. Tables and Attributes

Implement all 13 tables described below.

For the purposes of this specification:

- PK means PRIMARY KEY.
- FK means FOREIGN KEY.
- NN means NOT NULL.
- AUTOINC means AUTO_INCREMENT.
- UNIQUE means a unique constraint.
- DEFAULT or DEF specifies a default value.

Attributes not explicitly designated as NOT NULL should permit NULL, unless their participation in a primary key prohibits it.

All foreign key attributes referencing integer primary keys should also be integers.

### 5.1 Patient

Attributes:

- `patient_id`: INT, PK, AUTOINC
- `first_name`: VARCHAR(30), NN
- `last_name`: VARCHAR(30), NN
- `dob`: DATE, NN
- `address`: VARCHAR(50), NN
- `phone`: INT, NN
- `email`: VARCHAR(30), NN
- `emergency_contact_name`: VARCHAR(60), NN
- `emergency_contact_phone`: INT, NN
- `medical_history`: VARCHAR(5000), NN, DEFAULT 'NONE'
- `reg_date`: DATE, NN

Constraints and triggers:

- `phone` must contain exactly nine numerical digits.
- `emergency_contact_phone` must contain exactly nine numerical digits.
- Retain INT as the data type for both phone numbers. Use a numerical range to enforce the nine-digit requirement.
- `email` must follow a basic email format containing an @ symbol and a subsequent period, with nonempty components.
- `dob` cannot be after the current date. Enforce this upon insertion and update.
- Automatically populate `reg_date` with the current date upon insertion.

### 5.2 User

Attributes:

- `user_id`: INT, PK, AUTOINC
- `name`: VARCHAR(100), NN
- `passwd_salt`: VARCHAR(255), NN
- `passwd_hash`: VARCHAR(255), NN, UNIQUE
- `role`: VARCHAR(50), NN
- `active_status`: BOOLEAN, NN, DEFAULT FALSE

Constraints:

- `role` must be one of:
  - 'ADMIN'
  - 'SPECIALIST'
  - 'RECEPTIONIST'
  - 'ACCOUNTANT'
- `active_status` must represent a Boolean value.
- Password hashes must be unique, as specified in the relational schema.

The User table represents users of the hypothetical medical center application, not actual MySQL user accounts.

Do not create separate MySQL accounts, grants, or permissions.

### 5.3 Specialty

Attributes:

- `specialty_id`: INT, PK, AUTOINC
- `name`: VARCHAR(200), NN, UNIQUE
- `description`: VARCHAR(1000), NN

Constraints:

- Each specialty must have a unique name.

### 5.4 Specialist

Attributes:

- `user_id`: INT, PK, FK referencing User.user_id
- `specialty_id`: INT, NN, FK referencing Specialty.specialty_id
- `professional_details`: VARCHAR(5000)
- `payment_rule`: VARCHAR(200), NN

Constraints and triggers:

- Specialist is a subtype of User.
- Use `user_id` as both the primary key and foreign key.
- Do not introduce a separate `specialist_id` attribute.
- Do not duplicate attributes inherited from User.
- Every Specialist must correspond to an existing User whose role is 'SPECIALIST'.
- Enforce this requirement upon insertion and relevant updates to Specialist.
- Prevent a User associated with an existing Specialist record from having their role changed to anything other than 'SPECIALIST'.

### 5.5 RecordLock

Attributes:

- `lock_id`: INT, PK, AUTOINC
- `patient_id`: INT, NN, FK referencing Patient.patient_id
- `locking_user_id`: INT, NN, FK referencing User.user_id
- `start`: DATETIME, NN
- `expires_at`: DATETIME, NN
- `status`: VARCHAR(10), NN, DEFAULT 'ACTIVE'

Constraints:

- `status` must be one of:
  - 'ACTIVE'
  - 'RELEASED'
  - 'EXPIRED'
- `expires_at` must be after `start`.
- A patient cannot have more than one effective lock at any given time.

An effective lock is a record whose status is 'ACTIVE' and whose expiration timestamp is later than the current datetime.

Note that this table differs slightly from the attached relational schema. The new `lock_id` primary key is intentional. It allows historical locks to be retained and permits the same user to acquire multiple locks on the same patient over time.

Do not use a composite primary key or a unique constraint on the combination of `patient_id` and `locking_user_id`.

The complete locking mechanism is specified in Section 8.

### 5.6 Case

Attributes:

- `case_id`: INT, PK, AUTOINC
- `patient_id`: INT, NN, FK referencing Patient.patient_id
- `specialist_user_id`: INT, NN, FK referencing Specialist.user_id
- `diagnosis`: VARCHAR(500)
- `status`: VARCHAR(20), NN, DEFAULT 'OPEN'
- `start_date`: DATE, NN
- `end_date`: DATE

Constraints and triggers:

- `status` must be either 'OPEN' or 'CLOSED'.
- If `end_date` is not NULL, it must be greater than or equal to `start_date`.
- If `status` is 'OPEN', `end_date` must be NULL.
- If `status` is 'CLOSED', `end_date` must not be NULL.
- Once a Case has been created, its `patient_id` cannot be changed.
- A patient may have multiple cases.
- A specialist may be assigned multiple cases.

### 5.7 ClinicalRecord

Attributes:

- `record_id`: INT, PK, AUTOINC
- `case_id`: INT, NN, FK referencing Case.case_id
- `observations`: VARCHAR(5000), NN, DEFAULT 'None'
- `notes`: VARCHAR(5000), NN, DEFAULT 'None'
- `clinical_fields`: VARCHAR(2000), NN, DEFAULT 'None'

Constraints:

- Each ClinicalRecord must be associated with an existing Case.
- A Case may have multiple ClinicalRecords.

### 5.8 Appointment

Attributes:

- `appointment_id`: INT, PK, AUTOINC
- `patient_id`: INT, NN, FK referencing Patient.patient_id
- `specialist_user_id`: INT, NN, FK referencing Specialist.user_id
- `case_id`: INT, FK referencing Case.case_id
- `appointment_type`: VARCHAR(200), NN
- `datetime`: DATETIME, NN
- `status`: VARCHAR(20), NN, DEFAULT 'SCHEDULED'
- `reminder_method`: VARCHAR(10), NN, DEFAULT 'EMAIL'
- `reminder_offset`: INT, NN, DEFAULT 1
- `reminder_status`: BOOLEAN, NN, DEFAULT TRUE
- `room`: VARCHAR(200)

Constraints and triggers:

- `status` must be either 'SCHEDULED' or 'COMPLETE'.
- `reminder_method` must be either 'EMAIL' or 'PHONE'.
- `reminder_offset` must be strictly greater than zero. It represents the number of days before the appointment that a reminder should be sent.
- `reminder_status` must represent a Boolean value.
- Upon insertion, `datetime` must be after the current date and time.
- Upon update, if `datetime` is modified, its new value must be after the current date and time.
- Updates to unrelated attributes of existing appointments must not be rejected merely because the appointment has already occurred.
- `case_id` is optional.
- If `case_id` is not NULL, the appointment's `patient_id` must match the patient associated with the corresponding Case.
- Enforce the patient consistency requirement upon insertion and update.
- The appointment's specialist does not necessarily have to match the specialist assigned to the Case.
- A specialist cannot have two appointments at the exact same datetime.
- A patient cannot have two appointments at the exact same datetime.

Implement the last two requirements using separate composite UNIQUE constraints:

- (`specialist_user_id`, `datetime`)
- (`patient_id`, `datetime`)

Do not implement appointment duration or overlapping time intervals, since no duration attribute exists in the schema.

Do not implement actual email or telephone reminders. The database only stores the information necessary for such functionality.

### 5.9 FinancialTransaction

Attributes:

- `transaction_id`: INT, PK, AUTOINC
- `case_id`: INT, NN, FK referencing Case.case_id
- `transaction_type`: VARCHAR(100), NN
- `amount`: DECIMAL(12,2), NN
- `date`: DATE, NN
- `description`: VARCHAR(1000), NN
- `reference`: VARCHAR(200)
- `status`: VARCHAR(25), NN

Constraints:

- `status` must be one of:
  - 'PENDING'
  - 'REJECTED'
  - 'PAID'
- Negative transaction amounts are permitted, for example, to represent refunds.
- Do not impose an undocumented list of transaction types.
- Each FinancialTransaction must be associated with an existing Case.

### 5.10 Attachment

Attributes:

- `attachment_id`: INT, PK, AUTOINC
- `case_id`: INT, NN, FK referencing Case.case_id
- `file_location`: VARCHAR(150), NN
- `file_type`: VARCHAR(20), NN
- `description`: VARCHAR(100)
- `upload_time`: DATETIME, NN
- `uploader_id`: INT, NN, FK referencing User.user_id

Constraints and triggers:

- Automatically populate `upload_time` with the current datetime upon insertion.
- Each Attachment must be associated with an existing Case.
- Each Attachment must identify an existing User as its uploader.

Do not store actual files or binary data. Store representative file paths and file metadata.

### 5.11 SpecialistPayment

Attributes:

- `payment_id`: INT, PK, AUTOINC
- `case_id`: INT, NN, FK referencing Case.case_id
- `hourly_rate`: DECIMAL(10,2), NN
- `hours`: DECIMAL(6,2), NN
- `total_amount`: DECIMAL(10,2), NN
- `status`: VARCHAR(20), NN

Constraints and triggers:

- `hourly_rate` must be strictly greater than zero.
- `hours` must be strictly greater than zero.
- `status` must be one of:
  - 'UNPAID'
  - 'PENDING'
  - 'PAID'
- Automatically calculate `total_amount` as `hourly_rate * hours` upon insertion.
- Recalculate `total_amount` upon update.
- Do not permit a manually supplied value of `total_amount` to become inconsistent with the hourly rate and number of hours.
- Round the calculated value to two decimal places.

Do not introduce a separate specialist foreign key. The specialist associated with a payment can be identified through its Case.

### 5.12 Budget

Attributes:

- `budget_id`: INT, PK, AUTOINC
- `patient_id`: INT, NN, FK referencing Patient.patient_id
- `approver_id`: INT, NN, FK referencing User.user_id
- `approved_amount`: DECIMAL(10,2), NN
- `start_date`: DATE, NN
- `end_date`: DATE, NN
- `details`: VARCHAR(2000), NN
- `approved_at`: DATETIME, NN

Constraints and triggers:

- `approved_amount` must be strictly greater than zero.
- `end_date` must be greater than or equal to `start_date`.
- Automatically populate `approved_at` with the current datetime upon insertion.
- The approver must correspond to an existing User.
- Do not restrict the approver to a particular User role.
- A patient may have multiple budgets.

### 5.13 TreatmentPlan

Attributes:

- `plan_id`: INT, PK, AUTOINC
- `case_id`: INT, NN, UNIQUE, FK referencing Case.case_id
- `procedures`: VARCHAR(5000)
- `num_sessions`: INT, NN
- `est_cost`: DECIMAL(10,2), NN
- `approval_status`: BOOLEAN, NN, DEFAULT FALSE

Constraints:

- `num_sessions` must be greater than or equal to zero and strictly less than 200.
- `est_cost` must be greater than or equal to zero.
- `approval_status` must represent a Boolean value.
- A Case may have at most one TreatmentPlan.
- A Case is permitted to exist without a TreatmentPlan.
- Enforce the one-to-one relationship through the UNIQUE constraint on `case_id`.

### 5.14 AuditLog

Attributes:

- `audit_id`: INT, PK, AUTOINC
- `user_id`: INT, NN, FK referencing User.user_id
- `entity`: VARCHAR(30), NN
- `entry_id`: INT, NN
- `action`: VARCHAR(10), NN
- `timestamp`: DATETIME, NN
- `attribute_name`: VARCHAR(50)
- `old_value`: VARCHAR(5000)
- `new_value`: VARCHAR(5000)

Constraints:

- `action` must be one of:
  - 'INSERT'
  - 'UPDATE'
  - 'DELETE'
- `entry_id` represents the primary key of the affected record.
- `entity` represents the name of the affected table.
- Do not attempt to make `entry_id` a foreign key, since it can reference records from multiple tables, including records that have subsequently been deleted.
- Prevent modification and deletion of existing AuditLog entries through triggers.

The complete audit logging mechanism is specified in Section 9.

Note: There are 13 distinct tables in the original schema plus AuditLog, making 14 tables in total. Implement all 14 tables enumerated in this section.

## 6. Foreign Keys and Table Creation Order

Create the tables in an order that ensures every referenced table exists before its foreign keys are declared.

A suitable creation order is:

1. Patient
2. User
3. Specialty
4. Specialist
5. RecordLock
6. Case
7. ClinicalRecord
8. Appointment
9. FinancialTransaction
10. Attachment
11. SpecialistPayment
12. Budget
13. TreatmentPlan
14. AuditLog

Declare all foreign keys within the corresponding CREATE TABLE statements.

The following is the complete list of foreign key relationships:

- Specialist.user_id → User.user_id
- Specialist.specialty_id → Specialty.specialty_id
- RecordLock.patient_id → Patient.patient_id
- RecordLock.locking_user_id → User.user_id
- Case.patient_id → Patient.patient_id
- Case.specialist_user_id → Specialist.user_id
- ClinicalRecord.case_id → Case.case_id
- Appointment.patient_id → Patient.patient_id
- Appointment.specialist_user_id → Specialist.user_id
- Appointment.case_id → Case.case_id
- FinancialTransaction.case_id → Case.case_id
- Attachment.case_id → Case.case_id
- Attachment.uploader_id → User.user_id
- SpecialistPayment.case_id → Case.case_id
- Budget.patient_id → Patient.patient_id
- Budget.approver_id → User.user_id
- TreatmentPlan.case_id → Case.case_id
- AuditLog.user_id → User.user_id

Use descriptive constraint names, such as:

```sql
CONSTRAINT fk_case_patient
    FOREIGN KEY (patient_id)
    REFERENCES Patient(patient_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
```

## 7. General Trigger Implementation

Use CHECK constraints for straightforward restrictions involving values within the same row.

Use triggers for:

- Restrictions involving the current date or time.
- Restrictions involving records in other tables.
- Automatically calculated attributes.
- Restrictions involving changes to existing attributes.
- Record locking.
- Audit logging.

Do not use nondeterministic functions such as NOW() or CURRENT_DATE() inside CHECK constraints where MySQL prohibits them.

Use BEFORE INSERT and BEFORE UPDATE triggers for validation and automatic calculations.

Use BEFORE DELETE triggers where deletion must be prevented under certain circumstances.

Use AFTER INSERT, AFTER UPDATE, and AFTER DELETE triggers for audit logging.

Use the following general syntax to reject invalid operations:

```sql
SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Descriptive explanation of the error.';
```

Every error message should clearly describe the restriction that was violated.

Use DELIMITER statements appropriately when defining triggers.

Where multiple triggers exist for the same table, event, and timing, ensure that they execute in an appropriate and deterministic order. Alternatively, combine related validation mechanisms into a single trigger when doing so improves readability.

Ensure that automatically populated NOT NULL attributes can be omitted from INSERT statements and successfully populated by their BEFORE INSERT triggers under MySQL's strict SQL mode. If an implementation-specific default is necessary, explain it in a comment.

Use MySQL's NULL-safe equality operator (`<=>`) when detecting attribute changes that may involve NULL values.

Do not use ordinary inequality comparisons where they would fail to detect changes from NULL to a non-NULL value or vice versa.

## 8. Record Locking Mechanism

### 8.1 Purpose

The database must implement a patient-level record locking mechanism.

When a user acquires a lock on a patient, other users must be prevented from modifying that patient's record or any associated records until the lock is released or expires.

The mechanism should simulate the prevention of simultaneous modifications to medical and administrative records by multiple users.

Reading records must remain unrestricted.

The locking mechanism must be implemented using triggers, without stored procedures, stored functions, scheduled events, or application code.

### 8.2 Identification of the Current User

Use a MySQL session variable named `@current_user_id` to represent the currently logged-in hospital user.

For example:

```sql
SET @current_user_id = 1;
```

The value corresponds to User.user_id.

Before any operation requiring user identification:

- Verify that `@current_user_id` is not NULL.
- Verify that the identified User exists.
- Reject the operation if either requirement is violated.

Use the same session variable for record locking and audit logging.

Do not confuse the MySQL account executing the SQL script with the hospital user represented by this variable.

This is a demonstration mechanism, not a production authentication or authorization system.

### 8.3 Effective Locks

A lock is effective if and only if both of the following conditions are satisfied:

```sql
status = 'ACTIVE'
AND expires_at > NOW()
```

A lock whose expiration timestamp has passed must not prevent operations, regardless of whether its stored status remains 'ACTIVE'.

Do not create a scheduled event to automatically update expired locks.

The stored status may remain 'ACTIVE' after expiration. The expiration timestamp determines whether the lock is actually effective.

### 8.4 Lock Acquisition

A user acquires a lock by inserting a new record into RecordLock.

For example:

```sql
SET @current_user_id = 2;

INSERT INTO RecordLock (
    patient_id,
    locking_user_id
)
VALUES (
    1,
    2
);
```

Create a BEFORE INSERT trigger on RecordLock that performs the following operations:

1. Verify that `@current_user_id` identifies an existing User.
2. Verify that `locking_user_id` matches `@current_user_id`.
3. Check whether the specified patient already has an effective lock.
4. If an effective lock exists, reject the insertion, regardless of whether the existing lock belongs to the same user or a different user.
5. Otherwise, automatically set `start` to the current datetime.
6. Automatically set `expires_at` to ten minutes after `start`.
7. Automatically set `status` to 'ACTIVE'.

Expired and released locks must not prevent the acquisition of a new lock.

Do not delete or replace previous lock records.

### 8.5 Lock Renewal

A user holding an effective lock may renew it for another ten minutes.

Renewal should be performed by updating the existing lock's `start` attribute to the current datetime.

The BEFORE UPDATE trigger should:

- Verify that the current user owns the effective lock.
- Verify that the lock has not expired or been released.
- Set `start` to the current datetime.
- Recalculate `expires_at` as `start + INTERVAL 10 MINUTE`.
- Retain the 'ACTIVE' status.

Do not permit users to arbitrarily extend a lock beyond the prescribed ten-minute duration.

Do not permit direct manipulation of `expires_at` independently of the prescribed renewal mechanism.

### 8.6 Lock Release

A user releases an effective lock by updating its status to 'RELEASED'.

For example:

```sql
UPDATE RecordLock
SET status = 'RELEASED'
WHERE lock_id = 1;
```

Only the user who owns an effective lock may release it.

Once released, the lock must immediately cease to prevent modifications to the patient's associated records.

Do not delete the lock when it is released.

### 8.7 Lock Expiration and Historical Records

All historical RecordLock entries must be retained.

The following rules apply:

- Released locks cannot be reactivated.
- Expired locks cannot be renewed or reactivated.
- A user wishing to reacquire a lock must insert a new RecordLock entry.
- An expired lock may explicitly have its status changed to 'EXPIRED' by a valid user.
- A lock cannot be marked 'EXPIRED' before its expiration timestamp.
- Historical lock records must not otherwise be modified.
- `lock_id`, `patient_id`, and `locking_user_id` must not be modified after insertion.
- Prevent all DELETE operations on RecordLock through a BEFORE DELETE trigger.

Administrators must not be permitted to override another user's effective lock.

### 8.8 Enforcement of Patient Locks

The following nine tables must be protected by the record locking mechanism:

1. Patient
2. Case
3. ClinicalRecord
4. Appointment
5. FinancialTransaction
6. Attachment
7. SpecialistPayment
8. Budget
9. TreatmentPlan

For each table, implement appropriate BEFORE INSERT, BEFORE UPDATE, and BEFORE DELETE trigger logic.

When an operation is performed:

1. Identify the patient associated with the affected record.
2. Verify that the current user is valid.
3. Check whether the patient has an effective lock.
4. If an effective lock exists and belongs to a different user, reject the operation.
5. If no effective lock exists, permit the operation.
6. If the effective lock belongs to the current user, permit the operation.

Users are not required to acquire a lock before modifying a record. Locks are intended to prevent other users from modifying records while a lock is effective.

The Patient table is a special case for INSERT operations: a newly created patient cannot already have a valid associated lock. Therefore, verify the current user but do not attempt to find or lock a nonexistent Patient row.

### 8.9 Identification of Associated Patients

For the following tables, the associated patient can be identified directly through `patient_id`:

- Patient
- Case
- Appointment
- Budget

For the following tables, the associated patient must be identified indirectly through the referenced Case:

- ClinicalRecord
- FinancialTransaction
- Attachment
- SpecialistPayment
- TreatmentPlan

For indirectly associated tables, use `case_id` to retrieve the corresponding Case.patient_id.

For INSERT operations, check the patient associated with the NEW record.

For DELETE operations, check the patient associated with the OLD record.

For UPDATE operations, check both the original and new associated patients if the patient association changes.

This includes updates to `case_id` that may move a record from a case associated with one patient to a case associated with another patient.

Do not allow a user to bypass a patient lock by changing a record's foreign key association.

### 8.10 Concurrent Operations

The record locking mechanism should account for the possibility of multiple MySQL sessions attempting to acquire locks or modify records simultaneously.

A simple existence check alone is insufficient because two concurrent transactions could both determine that no effective lock exists before either transaction inserts its lock.

Use appropriate InnoDB locking reads to serialize operations involving the same patient.

Where permitted by MySQL:

- Acquire an exclusive row lock on the corresponding Patient record before checking for conflicting RecordLock entries.
- Use SELECT ... FOR UPDATE or another appropriate locking read.
- Ensure that the check for effective locks reads current data rather than an outdated transaction snapshot.
- Apply consistent locking logic to lock acquisition, renewal, release, and protected record modifications.
- When an operation involves two patients, acquire locks in a consistent order where possible to reduce the likelihood of deadlocks.

Account for MySQL's restrictions on accessing or locking a table from a trigger invoked by a statement that already modifies that table.

For Patient UPDATE and DELETE operations, consider the row lock already acquired by the modifying statement rather than attempting an invalid additional operation on the Patient table.

Do not introduce stored procedures or functions to implement this functionality.

If complete concurrency protection cannot be implemented reliably for every operation under these restrictions, explain the specific limitation rather than claiming that the implementation is fully concurrency-safe.

### 8.11 Tables Excluded from Patient Locking

Do not apply patient-level locking restrictions to:

- User
- Specialist
- Specialty
- AuditLog

RecordLock itself should be governed by its own acquisition, renewal, release, and historical retention rules.

AuditLog must remain capable of recording permitted database operations.

## 9. Audit Logging Mechanism

### 9.1 Purpose

The database must automatically maintain a record of modifications to important medical, administrative, and financial data.

Audit logging must identify the responsible user, affected entity, affected record, action, and timestamp.

Use `@current_user_id` to identify the responsible user.

If the current user is not specified or does not correspond to an existing User, reject the audited operation.

### 9.2 Audited Tables

Create audit logging triggers for the following eight tables:

1. Patient
2. Case
3. ClinicalRecord
4. Appointment
5. TreatmentPlan
6. Budget
7. FinancialTransaction
8. SpecialistPayment

Each table must support automatic audit logging for:

- INSERT
- UPDATE
- DELETE

Do not introduce audit logging for additional tables beyond those specified.

### 9.3 INSERT Logging

Create an AFTER INSERT trigger for each audited table.

Generate exactly one AuditLog entry per inserted record.

Populate the following attributes:

- `user_id`: @current_user_id
- `entity`: name of the affected table
- `entry_id`: primary key of the inserted record
- `action`: 'INSERT'
- `timestamp`: current datetime
- `attribute_name`: NULL
- `old_value`: NULL
- `new_value`: NULL

It is not necessary to record every attribute of the newly inserted record.

### 9.4 DELETE Logging

Create an AFTER DELETE trigger for each audited table.

Generate exactly one AuditLog entry per deleted record.

Populate the following attributes:

- `user_id`: @current_user_id
- `entity`: name of the affected table
- `entry_id`: primary key of the deleted record
- `action`: 'DELETE'
- `timestamp`: current datetime
- `attribute_name`: NULL
- `old_value`: NULL
- `new_value`: NULL

The AuditLog entry must remain after the affected record has been deleted.

### 9.5 UPDATE Logging

Create an AFTER UPDATE trigger for each audited table.

For each attribute whose value has changed, generate a separate AuditLog entry.

For example, if an UPDATE statement changes both Patient.phone and Patient.email, it should generate two AuditLog entries.

Each entry must contain:

- `user_id`: @current_user_id
- `entity`: name of the affected table
- `entry_id`: primary key of the affected record
- `action`: 'UPDATE'
- `timestamp`: current datetime
- `attribute_name`: exact name of the modified attribute
- `old_value`: previous value of the attribute
- `new_value`: updated value of the attribute

Use straightforward, separate IF statements to compare OLD and NEW values for each attribute.

For example:

```sql
IF NOT (OLD.phone <=> NEW.phone) THEN

    INSERT INTO AuditLog (
        user_id,
        entity,
        entry_id,
        action,
        timestamp,
        attribute_name,
        old_value,
        new_value
    )
    VALUES (
        @current_user_id,
        'Patient',
        NEW.patient_id,
        'UPDATE',
        NOW(),
        'phone',
        OLD.phone,
        NEW.phone
    );

END IF;
```

Use NULL-safe comparisons for all relevant attributes.

Convert values to appropriate string representations when necessary, since `old_value` and `new_value` are VARCHAR attributes.

Preserve SQL NULL values rather than converting them to the literal string 'NULL'.

Include changes to automatically calculated attributes where applicable.

For example, modifying SpecialistPayment.hours may also modify SpecialistPayment.total_amount. Both changes should generate separate AuditLog entries.

Do not generate AuditLog entries for attributes whose values have not changed.

An UPDATE statement that does not change any values should not generate an AuditLog entry.

Although this logging mechanism records medical information for demonstration purposes, do not use real patient information.

### 9.6 AuditLog Protection

Create the following triggers on AuditLog:

- BEFORE UPDATE: reject all attempts to modify existing AuditLog entries.
- BEFORE DELETE: reject all attempts to delete existing AuditLog entries.

Use clear error messages explaining that AuditLog entries cannot be modified or deleted.

Do not create triggers that recursively audit modifications to AuditLog.

Since this project does not implement actual MySQL user permissions, acknowledge that this mechanism is not a fully tamper-proof production audit system. In particular, it does not prevent privileged users from dropping tables or triggers, or necessarily prevent manually fabricated AuditLog insertions.

Do not claim otherwise.

## 10. Sample Data

After creating all tables and triggers, populate the database with realistic, internally consistent sample data.

All data must be fictional.

Use a Spanish medical center as the general setting, including Spanish names, addresses, and valid nine-digit telephone numbers.

Insert approximately the following quantities:

| Table | Target number of records |
|---|---:|
| Patient | 10 |
| User | 10 |
| Specialty | 5 |
| Specialist | 5 |
| RecordLock | 5–8 |
| Case | 15 |
| ClinicalRecord | 20–25 |
| Appointment | 15–20 |
| FinancialTransaction | 15–20 |
| Attachment | 10–15 |
| SpecialistPayment | 10–15 |
| Budget | 8–10 |
| TreatmentPlan | 10–12 |
| AuditLog | Automatically generated |

These quantities are approximate. Prioritize meaningful and internally consistent data over achieving exact counts.

### 10.1 General Sample Data Requirements

- Populate every table.
- Insert records in the correct foreign key dependency order.
- Insert User records before attempting any audited operations.
- Set `@current_user_id` to a valid User before inserting audited or lock-protected records.
- Use different current users where appropriate to demonstrate that different users perform different operations.
- Use explicit column lists in all INSERT statements.
- Use predictable primary key references so that subsequent demonstration queries are easy to understand.
- Ensure that all sample data satisfies the defined constraints.
- Use relative date and time expressions where necessary so that the script remains executable in the future.
- Do not use hardcoded appointment dates that will eventually become invalid.
- Do not insert real passwords or real patient information.

For password hashes and salts, use fictional, distinct demonstration values or clearly labeled sample hashes. Do not claim that these values constitute a production authentication system.

### 10.2 Patients

Include patients with:

- Different ages.
- Different medical histories.
- Different emergency contacts.
- Multiple associated cases where appropriate.
- At least one patient without a Case, for demonstration of deletion and outer joins.

### 10.3 Users and Specialists

Include:

- At least one administrator.
- Five specialists.
- Receptionists.
- Accountants.
- Both active and inactive users.

Associate each Specialist with an existing User whose role is 'SPECIALIST'.

Include five realistic medical specialties, such as:

- Cardiology
- Dermatology
- Neurology
- Orthopedics
- General Medicine

Use meaningful professional details and payment rules.

### 10.4 Cases and Clinical Records

Include:

- Both open and closed cases.
- Cases with different diagnoses.
- Patients with multiple cases.
- Specialists assigned to multiple cases.
- Cases with multiple clinical records.
- Cases with and without treatment plans.

Ensure that closed cases have valid end dates and open cases have NULL end dates.

### 10.5 Appointments

Include:

- Appointments associated with existing cases.
- Appointments without an associated case.
- Different appointment types.
- Both email and phone reminder methods.
- Different positive reminder offsets.
- Different reminder statuses.
- Different rooms.

Use future dates relative to the execution time.

Do not create appointment conflicts for patients or specialists.

Because the schema requires all newly inserted appointment datetimes to be in the future, do not circumvent the appointment validation trigger to insert historical appointments.

### 10.6 Financial Data

Include:

- Financial transactions of different types.
- Positive and negative transaction amounts.
- Paid, pending, and rejected transactions.
- Specialist payments with different hourly rates and numbers of hours.
- Paid, pending, and unpaid specialist payments.
- Multiple budgets for some patients.
- Treatment plans with different estimated costs and approval statuses.

Allow triggers to calculate SpecialistPayment.total_amount automatically.

### 10.7 Attachments

Include representative file paths for:

- Medical reports.
- Laboratory results.
- Diagnostic images.
- Administrative documents.

Use appropriate fictional file locations and file types.

Allow the trigger to populate `upload_time`.

### 10.8 Record Locks

Insert historical lock records by demonstrating valid acquisition and release operations.

Do not fabricate historical expiration timestamps by bypassing the RecordLock triggers.

Include:

- Released locks.
- Multiple historical locks associated with the same patient.
- Multiple locks acquired by the same user over time.
- At least one effective lock.
- Different locking users.

Because locks expire after ten minutes, demonstrating natural expiration requires waiting for the expiration timestamp to pass. Do not delay the execution of the main script by ten minutes merely to create an expired lock.

Instead, include a commented demonstration explaining how to test expiration and subsequent reacquisition manually.

Ensure that effective locks created during sample data insertion do not inadvertently prevent subsequent valid sample data operations.

### 10.9 AuditLog

Do not manually populate AuditLog with fabricated audit entries.

All sample AuditLog entries must be generated automatically through the audit triggers.

Demonstrate INSERT, UPDATE, and DELETE logging.

Include at least one UPDATE operation that changes multiple attributes simultaneously and therefore generates multiple AuditLog entries.

Include at least one UPDATE operation that changes an attribute from NULL to a non-NULL value, or vice versa.

Include at least one valid DELETE operation on an audited record that is not referenced by another record.

## 11. Demonstration of Database Operations

After inserting the sample data, include a clearly commented section demonstrating the functionality of the database.

Demonstrate the following successful operations:

1. Registering a new patient.
2. Creating a case for a patient.
3. Adding a clinical record to a case.
4. Scheduling an appointment.
5. Creating a treatment plan.
6. Creating a financial transaction.
7. Creating a specialist payment and automatically calculating its total amount.
8. Updating the number of hours associated with a specialist payment and automatically recalculating its total amount.
9. Approving a treatment plan.
10. Closing a case with a valid end date.
11. Updating multiple attributes of a patient and generating multiple AuditLog entries.
12. Deleting an unreferenced audited record.
13. Acquiring a patient lock.
14. Modifying a patient-associated record as the user holding the lock.
15. Renewing a patient lock.
16. Releasing a patient lock.
17. Acquiring a new lock on the same patient as a different user.
18. Demonstrating that previous lock records remain in RecordLock.

Use SELECT statements after relevant operations to demonstrate their effects.

Use comments to explain what each operation demonstrates.

Ensure that every uncommented operation executes successfully.

## 12. Demonstration Queries

Include a separate section containing useful SELECT queries that demonstrate the relational structure and capabilities of the database.

Use descriptive aliases and readable JOIN statements.

Include approximately 15–20 queries, covering the following topics:

1. Display all patients.
2. Display all specialists alongside their names and specialties.
3. Display all cases alongside their associated patients and specialists.
4. Display all open cases.
5. Display the clinical records associated with a particular patient.
6. Display upcoming appointments alongside patient names, specialist names, and rooms.
7. Display appointments associated with a particular specialist.
8. Count the number of cases assigned to each specialist.
9. Count the number of patients associated with each specialist, without counting the same patient multiple times.
10. Display patients who do not have any cases.
11. Display cases without treatment plans.
12. Display treatment plans that have not yet been approved.
13. Calculate total paid financial transaction amounts associated with each patient.
14. Calculate total unpaid specialist payments for each specialist.
15. Display the budgets associated with each patient.
16. Display attachments associated with a particular patient's cases.
17. Display currently effective patient locks, including the names of the locking users.
18. Display historical patient locks and their effective statuses.
19. Display the AuditLog history for a particular patient record.
20. Display the number of audited INSERT, UPDATE, and DELETE operations performed by each user.

For the historical lock query, use a CASE expression to display 'EXPIRED' when a lock's stored status is 'ACTIVE' but its expiration timestamp has passed.

Do not modify the stored status merely to display the effective status.

Use appropriate combinations of:

- INNER JOIN
- LEFT JOIN
- WHERE
- ORDER BY
- GROUP BY
- HAVING, where appropriate
- COUNT
- SUM
- DISTINCT
- CASE expressions

Ensure that aggregate queries are compatible with MySQL's ONLY_FULL_GROUP_BY mode.

Avoid incorrect aggregation caused by joining multiple one-to-many relationships in a way that duplicates records.

The queries should demonstrate meaningful database functionality rather than unnecessarily complicated SQL.

## 13. Constraint and Trigger Testing

At the end of the script, include a clearly separated section containing deliberately invalid SQL operations.

All deliberately invalid operations must be commented out so that executing the entire SQL file does not produce errors.

Each test should include:

- A descriptive heading.
- The invalid SQL operation.
- Any required setup.
- An explanation of why the operation should fail.
- The expected constraint or trigger responsible for rejecting it.
- Cleanup instructions where necessary.

Ensure that each test is independently understandable and that it tests the intended restriction rather than failing because of an unrelated constraint.

### 13.1 General Constraint Tests

Include tests demonstrating rejection of:

- A duplicate primary key.
- An invalid foreign key.
- A NULL value in a NOT NULL attribute.
- A duplicate specialty name.
- A duplicate password hash.
- An invalid User role.
- A non-Boolean value in a Boolean attribute.
- An attempt to delete a record referenced by a foreign key.

### 13.2 Patient Tests

Include tests demonstrating rejection of:

- A future date of birth.
- A phone number containing fewer than nine digits.
- A phone number containing more than nine digits.
- An invalid emergency contact phone number.
- An invalid email address.

### 13.3 Specialist Tests

Include tests demonstrating rejection of:

- A Specialist associated with a User whose role is not 'SPECIALIST'.
- An attempt to change the role of an existing Specialist's User to a different role.

### 13.4 Case Tests

Include tests demonstrating rejection of:

- An invalid Case status.
- An end date preceding the start date.
- An open Case with a non-NULL end date.
- A closed Case with a NULL end date.
- An attempt to change an existing Case's patient_id.

### 13.5 Appointment Tests

Include tests demonstrating rejection of:

- An appointment scheduled in the past.
- An update changing an appointment's datetime to a past datetime.
- An appointment whose patient does not match the patient associated with its Case.
- An invalid appointment status.
- An invalid reminder method.
- A negative reminder offset.
- A reminder offset of zero.
- Two appointments for the same specialist at the same datetime.
- Two appointments for the same patient at the same datetime.

### 13.6 Financial and Treatment Tests

Include tests demonstrating rejection of:

- An invalid FinancialTransaction status.
- A negative SpecialistPayment hourly rate.
- Zero SpecialistPayment hours.
- An invalid SpecialistPayment status.
- A nonpositive Budget approved amount.
- A Budget end date preceding its start date.
- A TreatmentPlan with a negative estimated cost.
- A TreatmentPlan with a negative number of sessions.
- A TreatmentPlan with 200 or more sessions.
- A second TreatmentPlan associated with the same Case.

Also demonstrate that a manually supplied incorrect SpecialistPayment.total_amount cannot remain inconsistent with its hourly rate and hours.

This operation may succeed if the trigger automatically corrects the value; it does not necessarily need to be rejected.

### 13.7 RecordLock Tests

Include tests demonstrating rejection of:

- Acquiring a lock without a valid current user.
- Acquiring a lock on behalf of another user.
- Acquiring a second effective lock on the same patient.
- Renewing another user's effective lock.
- Releasing another user's effective lock.
- Reactivating a released lock.
- Renewing an expired lock.
- Changing a lock's patient_id.
- Changing a lock's locking_user_id.
- Arbitrarily changing a lock's expiration timestamp.
- Marking an unexpired lock as 'EXPIRED'.
- Deleting a historical lock record.

Demonstrate that a user cannot INSERT, UPDATE, or DELETE patient-associated records when the patient is effectively locked by another user.

Include representative tests for all nine protected tables, including both direct and indirect patient associations.

Demonstrate that a user cannot bypass the locking mechanism by moving a record between patients or cases.

Demonstrate that an administrator cannot override another user's effective lock.

Include instructions for manually testing expiration:

1. Acquire a lock on a patient.
2. Wait until its expiration timestamp has passed.
3. Attempt to acquire a new lock as another user.
4. Verify that the new acquisition succeeds.
5. Verify that the original lock remains in RecordLock.

Include a commented two-session MySQL Workbench test demonstrating concurrent lock acquisition attempts and the expected serialization behavior.

### 13.8 AuditLog Tests

Include tests demonstrating rejection of:

- An audited operation without a current user.
- An audited operation with a nonexistent current user.
- An attempt to modify an existing AuditLog entry.
- An attempt to delete an existing AuditLog entry.

Include successful tests demonstrating:

- Automatic generation of an INSERT audit entry.
- Automatic generation of a DELETE audit entry.
- Generation of multiple UPDATE audit entries when multiple attributes change.
- Correct logging of changes involving NULL values.
- No audit entries when an UPDATE does not change any attribute values.
- Correct identification of different users through @current_user_id.
- No persistent audit entries for rejected or rolled-back operations.

## 14. Final Verification

Before providing the SQL file, carefully review the entire script.

Verify the following:

- All 14 tables are present.
- All attribute names match the specifications.
- All data types, default values, and nullability restrictions are correct.
- All 18 foreign keys are present and reference the appropriate attributes.
- All tables are created in a valid dependency order.
- All CHECK constraints are compatible with the specified MySQL version.
- All trigger definitions use valid MySQL syntax.
- All required validation and calculation triggers are present.
- All nine patient-associated tables are protected by the record locking mechanism.
- Historical RecordLock entries are retained.
- Expired locks do not prevent new lock acquisition.
- Lock ownership restrictions are enforced.
- The eight specified audited tables generate the required AuditLog entries.
- Changes involving NULL values are handled correctly.
- Sample data satisfies all constraints.
- All uncommented demonstration operations are valid.
- All deliberately invalid operations are commented out.
- The script does not rely on external files, applications, or libraries.
- The script does not use stored procedures, stored functions, views, or scheduled events.
- The script is compatible with strict SQL mode and ONLY_FULL_GROUP_BY.
- The script can be executed repeatedly from a clean database state.

If a MySQL execution environment is available, execute and test the script. Otherwise, perform a thorough static review and explicitly state that the script has not been executed.

Do not claim that the script has been successfully tested unless it has actually been executed.

## 15. Final Deliverables

Provide:

1. A complete, downloadable SQL file named `MedicalCenter.sql`.
2. A concise explanation of the organization of the script.
3. A summary of the number of tables, foreign keys, CHECK constraints, triggers, sample records, demonstration queries, and tests implemented.
4. A brief explanation of how the RecordLock mechanism works.
5. A brief explanation of how the AuditLog mechanism works.
6. Any known limitations, implementation assumptions, or deviations from this specification.

Deliverables 2-6 should be together in one, complete, downloadable markdown file name `medical-center-overview.md`.

The SQL file must contain the complete implementation. Do not use placeholders, omit repetitive trigger definitions, or instruct me to complete portions of the script myself.

The most important priorities are correctness, completeness, readability, adherence to the relational schema, and compatibility with MySQL Workbench.