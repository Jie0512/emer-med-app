# 系統架構

## 元件與責任

- **Flutter / Dart（專案根目錄及 `lib/`）**：前端應用程式，未來提供醫療人員使用的介面，透過 HTTP 呼叫後端。
- **Spring Boot / Java（`backend/`）**：獨立 Maven 專案，未來承接 API、業務服務與資料存取。目前只有應用程式啟動類別及分層目錄，尚無 API 或業務邏輯。
- **MySQL（`emergency_db`）**：預定的持久化資料庫。連線位置與憑證由環境變數提供；資料表由專案維護者自行管理。

## 通訊與資料流

預定流程為 Flutter 用戶端 → Spring Boot HTTP API → MySQL。後端負責資料庫存取，前端不直接連線資料庫。本專案目前僅保留各元件骨架，尚未定義 API 合約或資料模型。

## 資料庫安全設定

後端的 `spring.jpa.hibernate.ddl-auto` 設為 `none`，SQL 初始化設為 `never`。應用程式不會自動建立或修改資料表。請勿將資料庫密碼提交至版本控制。
