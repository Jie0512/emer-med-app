# emer_med_app

## 專案目的

Flutter 急救紀錄系統前端，搭配獨立的 Spring Boot 後端與 MySQL 資料庫。此專案目前僅建立可擴充的前後端骨架，尚未實作急救業務功能。

## 使用技術

- 前端：Flutter、Dart
- 後端：Java 17+、Spring Boot 3.5.7、Maven
- 資料庫：MySQL（資料庫名稱：`emergency_db`）

## 架構與資料夾

- `lib/`：Flutter 前端程式碼；`core/` 放共用基礎設施，`models/`、`services/`、`providers/`、`routes/` 分別預留資料模型、服務、狀態管理與路由，`screens/` 和 `widgets/` 預留頁面與元件。
- `assets/`：圖片、圖示與字型資源。
- `test/`：Flutter 測試。
- `backend/`：獨立 Maven/Spring Boot 專案；Java 程式位於 `src/main/java/com/emermed/app/`，設定檔位於 `src/main/resources/`。
- `database/migrations/`：預留資料庫遷移或 SQL 檔案位置；目前沒有建立資料表或 SQL。
- `docs/`：系統架構、資料庫設計與 API 文件。

Flutter App 透過 HTTP 與 Spring Boot 溝通；後端未來負責服務邏輯及資料存取，MySQL 保存資料。前後端可各自建置與執行。

## 啟動方式

### Flutter 前端

在專案根目錄執行：

```shell
flutter pub get
flutter run
```

### Spring Boot 後端

需要 Java 17 以上及 Maven。在 `backend/` 目錄設定 `DB_URL`、`DB_USERNAME`、`DB_PASSWORD` 環境變數後執行：

```shell
mvn spring-boot:run
```

預設連線 URL 指向 `jdbc:mysql://localhost:3306/emergency_db`。帳號密碼應由本機環境提供，不要提交機密資訊。後端目前不會自動建立或修改資料表，且尚未實作 API。

## 目前範圍

已建立專案分層、啟動類別、基本建置設定與文件位置。病患選擇、急救紀錄、評估、處置、藥物、生命徵象、醫師通知、結案、PDF 匯出、登入驗證及 CRUD/API 均尚未實作。
