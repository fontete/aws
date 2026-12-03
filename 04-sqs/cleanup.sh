#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
for q in demo-jobs demo-jobs-dlq; do
  url=$(aws sqs get-queue-url --queue-name "$q" --query QueueUrl --output text 2>/dev/null || true)
  [[ -n "$url" ]] && quiet aws sqs delete-queue --queue-url "$url"
done
ok "Đã xoá queue demo-jobs, demo-jobs-dlq"
