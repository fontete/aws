#!/usr/bin/env bash
# Write structured logs, filter them, push a custom metric and alarm on it.
source "$(dirname "$0")/../lib/common.sh"

readonly GROUP=/demo/app
readonly STREAM=instance-1
readonly NAMESPACE=Demo
readonly ALARM=demo-orders-failed

step "Tạo log group $GROUP (retention 7 ngày) và stream"
quiet aws logs create-log-group --log-group-name "$GROUP"
aws logs put-retention-policy --log-group-name "$GROUP" --retention-in-days 7
quiet aws logs create-log-stream --log-group-name "$GROUP" --log-stream-name "$STREAM"

step "Ghi 3 dòng log JSON"
now=$(($(date +%s) * 1000))
events=$(jq -nc --argjson t "$now" '[
  {timestamp:$t,       message:({level:"INFO", msg:"order created", order:"A1"}|tojson)},
  {timestamp:($t+1),   message:({level:"ERROR",msg:"payment failed",order:"A2"}|tojson)},
  {timestamp:($t+2),   message:({level:"INFO", msg:"order shipped", order:"A1"}|tojson)}]')
aws logs put-log-events --log-group-name "$GROUP" --log-stream-name "$STREAM" \
  --log-events "$events" >/dev/null

step "Lọc dòng có level = ERROR"
# On real AWS the server filters with: --filter-pattern '{ $.level = "ERROR" }'
# LocalStack ignores filter patterns and returns every event, so filter client-side too.
aws logs filter-log-events --log-group-name "$GROUP" --filter-pattern '{ $.level = "ERROR" }' \
  --query 'events[].message' --output json | jq -c '.[] | fromjson | select(.level == "ERROR")'

step "Đẩy custom metric OrdersFailed và tạo alarm khi > 0"
aws cloudwatch put-metric-alarm --alarm-name "$ALARM" --namespace "$NAMESPACE" \
  --metric-name OrdersFailed --statistic Sum --period 60 --evaluation-periods 1 \
  --threshold 0 --comparison-operator GreaterThanThreshold --treat-missing-data notBreaching
aws cloudwatch put-metric-data --namespace "$NAMESPACE" --metric-name OrdersFailed --value 1
aws cloudwatch describe-alarms --alarm-names "$ALARM" \
  --query 'MetricAlarms[].{alarm:AlarmName,state:StateValue}' --output table
echo "(Trạng thái chuyển sang ALARM sau một chu kỳ đánh giá, khoảng 1 phút.)"
ok "CloudWatch xong"
