# 04 · SQS: Simple Queue Service

**Là gì:** hàng đợi message được quản lý hoàn toàn. Bên gửi (producer) và bên xử lý (consumer) tách rời: consumer chậm hay chết thì message vẫn chờ trong queue.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **Standard queue** | Throughput gần như vô hạn, giao **ít nhất một lần**, thứ tự không đảm bảo. |
| **FIFO queue** | Đúng thứ tự trong cùng `MessageGroupId`, chống trùng bằng `MessageDeduplicationId`. Tên phải kết thúc `.fifo`. |
| **Visibility timeout** | Khi consumer nhận message, nó bị "ẩn" N giây. Xử lý xong phải `delete-message`; không xoá thì hết hạn message hiện lại cho consumer khác. |
| **Long polling** | `--wait-time-seconds 20`: chờ tới khi có message, tránh gọi rỗng liên tục (đỡ tốn tiền). |
| **DLQ (dead-letter queue)** | Message thất bại quá `maxReceiveCount` lần sẽ bị chuyển sang queue riêng để điều tra. |
| **Retention** | Message lưu tối đa 14 ngày (mặc định 4). |

## Hệ quả khi code

"Ít nhất một lần" nghĩa là có thể nhận **trùng**. Consumer phải **idempotent** (xử lý 2 lần cũng cho cùng kết quả), ví dụ lưu `messageId` đã xử lý.

## Khi nào dùng

Gửi email/thông báo nền, xử lý ảnh sau upload, san tải đỉnh (đơn hàng đổ về cùng lúc), nối các microservice mà không gọi trực tiếp.
Lambda có thể đọc SQS tự động (event source mapping).

## SQS vs SNS vs EventBridge

- **SQS**: 1 message → **1** consumer lấy (kéo/pull). Có đệm.
- **SNS**: 1 message → **nhiều** subscriber cùng nhận (đẩy/push). Không đệm.
- **EventBridge**: bus sự kiện, định tuyến theo *nội dung* event tới nhiều đích.
Mẫu kinh điển **fan-out**: SNS topic → nhiều SQS queue (xem `05-sns`).

## Lệnh hay dùng

```bash
aws sqs create-queue --queue-name jobs
aws sqs send-message --queue-url $URL --message-body '{"id":1}'
aws sqs receive-message --queue-url $URL --wait-time-seconds 10 --max-number-of-messages 10
aws sqs delete-message --queue-url $URL --receipt-handle $HANDLE
aws sqs get-queue-attributes --queue-url $URL --attribute-names ApproximateNumberOfMessages
```
