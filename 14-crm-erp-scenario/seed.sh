#!/usr/bin/env bash
# Reset sample data: 2 products in the ERP warehouse, 1 customer in the CRM.
source "$(dirname "$0")/../lib/common.sh"
source "$(dirname "$0")/names.sh"

put() { aws dynamodb put-item --table-name "$1" --item "$2"; }
put "$T_INVENTORY" '{"sku":{"S":"SKU-001"},"name":{"S":"Bàn phím cơ"},"price":{"N":"500000"},"stock":{"N":"10"}}'
put "$T_INVENTORY" '{"sku":{"S":"SKU-002"},"name":{"S":"Chuột không dây"},"price":{"N":"250000"},"stock":{"N":"1"}}'
put "$T_CUSTOMERS" '{"customer_id":{"S":"C001"},"name":{"S":"Công ty ABC"},"order_count":{"N":"0"},"total_spent":{"N":"0"}}'
echo "  kho: SKU-001 Bàn phím cơ 500.000đ ×10 · SKU-002 Chuột không dây 250.000đ ×1"
echo "  khách: C001 Công ty ABC"
