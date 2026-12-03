#!/usr/bin/env bash
# terraform init + apply against LocalStack, then smoke-test what was created.
source "$(dirname "$0")/../lib/common.sh"
cd "$(dirname "$0")"

if ! command -v terraform >/dev/null; then
  echo "⚠ BỎ QUA 13-terraform: chưa cài terraform (xem 13-terraform/README.md, mục Cài đặt)."
  exit 0
fi

step "terraform init"
terraform init -input=false -upgrade >/dev/null
ok "providers: $(terraform version -json | jq -r '.provider_selections | to_entries | map("\(.key | split("/")[-1])@\(.value)") | join(", ")')"

step "terraform apply (in kèm outputs ở cuối)"
terraform apply -input=false -auto-approve

step "Smoke test"
"./smoke-test.sh"
