#!/usr/bin/env bash
# Run every lesson's cleanup.sh in reverse order (API Gateway before Lambda, etc.).
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)

cleanups=("$root"/[0-9][0-9]-*/cleanup.sh)
for ((i = ${#cleanups[@]} - 1; i >= 0; i--)); do
  "${cleanups[$i]}"
done
