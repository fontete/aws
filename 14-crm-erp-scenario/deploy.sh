#!/usr/bin/env bash
# Deploy the CRM-ERP order system onto LocalStack (idempotent: safe to re-run).
source "$(dirname "$0")/../lib/common.sh"
here=$(cd "$(dirname "$0")" && pwd)
source "$here/names.sh"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

make_table() {
  aws dynamodb describe-table --table-name "$1" >/dev/null 2>&1 && return
  aws dynamodb create-table --table-name "$1" --billing-mode PAY_PER_REQUEST \
    --attribute-definitions "AttributeName=$2,AttributeType=S" \
    --key-schema "AttributeName=$2,KeyType=HASH" >/dev/null
  aws dynamodb wait table-exists --table-name "$1"
}

deploy_function() {
  local name=$1 handler=$2
  if aws lambda get-function --function-name "$name" >/dev/null 2>&1; then
    aws lambda update-function-code --function-name "$name" --zip-file "fileb://$tmp/app.zip" >/dev/null
  else
    aws lambda create-function --function-name "$name" --runtime python3.12 --handler "$handler" \
      --zip-file "fileb://$tmp/app.zip" --role "arn:aws:iam::$ACCOUNT_ID:role/$ROLE" --timeout 15 \
      --environment "Variables={ORDERS_TABLE=$T_ORDERS,INVENTORY_TABLE=$T_INVENTORY,CUSTOMERS_TABLE=$T_CUSTOMERS,EVENT_BUS=$BUS}" \
      >/dev/null
  fi
  aws lambda wait function-active-v2 --function-name "$name"
  aws lambda wait function-updated-v2 --function-name "$name"
  echo "  λ $name ($handler)"
}

# Route events of the given detail-types to a Lambda function.
route_to_lambda() {
  local rule=$1 pattern=$2 fn=$3
  rule_arn=$(aws events put-rule --name "$rule" --event-bus-name "$BUS" \
    --event-pattern "$pattern" --query RuleArn --output text)
  aws events put-targets --rule "$rule" --event-bus-name "$BUS" \
    --targets "Id=fn,Arn=arn:aws:lambda:$AWS_REGION:$ACCOUNT_ID:function:$fn" >/dev/null
  quiet aws lambda add-permission --function-name "$fn" --statement-id "events-$rule" \
    --action lambda:InvokeFunction --principal events.amazonaws.com --source-arn "$rule_arn"
  echo "  rule $rule → λ $fn"
}

step "1. Bảng DynamoDB: đơn hàng (app), tồn kho (ERP), khách hàng (CRM)"
make_table "$T_ORDERS" order_id
make_table "$T_INVENTORY" sku
make_table "$T_CUSTOMERS" customer_id

step "2. Dữ liệu mẫu"
"$here/seed.sh"

step "3. Lambda: 4 service dùng chung 1 gói code"
quiet aws iam create-role --role-name "$ROLE" --assume-role-policy-document \
  '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
quiet aws iam attach-role-policy --role-name "$ROLE" \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
(cd "$here/src" && zip -qr "$tmp/app.zip" . -x '__pycache__/*')
deploy_function "$FN_API" app.order_api
deploy_function "$FN_ERP" app.erp_inventory
deploy_function "$FN_STATUS" app.order_status
deploy_function "$FN_CRM" app.crm_customer

step "4. Event bus $BUS"
quiet aws events create-event-bus --name "$BUS"

step "5. OrderPlaced → SQS (đệm cho ERP, có DLQ) → λ ERP"
dlq_url=$(aws sqs create-queue --queue-name "$Q_ERP-dlq" --query QueueUrl --output text)
dlq_arn=$(aws sqs get-queue-attributes --queue-url "$dlq_url" --attribute-names QueueArn --query Attributes.QueueArn --output text)
q_url=$(aws sqs create-queue --queue-name "$Q_ERP" --attributes "$(jq -nc --arg a "$dlq_arn" \
  '{VisibilityTimeout:"30", RedrivePolicy:({deadLetterTargetArn:$a, maxReceiveCount:"3"}|tojson)}')" \
  --query QueueUrl --output text)
q_arn=$(aws sqs get-queue-attributes --queue-url "$q_url" --attribute-names QueueArn --query Attributes.QueueArn --output text)
aws events put-rule --name "$PREFIX-order-placed" --event-bus-name "$BUS" \
  --event-pattern '{"source":["app.orders"],"detail-type":["OrderPlaced"]}' >/dev/null
aws events put-targets --rule "$PREFIX-order-placed" --event-bus-name "$BUS" \
  --targets "Id=erp-queue,Arn=$q_arn" >/dev/null
if [[ -z "$(aws lambda list-event-source-mappings --function-name "$FN_ERP" --query 'EventSourceMappings[0].UUID' --output text | grep -v None)" ]]; then
  aws lambda create-event-source-mapping --function-name "$FN_ERP" --event-source-arn "$q_arn" \
    --batch-size 1 >/dev/null
fi
echo "  rule $PREFIX-order-placed → SQS $Q_ERP → λ $FN_ERP"

step "6. Kết quả kho → λ cập nhật trạng thái; đơn xác nhận → λ CRM"
route_to_lambda "$PREFIX-inventory-result" \
  '{"source":["erp.inventory"],"detail-type":["InventoryReserved","OutOfStock"]}' "$FN_STATUS"
route_to_lambda "$PREFIX-order-confirmed" \
  '{"source":["app.orders"],"detail-type":["OrderConfirmed"]}' "$FN_CRM"

step "7. REST API: mọi đường dẫn /{proxy+} → λ $FN_API (Lambda tự định tuyến)"
id=$(api_id)
if [[ "$id" == "None" ]]; then
  id=$(aws apigateway create-rest-api --name "$API_NAME" --query id --output text)
fi
root_id=$(aws apigateway get-resources --rest-api-id "$id" --query "items[?path=='/'].id" --output text)
proxy_id=$(aws apigateway get-resources --rest-api-id "$id" --query "items[?path=='/{proxy+}'].id | [0]" --output text)
if [[ "$proxy_id" == "None" ]]; then
  proxy_id=$(aws apigateway create-resource --rest-api-id "$id" --parent-id "$root_id" \
    --path-part '{proxy+}' --query id --output text)
fi
quiet aws apigateway put-method --rest-api-id "$id" --resource-id "$proxy_id" \
  --http-method ANY --authorization-type NONE
aws apigateway put-integration --rest-api-id "$id" --resource-id "$proxy_id" --http-method ANY \
  --type AWS_PROXY --integration-http-method POST \
  --uri "arn:aws:apigateway:$AWS_REGION:lambda:path/2015-03-31/functions/arn:aws:lambda:$AWS_REGION:$ACCOUNT_ID:function:$FN_API/invocations" \
  >/dev/null
quiet aws lambda add-permission --function-name "$FN_API" --statement-id "rest-api-$id" \
  --action lambda:InvokeFunction --principal apigateway.amazonaws.com \
  --source-arn "arn:aws:execute-api:$AWS_REGION:$ACCOUNT_ID:$id/*"
aws apigateway create-deployment --rest-api-id "$id" --stage-name "$API_STAGE" >/dev/null
echo "  $(api_url)"
ok "Đã deploy hệ thống CRM-ERP"
