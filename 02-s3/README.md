# 02 · S3: Simple Storage Service

**Là gì:** kho lưu *object* (file + metadata) gần như vô hạn, truy cập qua HTTP. Độ bền 99.999999999%.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **Bucket** | Thùng chứa, tên **duy nhất toàn cầu**, gắn với một region. |
| **Object / Key** | File và "đường dẫn" của nó. S3 không có thư mục thật; `a/b/c.png` chỉ là key có dấu `/`. |
| **Storage class** | Standard, Intelligent-Tiering, Standard-IA, Glacier...: càng rẻ thì càng chậm hoặc tốn phí lấy ra. |
| **Versioning** | Giữ mọi phiên bản object, chống xoá nhầm. |
| **Lifecycle rule** | Tự chuyển class / tự xoá sau N ngày. |
| **Presigned URL** | Link có chữ ký, hết hạn sau X giây; cho client upload/download mà không cần credential. |
| **Event notification** | Có object mới → gửi tới Lambda / SQS / SNS / EventBridge. |

## Khi nào dùng

Ảnh/video người dùng upload, file tĩnh cho web (kèm CloudFront), backup, data lake (kèm Athena), artifact build.
**Không** dùng như database hay filesystem cần ghi đè từng byte.

## Bảo mật

Mặc định bucket mới là **private** và bật *Block Public Access*. Lộ dữ liệu S3 thường do người tự mở public.
Cho quyền bằng IAM policy hoặc bucket policy; chia sẻ tạm bằng presigned URL.

## Lệnh CLI

Từng lệnh, chạy lần lượt từng dòng: [cli.txt](cli.txt).

`aws s3 ...` là lệnh cấp cao (giống cp/ls); `aws s3api ...` là gọi thẳng API (versioning, policy, CORS...).
