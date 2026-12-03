# 12 · CloudFormation & Infrastructure as Code

**Là gì:** mô tả hạ tầng bằng file (YAML/JSON), AWS tạo/sửa/xoá tài nguyên cho khớp với file. Một lần deploy = một **stack**.

Các bài 01–11 dùng CLI từng lệnh để *hiểu* service. Khi làm thật, hạ tầng nên nằm trong code để: review được qua PR, tạo lại y hệt cho dev/staging/prod, xoá sạch bằng một lệnh.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **Template** | `Parameters`, `Resources` (bắt buộc), `Outputs`. |
| **Stack** | Một lần triển khai template. Xoá stack → xoá mọi resource trong đó. |
| **Change set** | Xem trước sẽ thêm/sửa/xoá gì trước khi áp dụng. |
| **Intrinsic function** | `!Ref`, `!GetAtt`, `!Sub` để nối các resource với nhau. |
| **Drift** | Ai đó sửa tay trên console làm lệch khỏi template. |

## Chọn công cụ IaC nào

| Công cụ | Ngôn ngữ | Ghi chú |
|---|---|---|
| **CloudFormation** | YAML/JSON | Gốc của AWS, các công cụ dưới đều sinh ra nó (trừ Terraform). |
| **SAM** | YAML (mở rộng CFN) | Gọn cho serverless (Lambda + API + DynamoDB). |
| **CDK** | TypeScript/Python/... | Viết hạ tầng bằng code thật, có vòng lặp, abstraction. |
| **Terraform / OpenTofu** | HCL | Đa cloud, state riêng, cộng đồng lớn. |

Với LocalStack: `lstk cdk deploy`, `lstk sam deploy`, `lstk terraform apply` tự trỏ endpoint về máy local.

## Lệnh hay dùng

```bash
aws cloudformation deploy --stack-name s --template-file stack.yaml --parameter-overrides Stage=dev
aws cloudformation describe-stacks --stack-name s --query 'Stacks[0].Outputs'
aws cloudformation describe-stack-events --stack-name s --max-items 10
aws cloudformation delete-stack --stack-name s
```

`stack.yaml` trong thư mục này dựng lại một phần các bài trước: bucket S3 + bảng DynamoDB + queue SQS có DLQ.
