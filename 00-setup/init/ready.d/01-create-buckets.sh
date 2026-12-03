#!/usr/bin/env bash
# LocalStack init hook: runs inside the container once the emulator is ready,
# on every start. Creates the buckets the lessons expect, so they survive
# `lstk stop/start` even though LocalStack keeps no state by default.
# Add more bucket names to BUCKETS as needed.
set -euo pipefail

readonly BUCKETS=(demo-bucket test)

for bucket in "${BUCKETS[@]}"; do
  if awslocal s3api head-bucket --bucket "$bucket" >/dev/null 2>&1; then
    echo "init: bucket $bucket đã có"
  else
    awslocal s3 mb "s3://$bucket"
  fi
done
