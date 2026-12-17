# 急救紀錄系統（emer_med_app）

本專案包含 Flutter 前端、Spring Boot 後端及 MySQL 資料庫。以下步驟以 Windows、PowerShell 和本機 MySQL 為例，帶你從安裝必要工具到開啟應用程式。

> 目前系統適合開發與功能測試。尚未完成登入權限、正式環境安全防護與所有匯出功能，請勿直接用於正式醫療作業或存放真實病患資料。

## 目前功能

- 病人清單、病人新增、急救計時與急救紀錄。
- 急救處置及藥物按鈕：一般版面每排四個，窄螢幕每排兩個。
- 急救紀錄可由首頁右側箭頭把手側拉開或收合。
- 設定頁可新增處置、藥物與急救結果項目，並拖曳排序；按「確定更新」後套用到首頁。
- REST API 可連接 Spring Boot 與 MySQL。
- 設定的自訂項目與順序目前只保存在 App 執行期間，重新啟動後會還原預設值。
- 後端已實作急救紀錄匯出功能（`feat/oie-excel-export` 分支），支援匯出標準 OIE 文字檔（`.txt`）、處置與給藥時間歷程 CSV（`.csv`），以及完整急救紀錄 CSV（`.csv`），待前後端畫面串接與完整聯測。

## 1. 安裝必要工具

請先安裝下列工具：

| 工具 | 需求 |
|---|---|
| Flutter SDK | Dart SDK 需符合 `pubspec.yaml` 中的 `^3.13.5` |
| Visual Studio | 若要建置 Windows 桌面版，安裝「Desktop development with C++」工作負載 |
| JDK | Java 17 |
| Apache Maven | 用於啟動及測試 Spring Boot 後端；專案未附 Maven Wrapper |
| MySQL Server | MySQL 8.x |
| Git | 下載專案原始碼 |

開啟 PowerShell，確認安裝：

```powershell
flutter --version
flutter doctor
java -version
mvn -version
mysql --version
```

若 `flutter doctor` 顯示 Windows、Android 或其他目標裝置缺少建置工具，請依照該指令的提示安裝；只需安裝你打算使用的平台工具。

## 2. 取得專案

若尚未下載專案：

```powershell
git clone https://github.com/Jie0512/emer-med-app.git
Set-Location .\emer-med-app
```

若已經有專案資料夾，直接在 PowerShell 切換到該資料夾，例如：

```powershell
Set-Location "C:\Users\你的帳號\emer_med_app"
```

後續指令除非特別註明，請在專案根目錄執行。

## 3. 建立 MySQL 資料庫

### 3.1 啟動 MySQL 並建立資料庫

先從 Windows「服務」確認 MySQL Server 已啟動，接著在 PowerShell 執行：

```powershell
mysql -u root -p
```

輸入 MySQL 密碼後，在 MySQL 提示字元執行：

```sql
CREATE DATABASE emergency_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
EXIT;
```

若資料庫已存在，略過 `CREATE DATABASE`。

### 3.2 建立資料表

在專案根目錄執行以下命令，並在提示時輸入 MySQL 密碼：

```powershell
cmd /c "mysql -u root -p emergency_db < backend\sql\schema.sql"
```

也可以使用 MySQL Workbench 開啟 `backend\sql\schema.sql`，選取 `emergency_db` 後執行。

> **重要：** `schema.sql` 會先刪除同名資料表再重建，只能用於新的測試資料庫。不要直接對含有重要資料的資料庫執行。此 schema 已包含既有資料庫升級 V1 至 V4 的最終結構，因此新資料庫不需要另執行升級腳本。若要升級既有資料庫，請先備份，不要執行此 schema，並依序檢查及手動執行 `database\migrations\V1__consolidate_emergency_logs.sql`、`database\migrations\V2__restrict_patient_deletion.sql`、`database\migrations\V3__allow_pending_patient_names.sql`、`database\migrations\V4__allow_unassigned_patient_barcode.sql`；執行 V3 前，先處理 `patient` 中重複的條碼。Spring Boot 不會自動建立或修改資料表。

若舊資料庫已完成 V1 至 V3，請先備份，再執行 V4：

```powershell
cmd /c "mysql -u root -p emergency_db < database\migrations\V4__allow_unassigned_patient_barcode.sql"
```

完成後重新啟動 Spring Boot 後端，再新增病人。

## 4. 啟動 Spring Boot 後端

請使用一個 PowerShell 視窗啟動後端，並讓這個視窗保持開啟。從專案根目錄執行：

```powershell
$env:DB_URL = "jdbc:mysql://127.0.0.1:3306/emergency_db?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Taipei&characterEncoding=utf8"
$env:DB_USERNAME = "root"
$env:DB_PASSWORD = "你的MySQL密碼"
Set-Location .\backend
mvn spring-boot:run
```

若 MySQL 使用預設主機、連接埠及資料庫名稱，`DB_URL` 可省略；`DB_USERNAME` 與 `DB_PASSWORD` 請依本機設定修改。PowerShell 環境變數只對目前視窗有效。

後端預設監聽 `http://localhost:8080`。啟動後，可在另一個 PowerShell 視窗測試病人 API：

```powershell
Invoke-RestMethod -Uri "http://localhost:8080/api/patients"
```

若資料表是空的，API 會回傳空清單；若連線失敗，請確認後端視窗沒有錯誤、MySQL 正在執行、資料庫帳密正確，且 `emergency_db` 已建立資料表。

## 5. 安裝 Flutter 套件並啟動前端

開啟**另一個** PowerShell 視窗，切回專案根目錄：

```powershell
Set-Location "C:\Users\你的帳號\emer_med_app"
flutter pub get
flutter devices
```

若使用 Windows 桌面版：

```powershell
flutter run -d windows
```

也可以將 `windows` 換成 `flutter devices` 列出的裝置 ID，例如 `chrome` 或 Android 模擬器的 ID：

```powershell
flutter run -d chrome
```

首次建置可能需要較久時間。若 Flutter 回報平台工具缺少，請先執行 `flutter doctor` 並完成該平台的安裝設定。

若使用 VS Code，先確認 MySQL 已啟動，再到「執行與偵錯」選擇 **Emergency App (Java + Flutter Web)**，即可同時啟動後端與 Flutter 前端。前端網址固定為 `http://localhost:5000`。程式碼存檔後 Flutter 會自動熱重載；若改動未套用，可在偵錯工具列按「Restart」。若只要啟動單一部分，也可分別選擇 **Launch EmergencyApplication** 或 **Flutter Web (localhost:5000)**。

新增病人時，選「新增病人」後會開啟相機掃描條碼；若條碼已存在，系統會直接選取該病人。新病人的姓名可立即輸入，也可選「稍後補登」。左上方的護理人員選單可掃描護理師條碼並稍後補登姓名；掃描的護理師不會自動附加到急救紀錄。瀏覽器需允許相機權限；網頁相機通常要求使用 `localhost` 或 HTTPS。

## 6. 連接 Android 模擬器或實體裝置

前端目前預設使用 `http://localhost:8080/api`。Windows 桌面版可直接連接在同一台電腦執行的後端；Android 模擬器中的 `localhost` 指向模擬器本身，不是 Windows 主機。

API 網址可透過 `API_BASE_URL` 編譯參數設定，不必修改程式碼。Android 模擬器可使用：

```powershell
flutter run -d YOUR_ANDROID_DEVICE_ID --dart-define=API_BASE_URL=http://10.0.2.2:8080/api
```

使用 USB 連接實體 Android 裝置時，可先執行 `adb reverse tcp:8080 tcp:8080`，再將 API 網址設為 `http://127.0.0.1:8080/api`。若改用 Wi-Fi，請將網址主機換成電腦的區域網路 IP，例如 `http://192.168.1.10:8080/api`，並確認平板與電腦在同一網路、Windows 防火牆允許連線。

Android 開發版的網路權限及本機 HTTP 測試設定由 `android\app\src\debug\AndroidManifest.xml` 提供。這些設定不套用於正式版；正式部署需設定網路權限並使用 HTTPS。

## 7. 執行測試

在專案根目錄執行 Flutter 測試與靜態分析：

```powershell
flutter test
flutter analyze
```

測試 Spring Boot 後端時：

```powershell
Set-Location .\backend
mvn test
```

## 常見注意事項

- **資料表不存在：** 確認已在 `emergency_db` 執行 `backend\sql\schema.sql`。`ddl-auto` 設為 `none`，後端不會自動建表。
- **資料庫連線失敗：** 確認 MySQL 服務、連接埠 `3306`、`DB_URL`、`DB_USERNAME` 和 `DB_PASSWORD`。
- **後端連接埠被占用：** 預設連接埠為 `8080`；關閉占用該連接埠的程式，或修改 `backend\src\main\resources\application.yml` 中的 `server.port`。
- **前端顯示 API 錯誤：** 先啟動後端，再確認前端連線網址。API 呼叫失敗時，畫面會提示錯誤，但本機資料不會在連線恢復後自動補送。
- **無法建立伺服器端急救事件：** 需選取後端病人清單中的病人；畫面內建的範例病人 ID 不是資料庫整數 ID。
- **設定還原：** 自訂按鈕與排序目前只存在記憶體，關閉或重啟 App 後會回復預設值。
- **資料安全：** 不要將資料庫密碼提交到 Git；正式使用前需完成登入權限、病患資料保護、備份及實際環境驗證。

## 相關文件

- [相關軟體與操作說明書](docs/操作說明書.md)
- [系統實作說明](docs/chapter4_system_implementation.md)
- [資料庫設計](docs/database_design.md)
- [API 文件](docs/api_documentation.md)
- [資料庫執行注意事項](database/README.md)
