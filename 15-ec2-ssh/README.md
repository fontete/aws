# 15 · EC2 & SSH

EC2 là máy ảo: bạn chọn image (AMI), cấu hình (instance type), mạng (VPC/subnet) và tường lửa (security group), rồi đăng nhập vào để làm việc.

## Khái niệm chính

| Khái niệm | Là gì |
|---|---|
| **AMI** | Ảnh đĩa để khởi tạo máy: Amazon Linux, Ubuntu... Lấy AMI mới nhất qua SSM public parameter, đừng hardcode ID (mỗi region một ID). |
| **Instance type** | Cấu hình CPU/RAM: `t3.micro` (free tier), `m7i.large`... |
| **Key pair** | Cặp khoá SSH. AWS giữ public key, bạn giữ file `.pem` (chỉ tải về được **một lần**). |
| **Security group** | Firewall theo instance, mặc định chặn hết chiều vào. Mở port 22 **chỉ cho IP của bạn** (`/32`), không bao giờ `0.0.0.0/0`. |
| **Instance profile** | Cách gắn IAM role vào EC2, để code trên máy gọi AWS mà không cần access key. |
| **Public IP** | Chỉ có khi subnet public + `--associate-public-ip-address`. IP đổi mỗi lần stop/start; cần cố định thì dùng Elastic IP. |

## Ba cách vào máy

| Cách | Cần mở port 22? | Cần file key? | Khi nào dùng |
|---|---|---|---|
| **SSH + key pair** | Có | Có | Cách truyền thống, dễ hiểu nhất |
| **SSM Session Manager** | Không | Không | **Khuyên dùng**: máy private vẫn vào được, quyền theo IAM, có audit log |
| **EC2 Instance Connect** | Có | Không (key tạm 60s) | Vào nhanh, không muốn quản lý file key |

User mặc định theo AMI: Amazon Linux `ec2-user`, Ubuntu `ubuntu`, Debian `admin`.

## LocalStack lưu ý

- Mặc định EC2 trên LocalStack chỉ **giả lập API**: `run-instances` trả về instance ID nhưng không có máy thật để SSH. Bạn vẫn tập được trọn bộ lệnh.
- LocalStack có chế độ chạy instance bằng container Docker (`EC2_VM_MANAGER=docker`), khi đó SSH được thật. Kiểm tra tài liệu LocalStack xem gói bạn dùng có hỗ trợ không.
- `demo.sh` / `cleanup.sh` chỉ chạy trên LocalStack. Lên AWS thật: làm theo phần "AWS THẬT" trong [cli.txt](cli.txt) với profile riêng.

## Lệnh CLI

Từng lệnh, chạy lần lượt: [cli.txt](cli.txt). Chạy thử: `./demo.sh`, dọn dẹp: `./cleanup.sh`.
