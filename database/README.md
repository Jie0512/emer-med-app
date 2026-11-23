# 資料庫檔案

資料庫名稱為 `emergency_db`。目前的 7 張核心資料表定義於 [`backend/sql/schema.sql`](../backend/sql/schema.sql)，既有資料庫的遷移腳本位於 `migrations/`。

執行 `V1__consolidate_emergency_logs.sql` 前請先備份資料庫。該腳本會將 `log_drug_rate` 的給藥速率轉入 `log_i`，並移除 `log_drug_rate` 與 `log_process`。

Spring Boot 的 `ddl-auto` 設為 `none`，應用程式啟動時不會自動建立或修改資料表。
