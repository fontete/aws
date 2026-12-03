# 05 · SNS: Simple Notification Service

**Là gì:** dịch vụ pub/sub. Publisher gửi 1 message vào **topic**, SNS đẩy bản sao tới **mọi subscriber**.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **Topic** | Kênh phát. Standard hoặc FIFO (`.fifo`, chỉ subscribe được SQS FIFO). |
| **Subscription** | Đích nhận: SQS, Lambda, HTTP(S) endpoint, email, SMS, mobile push. |
| **Filter policy** | Subscriber chỉ nhận message có *message attributes* (hoặc body) khớp điều kiện. |
| **Raw message delivery** | Gửi nguyên body cho SQS/HTTP thay vì bọc trong JSON envelope của SNS. |

## Mẫu fan-out

```
              ┌─▶ SQS email-queue    ─▶ service gửi email
OrderPlaced ──┼─▶ SQS invoice-queue  ─▶ service xuất hoá đơn
   (SNS)      └─▶ SQS analytics      ─▶ (chỉ nhận đơn > 1tr nhờ filter policy)
```

Thêm consumer mới chỉ cần subscribe thêm queue, không sửa publisher. SQS phía sau giúp từng consumer có đệm và retry riêng.

## Khi nào dùng

Fan-out sự kiện tới nhiều hệ thống, cảnh báo (CloudWatch Alarm → SNS → email/Slack), gửi SMS/push.
Cần định tuyến phức tạp theo nội dung, nhiều nguồn sự kiện, replay → cân nhắc **EventBridge** (`08-eventbridge`).

## Lệnh hay dùng

```bash
aws sns create-topic --name orders
aws sns subscribe --topic-arn $TOPIC --protocol sqs --notification-endpoint $QUEUE_ARN
aws sns publish --topic-arn $TOPIC --message '{"id":1}' \
  --message-attributes '{"type":{"DataType":"String","StringValue":"order"}}'
aws sns list-subscriptions-by-topic --topic-arn $TOPIC
```

Trên AWS thật, queue cần **queue policy** cho phép `sns.amazonaws.com` gửi vào. LocalStack mặc định bỏ qua, nhưng demo vẫn đặt cho đúng thói quen.
