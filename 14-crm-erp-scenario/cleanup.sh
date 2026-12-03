#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
source "$(dirname "$0")/names.sh"

for id in $(aws apigateway get-rest-apis --query "items[?name=='$API_NAME'].id" --output text); do
  quiet aws apigateway delete-rest-api --rest-api-id "$id"
done
for rule in "$PREFIX-order-placed" "$PREFIX-inventory-result" "$PREFIX-order-confirmed"; do
  for target in $(aws events list-targets-by-rule --rule "$rule" --event-bus-name "$BUS" \
      --query 'Targets[].Id' --output text 2>/dev/null); do
    quiet aws events remove-targets --rule "$rule" --event-bus-name "$BUS" --ids "$target"
  done
  quiet aws events delete-rule --name "$rule" --event-bus-name "$BUS"
done
quiet aws events delete-event-bus --name "$BUS"
for uuid in $(aws lambda list-event-source-mappings --function-name "$FN_ERP" \
    --query 'EventSourceMappings[].UUID' --output text 2>/dev/null); do
  quiet aws lambda delete-event-source-mapping --uuid "$uuid"
done
for fn in "$FN_API" "$FN_ERP" "$FN_STATUS" "$FN_CRM"; do
  quiet aws lambda delete-function --function-name "$fn"
  quiet aws logs delete-log-group --log-group-name "/aws/lambda/$fn"
done
for q in "$Q_ERP" "$Q_ERP-dlq"; do
  url=$(aws sqs get-queue-url --queue-name "$q" --query QueueUrl --output text 2>/dev/null || true)
  [[ -n "$url" ]] && quiet aws sqs delete-queue --queue-url "$url"
done
for t in "$T_ORDERS" "$T_INVENTORY" "$T_CUSTOMERS"; do quiet aws dynamodb delete-table --table-name "$t"; done
quiet aws iam detach-role-policy --role-name "$ROLE" \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
quiet aws iam delete-role --role-name "$ROLE"
ok "Đã xoá toàn bộ hệ thống crm-erp-*"
