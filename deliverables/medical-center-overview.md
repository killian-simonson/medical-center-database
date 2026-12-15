# MedicalCenter — Implementation overview

## 1. Organization

`MedicalCenter.sql` is a standalone MySQL 8.0.16+ script for MySQL Workbench. It drops and recreates the database, creates the tables and constraints, defines triggers, inserts fictional sample data, demonstrates successful operations, runs 20 SELECT queries, and provides commented tests. **Running the full script destroys any existing MedicalCenter database.**

The explicit prompt takes precedence over the relational schema and ER diagram. In particular, RecordLock has a separate lock_id primary key and preserves history.

## 2. Implementation inventory

| Item | Count |
|---|---:|
| Tables | 14 |
| Foreign keys | 18 |
| CHECK constraints | 24 |
| Triggers | 59 |
| Sample records before demonstrations (excluding AuditLog) | 154 |
| Expected automatically generated initial audit entries | 116 |
| Demonstration SELECT queries (section 6) | 20 |
| Individually labeled transaction tests | 77 |
| Additional manual scenarios | 3 |

Sample records by table: Patient 10; User 10; Specialty 5; Specialist 5; RecordLock 6; Case 15; ClinicalRecord 22; Appointment 18; FinancialTransaction 18; Attachment 12; SpecialistPayment 12; Budget 10; TreatmentPlan 11. The demonstration section adds further records and deletes one clinical record. Audit totals are expected counts, not measured execution results.

## 3. RecordLock

Set `@current_user_id` to an existing User before protected operations. Inserting a RecordLock acquires a ten-minute lock, provided no effective lock already exists. The owner can renew it by updating start or release it by setting status to RELEASED. Expired locks cease to be effective even if their stored status remains ACTIVE. Historical entries cannot be deleted or reactivated.

BEFORE triggers protect Patient, Case, ClinicalRecord, Appointment, FinancialTransaction, Attachment, SpecialistPayment, Budget and TreatmentPlan. Updates check both original and destination patients where applicable. Reads remain unrestricted. A patient row serves as the serialization point for lock acquisition and protected writes; locking reads are used to inspect current data. Competing transactions may deadlock and must be retried.

## 4. AuditLog

AFTER triggers audit inserts, updates and deletes on the eight specified tables. Inserts and deletes produce one entry per row. Updates produce one entry per changed attribute, including calculated values and NULL transitions. Binary NULL-safe comparisons also detect case-only text changes. No-op updates generate no audit rows. Audit rows participate in the originating transaction and roll back with it. Existing audit rows cannot be updated or deleted through ordinary DML.

## 5. Assumptions and limitations

- **Not executed:** no MySQL server or client executable was available in the working environment. The script was generated and statically reviewed, but MySQL Workbench execution and two-session concurrency tests remain necessary. In particular, the shared locking read of RecordLock inside its own INSERT trigger needs verification on the target MySQL version; complete concurrency safety is not certified. Statements that modify and read overlapping tables can also encounter MySQL trigger restrictions. Deadlocks are possible because target rows may already be locked before a BEFORE trigger runs.
- The script assumes InnoDB is the default storage engine, as requested, and sets strict transactional SQL mode and ONLY_FULL_GROUP_BY for its session.
- Trigger-populated NOT NULL fields have implementation defaults so they may be omitted from INSERT statements. The triggers replace those values. An ACTIVE lock update by its owner renews it, including a same-second renewal where start has not visibly changed.
- The session variable is a demonstration identity, not authentication. Privileged users can fabricate audit inserts or drop triggers/tables. Audit data contains fictional medical information only.
- No scheduled events, procedures, functions, views, actual reminder delivery or external file storage are implemented.
- The audit activity query counts UPDATE attribute entries, not distinct UPDATE statements, because the schema has no statement identifier.
- Tests are commented and should be run independently against fresh sample data; expiration requires a real ten-minute wait. The locking tests cover all nine tables with representative operations, not every possible combination of operation and table.
- The script uses short aliases in several demonstration queries and compact sample INSERT statements; this is a minor formatting departure from the preference for descriptive aliases and expanded formatting.
