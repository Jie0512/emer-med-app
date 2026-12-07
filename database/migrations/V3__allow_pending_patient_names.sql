-- Back up emergency_db before running this migration.
-- A scanned patient may be registered before their name is known.
ALTER TABLE `patient`
  MODIFY `name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  ADD UNIQUE KEY `uk_patient_barcode` (`barcode`);
