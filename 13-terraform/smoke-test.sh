#!/usr/bin/env bash
# Exercise the resources Terraform created: REST API -> Lambda, SNS filter, EventBridge rule, Step Functions.
source "$(dirname "$0")/../lib/common.sh"
cd "$(dirname "$0")"

out() { terraform output -raw "$1"; }
queue_url() { aws sqs get-queue-url --queue-name "$1" --query QueueUrl --output text; }
drain() {
  aws sqs receive-message --queue-url "$(queue_url "$1")" --wait-time-seconds 5 \
    --max-number-of-messages 10 --query 'Messages[].Body' --output text
}

step "REST API → Lambda"
curl -sf "$(out hello_url)" | jq -c .

step "SNS: publish đơn nhỏ + đơn lớn, queue *-orders-big chỉ nhận đơn lớn"
topic=$(out orders_topic_arn)
for tier in small big; do
  aws sns publish --topic-arn "$topic" --message "{\"tier\":\"$tier\"}" \
    --message-attributes "{\"tier\":{\"DataType\":\"String\",\"StringValue\":\"$tier\"}}" >/dev/null
done
echo "  all: $(drain tf-dev-orders-all | tr '\t' ' ')"
echo "  big: $(drain tf-dev-orders-big)"

step "EventBridge: chỉ event total > ngưỡng tới queue"
bus=$(out event_bus)
for total in 200000 3000000; do
  aws events put-events --entries "$(jq -nc --arg b "$bus" --argjson t "$total" \
    '[{EventBusName:$b,Source:"shop.orders",DetailType:"OrderPlaced",Detail:({total:$t}|tojson)}]')" >/dev/null
done
drain tf-dev-big-orders | jq -c .detail

step "Step Functions"
exec_arn=$(aws stepfunctions start-execution --state-machine-arn "$(out state_machine_arn)" \
  --input '{"total":5000000}' --query executionArn --output text)
sleep 1
aws stepfunctions describe-execution --execution-arn "$exec_arn" --query '[status, output]' --output text

ok "Hạ tầng Terraform hoạt động"
