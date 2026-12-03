#!/usr/bin/env bash
# REST API: GET /hello -> Lambda demo-hello (proxy integration), deployed to stage dev.
source "$(dirname "$0")/../lib/common.sh"

readonly FN=demo-hello
readonly API_NAME=demo-api
readonly STAGE=dev

aws lambda get-function --function-name "$FN" >/dev/null 2>&1 \
  || "$(dirname "$0")/../06-lambda/demo.sh"
fn_arn="arn:aws:lambda:$AWS_REGION:$ACCOUNT_ID:function:$FN"

step "Tạo REST API $API_NAME"
api_id=$(aws apigateway get-rest-apis --query "items[?name=='$API_NAME'].id | [0]" --output text)
if [[ "$api_id" == "None" ]]; then
  api_id=$(aws apigateway create-rest-api --name "$API_NAME" --query id --output text)
fi
root_id=$(aws apigateway get-resources --rest-api-id "$api_id" --query "items[?path=='/'].id" --output text)
echo "api id: $api_id"

step "Tạo resource /hello + method GET + integration AWS_PROXY tới Lambda"
res_id=$(aws apigateway get-resources --rest-api-id "$api_id" --query "items[?path=='/hello'].id | [0]" --output text)
if [[ "$res_id" == "None" ]]; then
  res_id=$(aws apigateway create-resource --rest-api-id "$api_id" --parent-id "$root_id" \
    --path-part hello --query id --output text)
fi
quiet aws apigateway put-method --rest-api-id "$api_id" --resource-id "$res_id" \
  --http-method GET --authorization-type NONE
aws apigateway put-integration --rest-api-id "$api_id" --resource-id "$res_id" --http-method GET \
  --type AWS_PROXY --integration-http-method POST \
  --uri "arn:aws:apigateway:$AWS_REGION:lambda:path/2015-03-31/functions/$fn_arn/invocations" >/dev/null

step "Cho phép API Gateway gọi Lambda (resource-based policy)"
quiet aws lambda add-permission --function-name "$FN" --statement-id "apigw-$api_id" \
  --action lambda:InvokeFunction --principal apigateway.amazonaws.com \
  --source-arn "arn:aws:execute-api:$AWS_REGION:$ACCOUNT_ID:$api_id/*/GET/hello"

step "Deploy lên stage $STAGE"
aws apigateway create-deployment --rest-api-id "$api_id" --stage-name "$STAGE" >/dev/null

url="http://$api_id.execute-api.localhost.localstack.cloud:4566/$STAGE/hello?name=Fontete"
step "Gọi bằng curl: $url"
curl -sf "$url" | jq .
ok "API Gateway xong"
