# 第四章 系統實作

## 4.1 目的說明

本章說明急救紀錄系統的實作範圍、前後端架構、資料庫設計及目前可執行的功能。系統以 Flutter 為前端、Spring Boot 為後端、MySQL 為資料庫，預期用於急救醫療人員進行病人選取、急救處置、藥物紀錄、生命徵象記錄及急救結果整理。

目前專案已完成主要前端介面、REST API、JPA Entity、Repository 與核心 Service。Flutter 可透過 HTTP 呼叫 Spring Boot，後端再透過 JPA 存取 MySQL。若後端不可用，前端會保留本機顯示資料並提示請求錯誤；目前本機資料不會在連線恢復後自動補送。

## 4.2 系統實作說明

### 4.2.1 技術架構

前端採用 Flutter 與 Dart，主要入口為 `lib/main.dart`。應用程式啟動後載入急救儀表板，版面依螢幕寬度切換為大型、中型與窄螢幕排列；急救紀錄面板改以右側箭頭把手側拉顯示，並可在不同螢幕尺寸下開啟或收合。

後端採用 Java 17、Spring Boot 3.5.7 與 Maven，啟動類別為 `EmergencyApplication`。後端使用 Spring Data JPA 定義急救相關實體；資料庫連線由環境變數 `DB_URL`、`DB_USERNAME` 與 `DB_PASSWORD` 提供，預設連線埠為 `8080`。

資料庫採用 MySQL，資料庫名稱為 `emergency_db`。Hibernate 的 `ddl-auto` 設為 `none`，SQL 初始化設為 `never`，因此應用程式啟動時不會建立或修改資料表。

### 4.2.2 前端功能

- 病人選取：支援切換已載入的病人及新增病人；後端查詢 API 可依姓名或條碼篩選，目前前端尚未提供搜尋欄位。
- 病人資料：啟動時向後端載入病人清單；新增病人時送出姓名及自動產生的識別條碼。
- 急救計時：每位病人保留獨立的急救計時狀態。
- 急救事件：開始急救時建立後端急救主檔；目前需選取具有後端整數 ID 的病人才能建立伺服器端事件。
- 急救處置：提供心外按壓、同步電擊、去顫電擊、Endo、IV Fluid 等預設項目；一般版面每排顯示四個按鈕，窄螢幕縮為每排兩個。
- 藥物紀錄：提供 Epinephrine、Atropine、Amiodarone 等預設藥物項目；一般版面每排顯示四個按鈕，窄螢幕縮為每排兩個。記錄時可輸入劑量及 Levophed、Dopamin、Fentanyl、Dormicum 速率。
- 生命徵象與評估：可輸入初始評估、結案評估與血壓／心跳相關資料。
- 急救結果：提供「恢復循環」及「死亡」等結果項目，並更新後端事件的結束時間、結果與停止狀態。
- 急救歷史：依病人顯示時間、類別及紀錄內容；首頁右側提供箭頭把手，點擊後側拉顯示歷史面板，再次點擊可收合。
- 完整紀錄：急救事件建立後可讀取主檔、初始評估、處置明細及結案評估，並更新畫面歷史清單。
- 設定功能：可新增處置、藥物與急救結果項目，並以拖曳調整各類按鈕順序。設定頁沿用首頁的青綠色與白色卡片視覺；按「確定更新」後套用至首頁。若有未確認變更而選擇「返回首頁」，系統會詢問是否放棄；選「是」則不套用變更，選「否」則留在設定頁繼續確認更新。
- 響應式介面：支援大型螢幕、平板及窄螢幕版面。
- 離線降級：API 呼叫失敗時顯示錯誤提示並保留目前畫面的本機／測試資料；資料尚未建立離線同步佇列。
- 資料匯出：急救歷史可依 OIE 格式產生文字並複製到剪貼簿，也可匯出包含急救摘要及逐筆紀錄的 `.xlsx` 活頁簿。

主要實作位於：

- `lib/main.dart`
- `lib/app.dart`
- `lib/screens/emergency_dashboard/emergency_dashboard_screen.dart`
- `lib/screens/settings/settings_screen.dart`
- `lib/widgets/emergency/`
- `lib/models/emergency_action_config.dart`
- `lib/models/emergency_patient.dart`
- `lib/services/api_service.dart`
- `test/api_service_test.dart`

### 4.2.3 後端與資料模型

後端實體對應急救紀錄、病人、護理師、處置按鈕設定、初始評估、處置紀錄及結案評估：

| 實體 | 資料表 | 主要用途 |
|---|---|---|
| `Patient` | `patient` | 病人基本資料 |
| `Nurse` | `nurse` | 護理師基本資料與條碼 |
| `EmergencyLog` | `emergency_logs` | 急救事件、開始與結束時間、醫師呼叫及到達紀錄 |
| `LogI` | `log_i` | 每筆處置、藥物及時間紀錄 |
| `ButtonStyle` | `button_style` | 急救按鈕標籤、顏色、計時及藥物設定 |
| `LogO` | `log_o` | 初始評估 |
| `LogE` | `log_e` | 急救結束或結案評估 |

核心關聯如下：

- 一位病人可對應多筆急救紀錄。
- 一筆急救紀錄可包含多筆處置或藥物紀錄。
- 一筆急救紀錄可對應一筆初始評估（`LogO`）及一筆結案評估（`LogE`）。
- 急救紀錄可選擇記錄負責護理師。
- `log_i` 可參照處置按鈕設定。

資料表定義位於 `backend/sql/schema.sql`，資料庫遷移腳本位於 `database/migrations/V1__consolidate_emergency_logs.sql`。

### 4.2.4 測試

Flutter Widget Test 涵蓋病人面板計時、每位病人的計時隔離、儀表板區塊、病人紀錄切換、新增病人、窄螢幕版面、處置與藥物按鈕每排四個的配置、急救歷史側拉面板、設定頁拖曳排序及未儲存變更的確認流程。`ApiService` 測試使用 Mock HTTP Client 驗證 MVP 請求路徑、JSON 欄位及錯誤回報。測試檔案位於 `test/widget_test.dart` 與 `test/api_service_test.dart`。

目前前端 API 單元測試不等同於連接實際 MySQL 的端對端測試；仍需在後端與資料庫啟動的環境驗證完整流程。

## 4.3 應用程式介面 API

後端 REST API 以 `/api` 為路徑前綴，Flutter 的 `ApiService` 預設基底網址為 `http://localhost:8080/api`。全域 CORS 設定允許 `/api/**` 的跨來源請求。已實作的 MVP 端點如下：

| 方法 | 路徑 | 用途 |
|---|---|---|
| `GET` | `/api/patients` | 查詢病人；可用 `name`、`barcode` 查詢條件 |
| `POST` | `/api/patients` | 新增病人 |
| `POST` | `/api/emergency-logs` | 建立急救事件 |
| `PUT` | `/api/emergency-logs/{id}/initial-assessment` | 新增或更新初始評估（`LogO`） |
| `POST` | `/api/emergency-logs/{id}/log-i` | 新增處置／給藥明細 |
| `GET` | `/api/emergency-logs/{id}/log-i` | 查詢處置／給藥明細 |
| `PUT` | `/api/emergency-logs/{id}/end` | 更新事件結束時間、結果及停止狀態 |
| `PUT` | `/api/emergency-logs/{id}/outcome-assessment` | 新增或更新結案評估（`LogE`） |
| `GET` | `/api/emergency-logs/{id}/complete` | 查詢完整急救紀錄 |

`LogI` 請求包含 `timestamp`、`dosage`、`levophed`、`dopamin`、`fentanyl`、`dormicum` 及 `logTemplate`；建立事件需提供病人 ID，可選擇提供護理師 ID。

前端目前以記憶體保存本次執行期間的急救事件 ID 對應，啟動時載入病人清單，但尚未從後端載入既有急救事件清單，因此無法在重新啟動 App 後自動續接舊事件。基底網址可透過建立 `ApiService` 時傳入 `baseUrl` 覆寫；實際使用時需確認該網址可由執行中的裝置或模擬器連線。

後端設定檔 `backend/src/main/resources/application.yml` 設定伺服器及資料庫連線：

```yaml
server:
  port: 8080

spring:
  datasource:
    url: ${DB_URL:jdbc:mysql://127.0.0.1:3306/emergency_db?...}
    username: ${DB_USERNAME:root}
    password: ${DB_PASSWORD:}
```

Spring Boot 的 `ddl-auto` 維持 `none`，資料表需依既有 schema 管理。尚未實作的功能包含登入驗證、匯出 Excel／PDF、護理師與按鈕設定管理 API，以及實際資料庫端對端測試。

## 4.4 程式原始碼

主要原始碼分為前端、後端及資料庫三個部分。

### 4.4.1 Flutter 前端

- `lib/main.dart`：應用程式入口，設定主題、名稱與啟動頁面。
- `lib/screens/emergency_dashboard/emergency_dashboard_screen.dart`：急救儀表板、病人選取、紀錄新增、響應式版面及急救歷史側拉面板。
- `lib/screens/settings/settings_screen.dart`：處置、藥物及急救結果設定、拖曳排序與變更確認介面。
- `lib/widgets/emergency/`：病人／時間面板、急救操作面板及歷史紀錄面板元件。
- `lib/models/`：病人、急救紀錄及按鈕設定資料結構。
- `lib/services/api_service.dart`：封裝病人、急救事件、評估、處置明細及完整紀錄的 HTTP 請求。
- `test/widget_test.dart`：Flutter Widget Test。
- `test/api_service_test.dart`：使用 Mock HTTP Client 的 API 服務測試。

### 4.4.2 Spring Boot 後端

- `backend/pom.xml`：Maven 專案及 Java、Spring Boot、JPA、MySQL 相依套件設定。
- `backend/src/main/java/com/emermed/app/EmergencyApplication.java`：Spring Boot 啟動類別。
- `backend/src/main/java/com/emermed/app/entity/`：急救資料實體與 JPA 關聯。
- `backend/src/main/java/com/emermed/app/repository/`：Spring Data JPA Repository。
- `backend/src/main/java/com/emermed/app/service/`：病人及急救業務服務。
- `backend/src/main/java/com/emermed/app/controller/`：病人與急救 REST Controller。
- `backend/src/main/java/com/emermed/app/config/CorsConfig.java`：全域 CORS 設定。
- `backend/src/main/resources/application.yml`：應用程式、資料庫及伺服器設定。

### 4.4.3 資料庫原始碼

- `backend/sql/schema.sql`：MySQL 完整資料表結構及外來鍵設定。
- `database/migrations/V1__consolidate_emergency_logs.sql`：藥物速率資料合併及舊資料表移除。
- `database/README.md`：資料庫執行與備份注意事項。
