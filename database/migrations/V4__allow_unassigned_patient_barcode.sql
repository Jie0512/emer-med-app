-- Back up emergency_db before running this migration.
-- Patients can be registered before scanning their barcode.
ALTER TABLE `patient`
  MODIFY `barcode` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL;
