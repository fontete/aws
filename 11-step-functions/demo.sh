#!/usr/bin/env bash
# Run the order-approval state machine with a small and a big order.
source "$(dirname "$0")/../lib/common.sh"

readonly SM=demo-order-approval
readonly ROLE=demo-sfn-role
here=$(cd "$(dirname "$0")" && pwd)
sm_arn="arn:aws:states:$AWS_REGION:$ACCOUNT_ID:stateMachine:$SM"

step "Role cho Step Functions"
quiet aws iam create-role --role-name "$ROLE" --assume-role-policy-document \
  '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"states.amazonaws.com"},"Action":"sts:AssumeRole"}]}'

step "Tạo / cập nhật state machine $SM từ flow.asl.json"
if aws stepfunctions describe-state-machine --state-machine-arn "$sm_arn" >/dev/null 2>&1; then
  aws stepfunctions update-state-machine --state-machine-arn "$sm_arn" \
    --definition "file://$here/flow.asl.json" >/dev/null
else
  aws stepfunctions create-state-machine --name "$SM" --definition "file://$here/flow.asl.json" \
    --role-arn "arn:aws:iam::$ACCOUNT_ID:role/$ROLE" >/dev/null
fi

run() {
  local exec_arn status
  exec_arn=$(aws stepfunctions start-execution --state-machine-arn "$sm_arn" \
    --input "$1" --query executionArn --output text)
  for _ in $(seq 1 20); do
    status=$(aws stepfunctions describe-execution --execution-arn "$exec_arn" --query status --output text)
    [[ "$status" != "RUNNING" ]] && break
    sleep 0.5
  done
  printf '  input %-22s → %s  ' "$1" "$status"
  aws stepfunctions describe-execution --execution-arn "$exec_arn" --query output --output text
}

step "Chạy 2 lần"
run '{"order":"A1","total":200000}'
run '{"order":"A2","total":3000000}'
ok "Step Functions xong (xem đồ thị trên web UI: Step Functions → $SM)"
