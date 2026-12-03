#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws sns delete-topic --topic-arn "arn:aws:sns:$AWS_REGION:$ACCOUNT_ID:demo-orders"
for q in demo-orders-all demo-orders-big; do
  url=$(aws sqs get-queue-url --queue-name "$q" --query QueueUrl --output text 2>/dev/null || true)
  [[ -n "$url" ]] && quiet aws sqs delete-queue --queue-url "$url"
done
ok "Đã xoá topic demo-orders và 2 queue"
