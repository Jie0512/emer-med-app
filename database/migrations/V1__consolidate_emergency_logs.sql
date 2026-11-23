-- Back up emergency_db before running this migration.
-- Preserve each legacy rate row as its own log_i row; the old rate table
-- has no timestamp, so the migrated log_i timestamp remains NULL.
ALTER TABLE `log_i`
  ADD COLUMN `levophed` double DEFAULT NULL,
  ADD COLUMN `dopamin` double DEFAULT NULL,
  ADD COLUMN `fentanyl` double DEFAULT NULL,
  ADD COLUMN `dormicum` double DEFAULT NULL;

INSERT INTO `log_i` (
  `emergency_log_id`,
  `levophed`,
  `dopamin`,
  `fentanyl`,
  `dormicum`
)
SELECT
  `emergency_log_id`,
  `levophed`,
  `dopamin`,
  `fentanyl`,
  `dormicum`
FROM `log_drug_rate`;

DROP TABLE `log_process`;
DROP TABLE `log_drug_rate`;
