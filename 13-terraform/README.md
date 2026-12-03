# 13 · Terraform trên LocalStack

Các bài 01–12 tạo resource bằng từng lệnh CLI để *hiểu* service. Bài này dựng **lại toàn bộ** bằng Terraform:
một lệnh `apply` tạo hết, một lệnh `destroy` xoá hết, và cùng bộ file `.tf` có thể đẩy lên AWS thật.

## Terraform là gì (30 giây)

| Khái niệm | Giải thích |
|---|---|
| **Provider** | Plugin nói chuyện với một nền tảng (`hashicorp/aws`). |
| **Resource** | Một thứ cần tồn tại: `aws_s3_bucket`, `aws_lambda_function`... |
| **Data source** | Đọc/tính dữ liệu, không tạo gì: `aws_iam_policy_document`, `archive_file`. |
| **Variable / Output** | Đầu vào (`stage`, `region`) / giá trị in ra sau khi apply (URL, ARN). |
| **State** | File `terraform.tfstate` ghi resource nào đã tạo. Làm nhóm thì để state trên S3 + khoá bằng DynamoDB. |
| **Plan → Apply** | `plan` cho xem sẽ thêm/sửa/xoá gì; `apply` thực hiện. Luôn đọc plan trước khi apply lên môi trường thật. |

So với CloudFormation (bài 12): Terraform đa nền tảng, có `plan` rõ ràng, cộng đồng module lớn; đổi lại phải tự quản lý state.

## Cài đặt

```bash
# Cách 1: Terraform chính thức (cần Xcode Command Line Tools mới)
xcode-select --install            # hoặc cập nhật Xcode qua App Store
brew tap hashicorp/tap
brew install hashicorp/tap/terraform

# Cách 2: OpenTofu, fork mã nguồn mở tương thích, có binary sẵn
brew install opentofu             # dùng lệnh `tofu` thay `terraform`
```

## Hai cách trỏ Terraform vào LocalStack

**Cách A: file override (repo này dùng cách này).**
`providers.tf` là provider AWS bình thường. `localstack_override.tf` ghi đè thêm `endpoints`, credential giả và tắt các bước kiểm tra tài khoản.
Terraform tự gộp mọi file `*_override.tf`. Muốn deploy lên AWS thật: xoá (hoặc đổi tên) file override và dùng profile AWS thật.

```bash
terraform init
terraform plan
terraform apply
```

**Cách B: `lstk terraform`.** Không cần file override, `lstk` tự chèn cấu hình endpoint khi chạy:

```bash
mv localstack_override.tf localstack_override.tf.off   # tránh cấu hình hai lần
lstk terraform init
lstk terraform apply
```

**Chọn một cách cho mỗi state, đừng đổi qua lại.** Hai cách cấu hình provider hơi khác nhau
(ví dụ cách lấy account id), nên dùng `lstk terraform` trên state đã tạo bằng cách A sẽ báo
`Unexpected Identity Change`. Muốn đổi cách: `terraform destroy` trước, rồi apply lại bằng cách kia.

## Resource được tạo

Tất cả mang tên `tf-dev-*` để không đụng các demo CLI.

| File | Tương ứng bài | Resource |
|---|---|---|
| `storage.tf` | 02, 03 | S3 bucket (versioning, chặn public, lifecycle), bảng DynamoDB (PK/SK, TTL) |
| `messaging.tf` | 04, 05, 08 | SQS + DLQ, SNS → 2 queue (1 có filter), EventBridge bus + rule → SQS |
| `compute.tf` | 01, 06, 07 | IAM role least-privilege, Lambda (code lấy từ `06-lambda/src`), REST API `GET /hello` |
| `config.tf` | 09, 10, 11 | SSM parameter, khung secret, log group + metric filter + alarm → SNS, Step Functions |

## Chạy

```bash
./demo.sh          # init + apply + in outputs + smoke-test.sh
./smoke-test.sh    # chỉ kiểm tra lại: gọi API, publish SNS, bắn event, chạy state machine
./cleanup.sh       # terraform destroy
```

Thử thay đổi: đổi `big_order_threshold` rồi xem plan:

```bash
terraform plan -var big_order_threshold=500000
terraform workspace new staging            # state riêng cho môi trường thứ hai
terraform apply -var stage=staging          # dựng bộ tf-staging-*, không đụng tf-dev-*
```

## Ghi chú

- **Secret:** Terraform chỉ tạo *khung* secret. Giá trị thật đặt ngoài code (`aws secretsmanager put-secret-value`) để không nằm trong state và git.
  State của Terraform chứa mọi thuộc tính dạng **plain text**, nên không commit `terraform.tfstate` (đã `.gitignore`).
- **`force_destroy = true` và `recovery_window_in_days = 0`:** giúp `destroy` xoá sạch khi học. Ở production phải bỏ đi.
- **`.terraform.lock.hcl`:** nên commit file này để cả nhóm dùng cùng version provider.

## Lệnh CLI

Từng lệnh, chạy lần lượt từng dòng: [cli.txt](cli.txt).
