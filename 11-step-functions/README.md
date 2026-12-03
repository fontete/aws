# 11 · Step Functions

**Là gì:** điều phối (orchestration) nhiều bước thành một **state machine** mô tả bằng JSON (Amazon States Language). Step Functions lo retry, timeout, rẽ nhánh, chạy song song và lưu lịch sử từng bước.

## Khái niệm chính

| State | Làm gì |
|---|---|
| `Task` | Gọi một việc: Lambda, DynamoDB, SQS, ECS, HTTP... (hơn 200 integration trực tiếp, không cần Lambda trung gian). |
| `Choice` | Rẽ nhánh theo dữ liệu (`if total > 1000000`). |
| `Parallel` / `Map` | Chạy song song nhiều nhánh / lặp qua mảng. |
| `Wait` | Chờ N giây hoặc tới một thời điểm. |
| `Pass`, `Succeed`, `Fail` | Biến đổi dữ liệu, kết thúc thành công / thất bại. |

Mỗi `Task` có `Retry` (thử lại với backoff) và `Catch` (bắt lỗi, chuyển sang bước bù trừ).

| Loại workflow | Dùng khi |
|---|---|
| **Standard** | Quy trình dài (tới 1 năm), cần lịch sử đầy đủ: duyệt đơn, onboarding. Trả tiền theo số chuyển trạng thái. |
| **Express** | Khối lượng lớn, ngắn (< 5 phút): xử lý stream, IoT. Rẻ hơn nhiều. |

## Vì sao không viết hết trong một Lambda?

Một Lambda gọi lần lượt 5 service phải tự lo retry, timeout 15 phút, trạng thái khi chết giữa chừng.
Step Functions tách từng bước, nhìn được luồng trên giao diện, và mẫu **saga** (bước bù trừ khi lỗi) dễ viết hơn.

## Lệnh hay dùng

```bash
aws stepfunctions create-state-machine --name flow --definition file://flow.json --role-arn $ROLE
aws stepfunctions start-execution --state-machine-arn $SM --input '{"total":5}'
aws stepfunctions describe-execution --execution-arn $EXEC
aws stepfunctions get-execution-history --execution-arn $EXEC
```
