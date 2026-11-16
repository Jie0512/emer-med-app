# 資料庫設計文件

資料庫名稱：`emergency_db`。目前採用 7 張核心資料表：

| 資料表 | 用途 |
| --- | --- |
| `patient` | 病人基本資料 |
| `nurse` | 護理人員資料 |
| `emergency_logs` | 病人的急救事件、醫護呼叫與到場資訊 |
| `button_style` | 急救處置及藥物按鈕設定 |
| `log_i` | 急救事件中的處置、藥物、劑量及持續性給藥速率紀錄 |
| `log_e` | 急救事件初始評估 |
| `log_o` | 急救事件結束評估 |

持續性給藥速率欄位 `levophed`、`dopamin`、`fentanyl`、`dormicum` 已合併至 `log_i`。舊版的 `log_drug_rate` 與 `log_process` 不再建立；`log_process` 的即時血壓與心跳資料不在新架構中保存。

Entity 關聯以 `EmergencyLog` 為主檔：一筆急救事件可有多筆 `LogI` 紀錄，並各自對應一筆 `LogE` 初始評估與 `LogO` 結束評估。外鍵由 `LogI`、`LogE`、`LogO` 維護，主檔端使用 `mappedBy`。

完整建表 SQL 位於 [`backend/sql/schema.sql`](../backend/sql/schema.sql)。既有資料庫可使用 [`database/migrations/V1__consolidate_emergency_logs.sql`](../database/migrations/V1__consolidate_emergency_logs.sql) 遷移。遷移會將每筆舊給藥速率保留為一筆 `log_i` 紀錄，並刪除舊的兩張資料表；請先備份資料庫再執行。

Spring Data JPA Entity 位於 `backend/src/main/java/com/emermed/app/entity/`。Spring Boot 的 `ddl-auto` 維持 `none`，不會在啟動時自動修改資料表。
