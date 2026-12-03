#!/usr/bin/env bash
# Package src/handler.py, create the function with its own role, invoke it.
source "$(dirname "$0")/../lib/common.sh"

readonly FN=demo-hello
readonly ROLE=demo-hello-role
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

step "Tạo execution role $ROLE"
quiet aws iam create-role --role-name "$ROLE" --assume-role-policy-document \
  '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
quiet aws iam attach-role-policy --role-name "$ROLE" \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole

step "Đóng gói code thành zip"
(cd "$here/src" && zip -qr "$tmp/function.zip" .)
ls -l "$tmp/function.zip" | awk '{print $5" bytes"}'

step "Tạo hoặc cập nhật function $FN"
if aws lambda get-function --function-name "$FN" >/dev/null 2>&1; then
  aws lambda update-function-code --function-name "$FN" --zip-file "fileb://$tmp/function.zip" >/dev/null
else
  aws lambda create-function --function-name "$FN" --runtime python3.12 --handler handler.handler \
    --zip-file "fileb://$tmp/function.zip" --role "arn:aws:iam::$ACCOUNT_ID:role/$ROLE" \
    --environment 'Variables={STAGE=local}' --timeout 10 >/dev/null
fi
aws lambda wait function-active-v2 --function-name "$FN"
aws lambda wait function-updated-v2 --function-name "$FN"

step "Invoke đồng bộ (lần đầu có thể chậm do kéo image runtime)"
aws lambda invoke --function-name "$FN" --cli-binary-format raw-in-base64-out \
  --payload '{"name":"An"}' "$tmp/out.json" --query StatusCode --output text
jq -r '.body | fromjson' "$tmp/out.json"
ok "Lambda xong"
