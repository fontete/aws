#!/usr/bin/env bash
# Queue with a dead-letter queue: a message that is never deleted ends up in the DLQ.
source "$(dirname "$0")/../lib/common.sh"

readonly MAX_RECEIVES=2
readonly VISIBILITY_SECONDS=1

step "Tạo DLQ và queue chính (sau $MAX_RECEIVES lần nhận không xoá → sang DLQ)"
dlq_url=$(aws sqs create-queue --queue-name demo-jobs-dlq --query QueueUrl --output text)
dlq_arn=$(aws sqs get-queue-attributes --queue-url "$dlq_url" --attribute-names QueueArn \
  --query Attributes.QueueArn --output text)
attrs=$(jq -nc --arg arn "$dlq_arn" --arg n "$MAX_RECEIVES" --arg vis "$VISIBILITY_SECONDS" \
  '{RedrivePolicy: ({deadLetterTargetArn: $arn, maxReceiveCount: $n} | tojson),
    VisibilityTimeout: $vis}')
url=$(aws sqs create-queue --queue-name demo-jobs --attributes "$attrs" \
  --query QueueUrl --output text)
echo "queue: $url"

step "Gửi 2 message"
aws sqs send-message --queue-url "$url" --message-body '{"job":"resize","id":1}' --query MessageId --output text
aws sqs send-message --queue-url "$url" --message-body '{"job":"resize","id":2}' --query MessageId --output text

step "Consumer tốt: nhận 1 message, xử lý, rồi XOÁ"
msg=$(aws sqs receive-message --queue-url "$url" --wait-time-seconds 5 --max-number-of-messages 1)
jq -r '.Messages[0].Body' <<<"$msg"
aws sqs delete-message --queue-url "$url" --receipt-handle "$(jq -r '.Messages[0].ReceiptHandle' <<<"$msg")"

step "Consumer lỗi: nhận message còn lại nhưng KHÔNG xoá, lặp lại"
for attempt in $(seq 1 $((MAX_RECEIVES + 1))); do
  body=$(aws sqs receive-message --queue-url "$url" --wait-time-seconds 3 \
    --query 'Messages[0].Body' --output text)
  echo "  lần $attempt: $body"
  sleep $((VISIBILITY_SECONDS + 1))
done

step "Message hỏng giờ nằm trong DLQ"
aws sqs receive-message --queue-url "$dlq_url" --wait-time-seconds 5 --query 'Messages[0].Body' --output text
ok "SQS xong"
