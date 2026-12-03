#!/usr/bin/env bash
# Verify the toolchain and that the AWS CLI really talks to LocalStack.
source "$(dirname "$0")/../lib/common.sh"

step "Công cụ"
for bin in docker lstk aws jq; do
  if command -v "$bin" >/dev/null; then ok "$bin: $(command -v "$bin")"
  else echo "  thiếu $bin"; fi
done

step "LocalStack"
curl -s "$LOCALSTACK_URL/_localstack/info" | jq '{version, edition, is_license_activated}'

step "AWS CLI → profile $AWS_PROFILE"
identity=$(aws sts get-caller-identity --query Account --output text)
[[ "$identity" == "$ACCOUNT_ID" ]] \
  || fail "Account là $identity, không phải LocalStack ($ACCOUNT_ID). Đang gọi AWS thật?"
ok "Account $identity (LocalStack)"
