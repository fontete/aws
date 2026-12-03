#!/usr/bin/env bash
# Fan-out: one SNS topic, two SQS subscribers, one of them filtered.
source "$(dirname "$0")/../lib/common.sh"

make_queue() {
  local name=$1 url arn
  url=$(aws sqs create-queue --queue-name "$name" --query QueueUrl --output text)
  arn=$(aws sqs get-queue-attributes --queue-url "$url" --attribute-names QueueArn \
    --query Attributes.QueueArn --output text)
  # Allow the topic to send into this queue (required on real AWS).
  policy=$(jq -nc --arg q "$arn" --arg t "$topic_arn" '{Version:"2012-10-17",Statement:[{
    Effect:"Allow",Principal:{Service:"sns.amazonaws.com"},Action:"sqs:SendMessage",
    Resource:$q,Condition:{ArnEquals:{"aws:SourceArn":$t}}}]}')
  aws sqs set-queue-attributes --queue-url "$url" \
    --attributes "$(jq -nc --arg p "$policy" '{Policy:$p}')"
  echo "$url $arn"
}

step "Tạo topic demo-orders"
topic_arn=$(aws sns create-topic --name demo-orders --query TopicArn --output text)
echo "$topic_arn"

step "Tạo 2 queue và subscribe"
read -r all_url all_arn < <(make_queue demo-orders-all)
read -r big_url big_arn < <(make_queue demo-orders-big)
aws sns subscribe --topic-arn "$topic_arn" --protocol sqs --notification-endpoint "$all_arn" \
  --attributes RawMessageDelivery=true --query SubscriptionArn --output text
aws sns subscribe --topic-arn "$topic_arn" --protocol sqs --notification-endpoint "$big_arn" \
  --attributes '{"RawMessageDelivery":"true","FilterPolicy":"{\"tier\":[\"big\"]}"}' \
  --query SubscriptionArn --output text

step "Publish 2 đơn: một đơn nhỏ, một đơn lớn"
pub() { aws sns publish --topic-arn "$topic_arn" --message "$1" \
  --message-attributes "{\"tier\":{\"DataType\":\"String\",\"StringValue\":\"$2\"}}" >/dev/null; }
pub '{"order":"A1","total":50000}' small
pub '{"order":"A2","total":5000000}' big

drain() { aws sqs receive-message --queue-url "$1" --wait-time-seconds 3 --max-number-of-messages 10 \
  --query 'Messages[].Body' --output text; }
step "Queue demo-orders-all nhận cả 2"; drain "$all_url"
step "Queue demo-orders-big chỉ nhận đơn lớn (filter policy)"; drain "$big_url"
ok "SNS xong"
