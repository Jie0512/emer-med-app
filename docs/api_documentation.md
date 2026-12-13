# API 文件索引

此文件記錄已實作與未來規劃的 API。

## 急救紀錄刪除

- `GET /api/patients/{patientId}/emergency-logs`：依建立順序列出病人的急救事件，包含開始時間、結束時間、結果與進行狀態。
- `DELETE /api/emergency-logs/{emergencyLogId}/log-i/{logEntryId}`：刪除指定急救事件中的單筆處置紀錄。處置紀錄必須屬於指定的急救事件；成功回應為 `204 No Content`。
- `DELETE /api/emergency-logs/{emergencyLogId}`：刪除指定急救事件及其關聯的處置與評估資料；成功回應為 `204 No Content`。

## 病人建立與條碼

- `POST /api/patients`：`name` 可先使用「病人1」等預設名稱，`barcode` 可為 `null`；新增後可透過 `PUT /api/patients/{patientId}` 補登姓名或條碼。
- `barcode` 有值時仍須唯一；未掃描前可保留為 `null`。

其他 API 可按功能逐步補充，例如：

- 病患與身分辨識
- 急救事件與時間紀錄
- 初始評估與急救處置
- 藥物及給藥紀錄
- 血壓與心跳歷程
- 醫師呼叫及抵達紀錄
- 急救結束、結果與紀錄匯出

以上其餘項目僅為文件分類建議，不代表已存在 API 或已定義請求/回應格式。
