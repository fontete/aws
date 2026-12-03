#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
cd "$(dirname "$0")"

if ! command -v terraform >/dev/null || [[ ! -d .terraform ]]; then
  ok "13-terraform: không có gì để xoá"
  exit 0
fi
terraform destroy -input=false -auto-approve >/dev/null
ok "Đã terraform destroy toàn bộ resource tf-dev-*"
