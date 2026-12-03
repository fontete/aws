# 10 · CloudWatch (Logs, Metrics, Alarms)

**Là gì:** hệ thống quan sát (observability) mặc định của AWS.

## Ba phần chính

| Phần | Giải thích |
|---|---|
| **Logs** | *Log group* (vd `/aws/lambda/demo-hello`) chứa nhiều *log stream*. Lambda tự ghi stdout vào đây. Đặt **retention** để không lưu mãi (tốn tiền). |
| **Logs Insights** | Truy vấn log bằng ngôn ngữ riêng: `fields @timestamp, @message \| filter @message like /ERROR/ \| sort @timestamp desc`. |
| **Metrics** | Chuỗi số theo thời gian: `Invocations`, `Errors`, `Duration` của Lambda; `CPUUtilization` của EC2... Có thể tự đẩy custom metric. |
| **Metric filter** | Biến log thành metric, vd đếm số dòng chứa `ERROR`. |
| **Alarms** | Ngưỡng trên metric → trạng thái `ALARM` → gửi SNS / tự scale. |
| **Dashboards** | Bảng biểu đồ. |

Ngoài ra: **X-Ray** (tracing phân tán), **CloudTrail** (nhật ký *ai đã gọi API nào*, phục vụ audit, khác với log ứng dụng).

## Thói quen tốt

- Log dạng **JSON có cấu trúc** để Insights lọc theo trường.
- Retention 7–30 ngày cho dev, theo quy định cho prod.
- Alarm tối thiểu: lỗi Lambda > 0, độ dài DLQ > 0, 5xx của API Gateway.

## LocalStack lưu ý

Bản 2026.11 bỏ qua `--filter-pattern` của `filter-log-events` (trả về mọi dòng), nên `demo.sh` lọc thêm bằng `jq`.
Alarm cần một chu kỳ đánh giá (~1 phút) mới chuyển `OK → ALARM`.

## Lệnh hay dùng

```bash
aws logs tail /aws/lambda/demo-hello --follow --since 10m
aws logs filter-log-events --log-group-name /aws/lambda/demo-hello --filter-pattern ERROR
aws logs put-retention-policy --log-group-name /aws/lambda/demo-hello --retention-in-days 14
aws cloudwatch put-metric-data --namespace Demo --metric-name Orders --value 1
aws cloudwatch put-metric-alarm ...   # xem demo.sh
```
