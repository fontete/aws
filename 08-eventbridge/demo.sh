#!/usr/bin/env bash
# Custom bus + content-based rule: only orders above 1,000,000 reach the SQS target.
source "$(dirname "$0")/../lib/common.sh"

readonly BUS=demo-shop-bus
readonly RULE=demo-big-orders

step "Tạo bus $BUS và queue đích"
quiet aws events create-event-bus --name "$BUS"
q_url=$(aws sqs create-queue --queue-name demo-big-orders --query QueueUrl --output text)
q_arn=$(aws sqs get-queue-attributes --queue-url "$q_url" --attribute-names QueueArn \
  --query Attributes.QueueArn --output text)

step "Rule $RULE: source=shop.orders AND detail.total > 1000000"
aws events put-rule --name "$RULE" --event-bus-name "$BUS" --event-pattern '{
  "source": ["shop.orders"],
  "detail-type": ["OrderPlaced"],
  "detail": {"total": [{"numeric": [">", 1000000]}]}
}' --query RuleArn --output text
aws events put-targets --rule "$RULE" --event-bus-name "$BUS" \
  --targets "Id=queue,Arn=$q_arn" --query FailedEntryCount --output text

step "Bắn 2 event: total 200000 và 3000000"
for total in 200000 3000000; do
  entry=$(jq -nc --arg bus "$BUS" --argjson t "$total" \
    '[{EventBusName:$bus, Source:"shop.orders", DetailType:"OrderPlaced", Detail:({total:$t}|tojson)}]')
  aws events put-events --entries "$entry" --query FailedEntryCount --output text
done

step "Queue chỉ nhận event lớn"
aws sqs receive-message --queue-url "$q_url" --wait-time-seconds 5 --max-number-of-messages 10 \
  --query 'Messages[].Body' --output text | jq -c '{source, "detail-type": .["detail-type"], detail}'
ok "EventBridge xong"
