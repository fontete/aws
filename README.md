# AWS playground (LocalStack)

Học AWS bằng cách chạy thật trên máy: mỗi thư mục là một service, có **README giải thích** + `demo.sh` chạy được + `cleanup.sh` dọn dẹp.
Mọi lệnh đi vào **LocalStack** (AWS giả lập ở `localhost:4566`), không tốn tiền và không đụng tài khoản AWS thật.

## Bắt đầu nhanh

```bash
# 1. Setup một lần, làm theo từng bước:
open 00-setup/README.md

# 2. Kiểm tra môi trường
./00-setup/check.sh

# 3. Chạy từng bài: gõ tay từng lệnh trong NN-<service>/cli.txt, hoặc chạy script
./02-s3/demo.sh
./02-s3/cleanup.sh

# hoặc chạy tất cả rồi dọn sạch
./scripts/run-all.sh
./scripts/cleanup-all.sh
```

Xem resource vừa tạo trên web: <https://app.localstack.cloud> → Resource Browser (region `us-east-1`).

## Lộ trình

| # | Thư mục | Service | Học được gì |
|---|---|---|---|
| 00 | [00-setup](00-setup) | lstk, AWS CLI | Cài đặt, profile, xử lý sự cố |
| 01 | [01-iam](01-iam) | IAM | Role, policy, trust policy, least privilege |
| 02 | [02-s3](02-s3) | S3 | Bucket, versioning, presigned URL |
| 03 | [03-dynamodb](03-dynamodb) | DynamoDB | PK/SK, single-table design, Query, update có điều kiện |
| 04 | [04-sqs](04-sqs) | SQS | Queue, visibility timeout, DLQ, idempotency |
| 05 | [05-sns](05-sns) | SNS | Pub/sub, fan-out sang SQS, filter policy |
| 06 | [06-lambda](06-lambda) | Lambda | Đóng gói, execution role, invoke |
| 07 | [07-api-gateway](07-api-gateway) | API Gateway | REST API → Lambda proxy, stage, URL |
| 08 | [08-eventbridge](08-eventbridge) | EventBridge | Custom bus, rule lọc theo nội dung |
| 09 | [09-secrets-ssm](09-secrets-ssm) | Secrets Manager, SSM | Cấu hình và bí mật, khi nào dùng cái nào |
| 10 | [10-cloudwatch-logs](10-cloudwatch-logs) | CloudWatch | Log có cấu trúc, metric, alarm |
| 11 | [11-step-functions](11-step-functions) | Step Functions | State machine, Choice, retry/catch |
| 12 | [12-cloudformation](12-cloudformation) | CloudFormation | Infrastructure as Code, stack |
| 13 | [13-terraform](13-terraform) | Terraform | Dựng lại bài 01–11 bằng `.tf`, plan/apply/destroy, chạy được cả trên AWS thật |
| 14 | [14-crm-erp-scenario](14-crm-erp-scenario) | Kết hợp nhiều service | Kịch bản CRM-ERP: đặt hàng → giữ kho → xác nhận → cập nhật khách ([KICH-BAN.txt](14-crm-erp-scenario/KICH-BAN.txt)) |
| 15 | [15-ec2-ssh](15-ec2-ssh) | EC2 | Key pair, security group, SSH / SSM Session Manager / Instance Connect, kèm lệnh cho AWS thật |

Bài 07 dùng function của bài 06. Bài 13 cần cài `terraform` (nếu chưa có thì script tự bỏ qua). Các bài khác chạy độc lập.

## Bản đồ các service phổ biến

Một ứng dụng web điển hình trên AWS:

```
           Route 53 (DNS)
                │
           CloudFront (CDN) ──────────────▶ S3 (web tĩnh, ảnh)
                │
        ┌───────┴────────┐
 API Gateway         ALB (load balancer)
     │                    │
  Lambda            ECS Fargate / EC2  (trong VPC)
     │                    │
     ├──▶ DynamoDB        ├──▶ RDS / Aurora (SQL)
     ├──▶ SQS / SNS / EventBridge ──▶ Lambda xử lý nền
     └──▶ Secrets Manager, SSM       ElastiCache (Redis)

 Xuyên suốt: IAM (quyền) · CloudWatch (log/metric) · CloudTrail (audit) · KMS (mã hoá)
```

### Compute: chạy code ở đâu

| Service | Là gì | Chọn khi |
|---|---|---|
| **EC2** | Máy ảo, toàn quyền OS | Cần kiểm soát hoàn toàn, phần mềm đặc thù, tải ổn định lâu dài |
| **Lambda** | Hàm chạy theo sự kiện, không server | Tải không đều, xử lý sự kiện, API nhẹ (≤ 15 phút) |
| **ECS / Fargate** | Chạy container; Fargate không cần quản lý máy | Ứng dụng đã đóng gói Docker, chạy lâu |
| **EKS** | Kubernetes được quản lý | Team đã dùng Kubernetes, cần hệ sinh thái K8s |
| **App Runner / Elastic Beanstalk** | PaaS: đưa code/container lên là chạy | Muốn đơn giản tối đa |

### Storage & Database

| Service | Là gì | Chọn khi |
|---|---|---|
| **S3** | Object storage | File, ảnh, backup, data lake |
| **EBS / EFS** | Ổ đĩa gắn EC2 / filesystem chia sẻ (NFS) | Ứng dụng cần đĩa thật |
| **RDS / Aurora** | PostgreSQL, MySQL... được quản lý | Dữ liệu quan hệ, cần JOIN, transaction |
| **DynamoDB** | NoSQL key-value | Truy vấn theo khoá, quy mô lớn, độ trễ thấp |
| **ElastiCache** | Redis / Memcached | Cache, session, rate limit |
| **OpenSearch** | Elasticsearch được quản lý | Tìm kiếm full-text, phân tích log |

### Kết nối & tích hợp

| Service | Là gì |
|---|---|
| **SQS** | Hàng đợi, 1 message → 1 consumer |
| **SNS** | Pub/sub, 1 message → nhiều subscriber |
| **EventBridge** | Bus sự kiện, định tuyến theo nội dung, lịch chạy |
| **Step Functions** | Điều phối workflow nhiều bước |
| **Kinesis** | Stream dữ liệu thời gian thực khối lượng lớn |
| **API Gateway** | Cửa trước HTTP/WebSocket cho backend |

### Mạng

| Service | Là gì |
|---|---|
| **VPC** | Mạng riêng ảo: subnet public/private, route table, security group (firewall theo instance) |
| **ALB / NLB** | Load balancer tầng 7 (HTTP) / tầng 4 (TCP) |
| **Route 53** | DNS, health check, định tuyến theo vùng |
| **CloudFront** | CDN, cache nội dung gần người dùng, HTTPS |

### Bảo mật & vận hành

| Service | Là gì |
|---|---|
| **IAM** | Ai được làm gì |
| **Cognito** | Đăng ký/đăng nhập người dùng cuối, phát JWT |
| **KMS** | Quản lý khoá mã hoá |
| **Secrets Manager / SSM** | Bí mật và cấu hình |
| **CloudWatch** | Log, metric, alarm |
| **CloudTrail** | Nhật ký mọi lời gọi API, phục vụ audit |
| **WAF / Shield** | Tường lửa ứng dụng web / chống DDoS |

## Cấu trúc repo

```
lib/common.sh        helper dùng chung: profile localstack, kiểm tra LocalStack đang chạy
00-setup/            hướng dẫn cài đặt + check.sh
NN-<service>/        README.md (giải thích) · cli.txt (lệnh CLI từng dòng) · demo.sh · cleanup.sh
scripts/             run-all.sh, cleanup-all.sh
```

## An toàn

- Script luôn dùng `AWS_PROFILE=localstack` và `check.sh` kiểm tra account là `000000000000` (LocalStack).
  Nếu bạn đặt `AWS_PROFILE` trỏ tới tài khoản thật thì script sẽ chạy vào đó. **Đừng làm vậy.**
- Không commit auth token hay credential. `.env` đã được `.gitignore`.
