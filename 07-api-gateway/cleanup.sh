#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
for id in $(aws apigateway get-rest-apis --query "items[?name=='demo-api'].id" --output text); do
  quiet aws apigateway delete-rest-api --rest-api-id "$id"
done
ok "Đã xoá REST API demo-api (function demo-hello xoá bằng 06-lambda/cleanup.sh)"
