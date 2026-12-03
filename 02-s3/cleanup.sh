#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
readonly BUCKET=demo-bucket

# A versioned bucket keeps old versions; delete each one before removing the bucket.
versions=$(aws s3api list-object-versions --bucket "$BUCKET" \
  --query '{Objects: [Versions, DeleteMarkers][][].{Key: Key, VersionId: VersionId}}' \
  --output json 2>/dev/null || echo '{"Objects":null}')
if [[ "$(jq '.Objects | length' <<<"$versions")" -gt 0 ]]; then
  aws s3api delete-objects --bucket "$BUCKET" --delete "$versions" >/dev/null
fi
quiet aws s3 rb "s3://$BUCKET" --force
ok "Đã xoá bucket $BUCKET"
