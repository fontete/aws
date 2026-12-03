#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws events remove-targets --rule demo-big-orders --event-bus-name demo-shop-bus --ids queue
quiet aws events delete-rule --name demo-big-orders --event-bus-name demo-shop-bus
quiet aws events delete-event-bus --name demo-shop-bus
url=$(aws sqs get-queue-url --queue-name demo-big-orders --query QueueUrl --output text 2>/dev/null || true)
[[ -n "$url" ]] && quiet aws sqs delete-queue --queue-url "$url"
ok "Đã xoá bus, rule và queue demo-big-orders"
