#!/usr/bin/env bash
# Create a role that Lambda can assume, with an inline policy allowing S3 reads.
source "$(dirname "$0")/../lib/common.sh"

readonly ROLE=demo-lambda-role

step "Tạo role $ROLE (trust: lambda.amazonaws.com)"
quiet aws iam create-role --role-name "$ROLE" --assume-role-policy-document '{
  "Version": "2012-10-17",
  "Statement": [{"Effect": "Allow", "Principal": {"Service": "lambda.amazonaws.com"}, "Action": "sts:AssumeRole"}]
}'

step "Gắn inline policy: chỉ đọc bucket demo-bucket"
aws iam put-role-policy --role-name "$ROLE" --policy-name s3-read --policy-document '{
  "Version": "2012-10-17",
  "Statement": [{"Effect": "Allow", "Action": ["s3:GetObject", "s3:ListBucket"],
                 "Resource": ["arn:aws:s3:::demo-bucket", "arn:aws:s3:::demo-bucket/*"]}]
}'

step "Xem lại"
aws iam get-role --role-name "$ROLE" --query 'Role.Arn' --output text
aws iam list-role-policies --role-name "$ROLE" --query 'PolicyNames' --output text
ok "IAM xong"
