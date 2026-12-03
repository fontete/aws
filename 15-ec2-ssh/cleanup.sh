#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"
here=$(cd "$(dirname "$0")" && pwd)

ids=$(aws ec2 describe-instances --filters Name=tag:Name,Values=demo-ec2-ssh \
  Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].InstanceId' --output text 2>/dev/null || true)
if [[ -n "$ids" ]]; then
  # shellcheck disable=SC2086 # word splitting turns the id list into arguments
  quiet aws ec2 terminate-instances --instance-ids $ids
  # shellcheck disable=SC2086
  quiet aws ec2 wait instance-terminated --instance-ids $ids
fi
sg_id=$(aws ec2 describe-security-groups --filters Name=group-name,Values=demo-ec2-ssh-sg \
  --query 'SecurityGroups[0].GroupId' --output text 2>/dev/null || echo None)
[[ "$sg_id" != "None" ]] && quiet aws ec2 delete-security-group --group-id "$sg_id"
quiet aws ec2 delete-key-pair --key-name demo-ec2-key
rm -f "$here/demo-ec2-key.pem"
ok "Đã xoá instance demo-ec2-ssh, security group, key pair"
