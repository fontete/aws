# 09 · Secrets Manager & SSM Parameter Store

Hai nơi để cấu hình và bí mật **không nằm trong code hay biến môi trường commit vào git**.

## So sánh

| | **SSM Parameter Store** | **Secrets Manager** |
|---|---|---|
| Lưu gì | Cấu hình, feature flag, URL, cả secret (`SecureString`) | Secret: mật khẩu DB, API key, token |
| Mã hoá | `SecureString` dùng KMS | Luôn mã hoá bằng KMS |
| Xoay vòng (rotation) | Không có sẵn | Có sẵn, tự đổi mật khẩu RDS bằng Lambda |
| Phân cấp | Đường dẫn `/app/prod/db/host`, lấy cả cây bằng `get-parameters-by-path` | Tên phẳng, JSON trong một secret |
| Giá | Standard miễn phí | ~0.40 USD/secret/tháng + phí API |

Quy tắc ngón tay cái: **cấu hình → SSM**, **bí mật cần xoay vòng → Secrets Manager**.

## Cách ứng dụng đọc

- Lambda/ECS: cấp quyền `ssm:GetParameter` / `secretsmanager:GetSecretValue` trong role, đọc lúc khởi động và cache.
- ECS task definition: tham chiếu thẳng `valueFrom: arn:aws:secretsmanager:...`, container nhận như biến môi trường.
- Không log giá trị secret.

## Lệnh CLI

Từng lệnh, chạy lần lượt từng dòng: [cli.txt](cli.txt).
