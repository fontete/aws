#!/usr/bin/env bash
# Bucket lifecycle: create, upload, list, versioning, presigned URL download.
source "$(dirname "$0")/../lib/common.sh"

readonly BUCKET=demo-bucket
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

step "Tạo bucket $BUCKET"
quiet aws s3 mb "s3://$BUCKET"

step "Bật versioning"
aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled

step "Upload 2 phiên bản của cùng một key"
echo "v1" > "$tmp/hello.txt"; aws s3 cp "$tmp/hello.txt" "s3://$BUCKET/docs/hello.txt" --quiet
echo "v2" > "$tmp/hello.txt"; aws s3 cp "$tmp/hello.txt" "s3://$BUCKET/docs/hello.txt" --quiet
aws s3api list-object-versions --bucket "$BUCKET" --prefix docs/ \
  --query 'Versions[].{key:Key,latest:IsLatest,id:VersionId}' --output table

step "Tạo presigned URL (60s) và tải bằng curl, không cần credential"
url=$(aws s3 presign "s3://$BUCKET/docs/hello.txt" --expires-in 60)
echo "$url" | cut -c1-90; echo "…"
[[ "$(curl -sf "$url")" == "v2" ]] && ok "Tải được nội dung mới nhất: v2"
