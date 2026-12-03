#!/usr/bin/env bash
# Play the scenario from KICH-BAN.txt end to end and check every expected result.
source "$(dirname "$0")/../lib/common.sh"
here=$(cd "$(dirname "$0")" && pwd)
source "$here/names.sh"

readonly POLL_SECONDS=60
base=$(api_url)
failures=0

expect() { # expect <description> <actual> <expected>
  if [[ "$2" == "$3" ]]; then ok "$1: $2"
  else printf '\033[1;31m✘ %s: được "%s", mong đợi "%s"\033[0m\n' "$1" "$2" "$3"; failures=$((failures + 1)); fi
}
stock() { aws dynamodb get-item --table-name "$T_INVENTORY" --key "{\"sku\":{\"S\":\"$1\"}}" --query Item.stock.N --output text; }
customer() { aws dynamodb get-item --table-name "$T_CUSTOMERS" --key '{"customer_id":{"S":"C001"}}' \
  --query "Item.[order_count.N,total_spent.N]" --output text | tr '\t' '/'; }
place_order() { curl -s -X POST "$base/orders" -H 'Content-Type: application/json' -d "$1"; }
wait_final() { # poll GET /orders/{id} until it leaves PENDING
  local status
  for _ in $(seq 1 "$POLL_SECONDS"); do
    status=$(curl -s "$base/orders/$1" | jq -r .status)
    [[ "$status" != "PENDING" ]] && { echo "$status"; return; }
    sleep 1
  done
  echo "PENDING (timeout ${POLL_SECONDS}s)"
}

step "Bước 0 · Reset dữ liệu mẫu"
"$here/seed.sh"

step "Bước 1 · Sales tạo đơn #1 cho C001: 2 × SKU-001"
resp=$(place_order '{"customer_id":"C001","items":[{"sku":"SKU-001","qty":2}]}')
echo "  API trả về: $resp"
order1=$(jq -r .order_id <<<"$resp")
expect "Đơn #1 tạo ra ở trạng thái" "$(jq -r .status <<<"$resp")" "PENDING"
expect "Tổng tiền do hệ thống tính" "$(jq -r .total <<<"$resp")" "1000000"

step "Bước 2-4 · ERP giữ kho → đơn xác nhận → CRM cập nhật (bất đồng bộ)"
expect "Trạng thái cuối đơn #1" "$(wait_final "$order1")" "CONFIRMED"
expect "Tồn kho SKU-001" "$(stock SKU-001)" "8"
sleep 2 # CRM is one more hop behind the status change
expect "CRM C001 số đơn/tổng chi" "$(customer)" "1/1000000"

step "Bước 5 · Đơn #2 vượt tồn kho: 5 × SKU-002 (kho chỉ còn 1)"
order2=$(place_order '{"customer_id":"C001","items":[{"sku":"SKU-002","qty":5}]}' | jq -r .order_id)
expect "Trạng thái cuối đơn #2" "$(wait_final "$order2")" "REJECTED"
expect "Lý do" "$(curl -s "$base/orders/$order2" | jq -r '.history[-1].note')" "hết hàng: SKU-002"
expect "Tồn kho SKU-002 không đổi" "$(stock SKU-002)" "1"
expect "CRM không tính đơn bị từ chối" "$(customer)" "1/1000000"

step "Bước 6 · Dữ liệu sai bị chặn ngay ở API"
code=$(curl -s -o /dev/null -w '%{http_code}' -X POST "$base/orders" \
  -d '{"customer_id":"C001","items":[{"sku":"SKU-999","qty":1}]}')
expect "Mã hàng không tồn tại → HTTP" "$code" "400"

step "Lịch sử trạng thái đơn #1 ($order1)"
curl -s "$base/orders/$order1" | jq -c '{order_id, status, total, history}'

echo
if ((failures)); then fail "$failures kiểm tra không đạt. Xem log: lstk logs | grep crm-erp"; fi
ok "Kịch bản chạy đúng toàn bộ"
