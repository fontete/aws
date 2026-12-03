#!/usr/bin/env bash
# Run every lesson's demo.sh in order and report which ones failed.
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)

"$root/00-setup/check.sh" || exit 1

failed=()
for demo in "$root"/[0-9][0-9]-*/demo.sh; do
  lesson=$(basename "$(dirname "$demo")")
  printf '\n\033[1;35m################ %s ################\033[0m\n' "$lesson"
  "$demo" || failed+=("$lesson")
done

echo
if ((${#failed[@]})); then
  printf '\033[1;31mLỗi: %s\033[0m\n' "${failed[*]}"; exit 1
fi
printf '\033[1;32mTất cả demo chạy thành công.\033[0m\n'
