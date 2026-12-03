#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws dynamodb delete-table --table-name demo-shop
ok "Đã xoá bảng demo-shop"
