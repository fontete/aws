#!/usr/bin/env bash
# Hierarchical config in SSM and a JSON secret in Secrets Manager. Values are fake.
source "$(dirname "$0")/../lib/common.sh"

readonly PREFIX=/demo/dev
readonly SECRET=demo/dev/payment

step "SSM: ghi cây cấu hình $PREFIX"
aws ssm put-parameter --name "$PREFIX/db/host" --value db.local --type String --overwrite >/dev/null
aws ssm put-parameter --name "$PREFIX/db/port" --value 5432 --type String --overwrite >/dev/null
aws ssm put-parameter --name "$PREFIX/db/password" --value "fake-$(date +%s)" --type SecureString --overwrite >/dev/null

step "SSM: đọc cả cây (không giải mã SecureString)"
aws ssm get-parameters-by-path --path "$PREFIX" --recursive \
  --query 'Parameters[].{name:Name,type:Type,value:Value}' --output table

step "Secrets Manager: tạo / cập nhật secret JSON"
payload='{"provider":"fake-pay","api_key":"test_123"}'
if aws secretsmanager describe-secret --secret-id "$SECRET" >/dev/null 2>&1; then
  aws secretsmanager put-secret-value --secret-id "$SECRET" --secret-string "$payload" >/dev/null
else
  aws secretsmanager create-secret --name "$SECRET" --secret-string "$payload" >/dev/null
fi

step "Đọc một trường trong secret"
aws secretsmanager get-secret-value --secret-id "$SECRET" --query SecretString --output text | jq -r .provider
ok "Secrets & SSM xong"
