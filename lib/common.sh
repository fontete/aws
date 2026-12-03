#!/usr/bin/env bash
# Shared helpers for every demo script. Source it, don't run it:
#   source "$(dirname "$0")/../lib/common.sh"
set -euo pipefail

# Profile created by `lstk setup aws`: points the AWS CLI at LocalStack.
export AWS_PROFILE="${AWS_PROFILE:-localstack}"
export AWS_REGION="${AWS_REGION:-us-east-1}"
export AWS_PAGER=""

readonly LOCALSTACK_URL="${LOCALSTACK_URL:-http://localhost.localstack.cloud:4566}"
# LocalStack's fixed fake account id.
readonly ACCOUNT_ID="000000000000"

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { printf '\033[1;32m✔ %s\033[0m\n' "$*"; }
fail() { printf '\033[1;31m✘ %s\033[0m\n' "$*" >&2; exit 1; }

# Abort early with a clear message when LocalStack is not reachable.
require_localstack() {
  command -v aws >/dev/null || fail "aws CLI chưa cài: brew install awscli"
  curl -sf -m 3 "$LOCALSTACK_URL/_localstack/health" >/dev/null \
    || fail "LocalStack không chạy ở $LOCALSTACK_URL. Chạy: lstk start"
}

# Run a command and ignore "already exists / not found" style failures,
# so demo and cleanup scripts can be re-run safely.
quiet() { "$@" >/dev/null 2>&1 || true; }

require_localstack
