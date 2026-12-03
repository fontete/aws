#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws iam delete-role-policy --role-name demo-lambda-role --policy-name s3-read
quiet aws iam delete-role --role-name demo-lambda-role
ok "Đã xoá role demo-lambda-role"
