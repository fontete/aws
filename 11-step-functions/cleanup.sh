#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws stepfunctions delete-state-machine \
  --state-machine-arn "arn:aws:states:$AWS_REGION:$ACCOUNT_ID:stateMachine:demo-order-approval"
quiet aws iam delete-role --role-name demo-sfn-role
ok "Đã xoá state machine demo-order-approval và role"
