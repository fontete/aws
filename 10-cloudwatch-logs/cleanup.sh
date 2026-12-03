#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
quiet aws logs delete-log-group --log-group-name /demo/app
quiet aws cloudwatch delete-alarms --alarm-names demo-orders-failed
ok "Đã xoá log group /demo/app và alarm"
