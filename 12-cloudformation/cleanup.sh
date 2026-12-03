#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
# A versioned bucket must be empty before CloudFormation can delete it.
quiet aws s3 rm s3://demo-cfn-uploads-dev --recursive
quiet aws cloudformation delete-stack --stack-name demo-stack
quiet aws cloudformation wait stack-delete-complete --stack-name demo-stack
ok "Đã xoá stack demo-stack (kèm bucket, bảng, queue)"
