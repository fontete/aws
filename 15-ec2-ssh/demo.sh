#!/usr/bin/env bash
# Key pair + security group (port 22 from my IP only) + one tagged instance.
# On LocalStack the instance is an API mock unless EC2 runs in Docker mode.
source "$(dirname "$0")/../lib/common.sh"

readonly KEY=demo-ec2-key
readonly SG_NAME=demo-ec2-ssh-sg
readonly TAG=demo-ec2-ssh
readonly SSH_TIMEOUT_SECONDS=5
here=$(cd "$(dirname "$0")" && pwd)
readonly KEY_FILE="$here/$KEY.pem"

step "Key pair $KEY (private key lưu ở $KEY_FILE, đã .gitignore)"
if ! aws ec2 describe-key-pairs --key-names "$KEY" >/dev/null 2>&1; then
  rm -f "$KEY_FILE"
  aws ec2 create-key-pair --key-name "$KEY" --query KeyMaterial --output text > "$KEY_FILE"
  chmod 400 "$KEY_FILE"
fi

step "Security group $SG_NAME: chỉ mở port 22 cho IP của bạn"
vpc_id=$(aws ec2 describe-vpcs --filters Name=is-default,Values=true --query 'Vpcs[0].VpcId' --output text)
sg_id=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=$SG_NAME" \
  --query 'SecurityGroups[0].GroupId' --output text)
if [[ "$sg_id" == "None" ]]; then
  sg_id=$(aws ec2 create-security-group --group-name "$SG_NAME" --description "ssh from my ip" \
    --vpc-id "$vpc_id" --query GroupId --output text)
fi
my_ip=$(curl -sf -m 5 https://checkip.amazonaws.com || echo 127.0.0.1)
quiet aws ec2 authorize-security-group-ingress --group-id "$sg_id" --protocol tcp --port 22 --cidr "$my_ip/32"
aws ec2 describe-security-groups --group-ids "$sg_id" \
  --query 'SecurityGroups[0].IpPermissions[].{port:FromPort,cidr:IpRanges[0].CidrIp}' --output table

step "Tạo instance (tag Name=$TAG)"
instance_id=$(aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=$TAG" Name=instance-state-name,Values=pending,running \
  --query 'Reservations[0].Instances[0].InstanceId' --output text)
if [[ "$instance_id" == "None" ]]; then
  ami_id=$(aws ec2 describe-images --query 'Images[0].ImageId' --output text)
  instance_id=$(aws ec2 run-instances --image-id "$ami_id" --instance-type t3.micro \
    --key-name "$KEY" --security-group-ids "$sg_id" \
    --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$TAG}]" \
    --query 'Instances[0].InstanceId' --output text)
fi
aws ec2 wait instance-running --instance-ids "$instance_id"
aws ec2 describe-instances --instance-ids "$instance_id" \
  --query 'Reservations[0].Instances[0].{id:InstanceId,state:State.Name,ip:PublicIpAddress,ami:ImageId}' \
  --output table

step "Thử SSH"
ip=$(aws ec2 describe-instances --instance-ids "$instance_id" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
cmd="ssh -i $KEY_FILE ec2-user@$ip"
if [[ "$ip" != "None" ]] && nc -z -G "$SSH_TIMEOUT_SECONDS" "$ip" 22 2>/dev/null; then
  ok "Port 22 mở. Đăng nhập: $cmd"
else
  echo "  Không có máy thật phía sau (EC2 LocalStack đang ở chế độ giả lập API)."
  echo "  Trên AWS thật lệnh sẽ là: $cmd"
fi
ok "EC2 xong. Dọn dẹp: ./15-ec2-ssh/cleanup.sh"
