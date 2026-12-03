#!/usr/bin/env bash
# Deploy stack.yaml, show its outputs and the resources it created.
source "$(dirname "$0")/../lib/common.sh"

readonly STACK=demo-stack
here=$(cd "$(dirname "$0")" && pwd)

step "Deploy stack $STACK (Stage=dev)"
aws cloudformation deploy --stack-name "$STACK" --template-file "$here/stack.yaml" \
  --parameter-overrides Stage=dev --no-fail-on-empty-changeset

step "Outputs"
aws cloudformation describe-stacks --stack-name "$STACK" \
  --query 'Stacks[0].Outputs[].{key:OutputKey,value:OutputValue}' --output table

step "Resource trong stack"
aws cloudformation list-stack-resources --stack-name "$STACK" \
  --query 'StackResourceSummaries[].{logical:LogicalResourceId,type:ResourceType,status:ResourceStatus}' \
  --output table
ok "CloudFormation xong. Sửa stack.yaml rồi chạy lại để thấy update; ./cleanup.sh để xoá cả stack"
