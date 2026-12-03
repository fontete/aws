# 06 · Lambda

**Là gì:** chạy code theo sự kiện mà không quản lý server. Trả tiền theo số lần gọi × thời gian chạy × RAM.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **Function** | Code + runtime (Python, Node.js, Java, Go qua `provided.al2023`...) + cấu hình. |
| **Handler** | Hàm được gọi: `file.function`, nhận `(event, context)`. |
| **Execution role** | IAM role function *mượn* khi chạy. Quyền đọc S3, ghi DynamoDB... cấp ở đây. |
| **Trigger / event source** | API Gateway, S3, SQS, SNS, EventBridge, DynamoDB Streams, lịch cron... |
| **Memory / timeout** | 128 MB – 10 GB (CPU tăng theo RAM); timeout tối đa 15 phút. |
| **Cold start** | Lần gọi đầu (hoặc sau khi rảnh) phải khởi tạo môi trường → chậm hơn vài trăm ms. Code khởi tạo đặt ngoài handler để tái sử dụng. |
| **Concurrency** | Mỗi request đồng thời = một môi trường. Giới hạn mặc định 1000/region. |
| **Layer** | Gói thư viện dùng chung giữa nhiều function. |
| **Sync vs async invoke** | `RequestResponse` chờ kết quả; `Event` trả ngay, Lambda tự retry 2 lần. |

## Khi nào dùng / không dùng

Dùng: API nhẹ, xử lý file sau upload, consumer SQS, cron job, glue giữa các service.
Không hợp: job chạy > 15 phút, cần kết nối giữ lâu (WebSocket server tự viết), tải đều và cao liên tục (EC2/ECS rẻ hơn).

## Deploy thủ công vs IaC

Demo này dùng CLI để thấy từng bước. Dự án thật nên dùng **SAM / CDK / Terraform / Serverless Framework** (xem `12-cloudformation`).
`lstk sam`, `lstk cdk`, `lstk terraform` chạy các công cụ đó trỏ sẵn vào LocalStack.

## LocalStack lưu ý

Mỗi function chạy trong một container Docker riêng mà LocalStack tự tạo, nên lần invoke đầu tiên chậm (kéo image runtime).
Xem log: `lstk logs --follow` hoặc `aws logs tail /aws/lambda/<tên> --follow`.

## Lệnh hay dùng

```bash
aws lambda create-function --function-name f --runtime python3.12 --handler handler.handler \
  --zip-file fileb://function.zip --role arn:aws:iam::000000000000:role/r
aws lambda invoke --function-name f --payload '{"name":"An"}' --cli-binary-format raw-in-base64-out out.json
aws lambda update-function-code --function-name f --zip-file fileb://function.zip
aws lambda update-function-configuration --function-name f --environment 'Variables={STAGE=dev}'
```
