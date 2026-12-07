-- Back up emergency_db before running this migration.
-- Keep patient emergency records when a patient is deleted through the API.
ALTER TABLE `emergency_logs`
  DROP FOREIGN KEY `emergency_logs_ibfk_1`;

ALTER TABLE `emergency_logs`
  ADD CONSTRAINT `emergency_logs_ibfk_1`
  FOREIGN KEY (`patient_id`) REFERENCES `patient` (`id`) ON DELETE RESTRICT;
