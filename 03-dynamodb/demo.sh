#!/usr/bin/env bash
# Single-table design: one user and their orders under the same partition key.
source "$(dirname "$0")/../lib/common.sh"

readonly TABLE=demo-shop

step "Tạo bảng $TABLE (pk + sk, on-demand)"
if ! aws dynamodb describe-table --table-name "$TABLE" >/dev/null 2>&1; then
  aws dynamodb create-table --table-name "$TABLE" \
    --attribute-definitions AttributeName=pk,AttributeType=S AttributeName=sk,AttributeType=S \
    --key-schema AttributeName=pk,KeyType=HASH AttributeName=sk,KeyType=RANGE \
    --billing-mode PAY_PER_REQUEST >/dev/null
  aws dynamodb wait table-exists --table-name "$TABLE"
fi

step "Ghi 1 user + 2 đơn hàng"
put() { aws dynamodb put-item --table-name "$TABLE" --item "$1"; }
put '{"pk":{"S":"USER#42"},"sk":{"S":"PROFILE"},"name":{"S":"An"}}'
put '{"pk":{"S":"USER#42"},"sk":{"S":"ORDER#2026-12-01#A1"},"total":{"N":"120000"}}'
put '{"pk":{"S":"USER#42"},"sk":{"S":"ORDER#2026-12-03#A2"},"total":{"N":"75000"}}'

step "Query: mọi đơn hàng của USER#42 (begins_with ORDER#)"
aws dynamodb query --table-name "$TABLE" \
  --key-condition-expression 'pk = :p AND begins_with(sk, :o)' \
  --expression-attribute-values '{":p":{"S":"USER#42"},":o":{"S":"ORDER#"}}' \
  --query 'Items[].{order:sk.S,total:total.N}' --output table

step "Update có điều kiện: chỉ đổi tên nếu item tồn tại"
aws dynamodb update-item --table-name "$TABLE" \
  --key '{"pk":{"S":"USER#42"},"sk":{"S":"PROFILE"}}' \
  --update-expression 'SET #n = :n' --condition-expression 'attribute_exists(pk)' \
  --expression-attribute-names '{"#n":"name"}' --expression-attribute-values '{":n":{"S":"An Nguyen"}}' \
  --return-values UPDATED_NEW --query 'Attributes.name.S' --output text
ok "DynamoDB xong"
