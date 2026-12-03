#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws ssm delete-parameters --names /demo/dev/db/host /demo/dev/db/port /demo/dev/db/password
quiet aws secretsmanager delete-secret --secret-id demo/dev/payment --force-delete-without-recovery
ok "Đã xoá tham số /demo/dev/* và secret demo/dev/payment"
