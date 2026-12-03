# 08 · EventBridge

**Là gì:** "xe buýt sự kiện" (event bus). Các service bắn event vào bus; **rule** so khớp nội dung event và chuyển tới **target**.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **Event bus** | `default` (nhận event từ chính các service AWS) hoặc custom bus cho ứng dụng của bạn. |
| **Event** | JSON có `source`, `detail-type`, `detail`. Ví dụ `source: shop.orders`, `detail-type: OrderPlaced`. |
| **Rule + event pattern** | Bộ lọc theo nội dung: `{"source":["shop.orders"],"detail":{"total":[{"numeric":[">",1000000]}]}}`. |
| **Target** | Lambda, SQS, SNS, Step Functions, API ngoài (API destination)... tối đa 5 target mỗi rule. |
| **Schedule** | Rule chạy theo lịch `rate(5 minutes)` / `cron(0 2 * * ? *)`. Mới hơn: **EventBridge Scheduler**. |
| **Archive / Replay** | Lưu event và phát lại để debug hoặc xử lý lại. |
| **Pipes** | Nối nguồn (SQS, DynamoDB Stream, Kinesis) → lọc/biến đổi → đích, không cần viết Lambda. |

## So với SNS

SNS: lọc theo message attribute, cực nhanh, fan-out tới endpoint đơn giản.
EventBridge: lọc sâu theo nội dung JSON, nhận event từ hơn 200 service AWS và SaaS, có schema registry, archive/replay. Hợp cho kiến trúc hướng sự kiện (event-driven) giữa các bounded context.

## Lệnh hay dùng

```bash
aws events create-event-bus --name shop
aws events put-rule --name big-orders --event-bus-name shop --event-pattern file://pattern.json
aws events put-targets --rule big-orders --event-bus-name shop --targets Id=1,Arn=$QUEUE_ARN
aws events put-events --entries '[{"EventBusName":"shop","Source":"shop.orders","DetailType":"OrderPlaced","Detail":"{\"total\":5}"}]'
```
