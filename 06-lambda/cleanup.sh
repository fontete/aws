#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws lambda delete-function --function-name demo-hello
# Lambda creates this log group itself on first invoke; it outlives the function.
quiet aws logs delete-log-group --log-group-name /aws/lambda/demo-hello
quiet aws iam detach-role-policy --role-name demo-hello-role \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
quiet aws iam delete-role --role-name demo-hello-role
ok "Đã xoá function demo-hello và role"
