# 第四章 系統實作

## 4.1 目的說明

本章說明急救紀錄系統的實作範圍、前後端架構、資料庫設計及目前可執行的功能。系統以 Flutter 為前端、Spring Boot 為後端、MySQL 為資料庫，預期用於急救醫療人員進行病人選取、急救處置、藥物紀錄、生命徵象記錄及急救結果整理。

目前專案已完成應用程式骨架、主要急救介面、設定介面、資料模型及資料表定義；後端尚未提供 HTTP Controller 或 Repository，因此前端目前使用記憶體中的測試資料，不會直接寫入資料庫。

## 4.2 系統實作說明

### 4.2.1 技術架構

前端採用 Flutter 與 Dart，主要入口為 `lib/main.dart`。應用程式啟動後載入急救儀表板，版面依螢幕寬度切換為大型、中型與窄螢幕排列。

後端採用 Java 17、Spring Boot 3.5.7 與 Maven，啟動類別為 `EmergencyApplication`。後端使用 Spring Data JPA 定義急救相關實體；資料庫連線由環境變數 `DB_URL`、`DB_USERNAME` 與 `DB_PASSWORD` 提供，預設連線埠為 `8080`。

資料庫採用 MySQL，資料庫名稱為 `emergency_db`。Hibernate 的 `ddl-auto` 設為 `none`，SQL 初始化設為 `never`，因此應用程式啟動時不會建立或修改資料表。

### 4.2.2 前端功能

- 病人選取：支援切換既有病人、搜尋介面及新增病人。
- 急救計時：每位病人保留獨立的急救計時狀態。
- 急救處置：提供心外按壓、同步電擊、去顫電擊、Endo、IV Fluid 等預設項目。
- 藥物紀錄：提供 Epinephrine、Atropine、Amiodarone 等預設藥物項目。
- 急救結果：提供「恢復循環」及「死亡」等結果項目。
- 急救歷史：依病人顯示時間、類別及紀錄內容。
- 設定功能：可新增、刪除及排序處置、藥物與急救結果項目。
- 響應式介面：支援大型螢幕、平板及窄螢幕版面。
- 資料匯出介面：介面已保留「匯出 Excel」按鈕；實際匯出流程尚未實作。

主要實作位於：

- `lib/main.dart`
- `lib/app.dart`
- `lib/screens/emergency_dashboard/emergency_dashboard_screen.dart`
- `lib/screens/settings/settings_screen.dart`
- `lib/widgets/emergency/`
- `lib/models/emergency_action_config.dart`
- `lib/models/emergency_patient.dart`

### 4.2.3 後端與資料模型

後端實體對應急救紀錄、病人、護理師、處置按鈕設定、初始評估、處置紀錄及結案評估：

| 實體 | 資料表 | 主要用途 |
|---|---|---|
| `Patient` | `patient` | 病人基本資料 |
| `Nurse` | `nurse` | 護理師基本資料與條碼 |
| `EmergencyLog` | `emergency_logs` | 急救事件、開始與結束時間、醫師呼叫及到達紀錄 |
| `LogI` | `log_i` | 每筆處置、藥物及時間紀錄 |
| `ButtonStyle` | `button_style` | 急救按鈕標籤、顏色、計時及藥物設定 |
| `LogE` | `log_e` | 急救開始前或初始評估 |
| `LogO` | `log_o` | 急救結束或結案評估 |

核心關聯如下：

- 一位病人可對應多筆急救紀錄。
- 一筆急救紀錄可包含多筆處置或藥物紀錄。
- 一筆急救紀錄可對應一筆初始評估及一筆結案評估。
- 急救紀錄可選擇記錄負責護理師。
- `log_i` 可參照處置按鈕設定。

資料表定義位於 `backend/sql/schema.sql`，資料庫遷移腳本位於 `database/migrations/V1__consolidate_emergency_logs.sql`。

### 4.2.4 測試

Flutter Widget Test 已涵蓋病人面板計時、每位病人的計時隔離、儀表板區塊、病人紀錄切換、新增病人、窄螢幕版面、設定頁及項目排序等功能。測試檔案位於 `test/widget_test.dart`。

目前後端尚未加入 Spring Boot 服務層、控制器層、Repository 測試或端對端整合測試，因此不應將現有骨架描述為已完成完整前後端資料流程。

## 4.3 應用程式介面 API

目前系統尚未實作任何後端 REST API。專案未包含 `@RestController`、`@Controller`、`@RequestMapping` 或具體的 Repository，因此下列業務介面僅為規劃方向，不代表已可呼叫：

- 病人資料的新增、查詢、修改與刪除。
- 急救紀錄的建立、查詢及結案。
- 急救處置與藥物紀錄的新增及查詢。
- 初始評估與結案評估資料的新增及更新。
- 護理師、處置按鈕設定及呼叫／到達時間資料的維護。
- 急救紀錄匯出 Excel 或 PDF。

後端設定檔 `backend/src/main/resources/application.yml` 已預留伺服器及資料庫設定：

```yaml
server:
  port: 8080

spring:
  datasource:
    url: ${DB_URL:jdbc:mysql://127.0.0.1:3306/emergency_db?...}
    username: ${DB_USERNAME:root}
    password: ${DB_PASSWORD:}
```

正式 API 實作完成後，應補充 HTTP 方法、路徑、請求參數、回傳格式及錯誤碼。

## 4.4 程式原始碼

主要原始碼分為前端、後端及資料庫三個部分。

### 4.4.1 Flutter 前端

- `lib/main.dart`：應用程式入口，設定主題、名稱與啟動頁面。
- `lib/screens/emergency_dashboard/emergency_dashboard_screen.dart`：急救儀表板、病人選取、紀錄新增及響應式版面。
- `lib/screens/settings/settings_screen.dart`：處置、藥物及急救結果設定介面。
- `lib/widgets/emergency/`：病人／時間面板、急救操作面板及歷史紀錄面板元件。
- `lib/models/`：病人、急救紀錄及按鈕設定資料結構。
- `test/widget_test.dart`：Flutter Widget Test。

### 4.4.2 Spring Boot 後端

- `backend/pom.xml`：Maven 專案及 Java、Spring Boot、JPA、MySQL 相依套件設定。
- `backend/src/main/java/com/emermed/app/EmergencyApplication.java`：Spring Boot 啟動類別。
- `backend/src/main/java/com/emermed/app/entity/`：急救資料實體與 JPA 關聯。
- `backend/src/main/resources/application.yml`：應用程式、資料庫及伺服器設定。

### 4.4.3 資料庫原始碼

- `backend/sql/schema.sql`：MySQL 完整資料表結構及外來鍵設定。
- `database/migrations/V1__consolidate_emergency_logs.sql`：藥物速率資料合併及舊資料表移除。
- `database/README.md`：資料庫執行與備份注意事項。
