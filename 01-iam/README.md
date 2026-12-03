# 01 · IAM: Identity and Access Management

**Là gì:** hệ thống "ai được làm gì với tài nguyên nào" của AWS. Mọi lời gọi API đều đi qua IAM.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **User** | Danh tính lâu dài cho người hoặc máy, có access key. Hạn chế dùng; ưu tiên SSO và role. |
| **Group** | Nhóm user để gán quyền chung. |
| **Role** | Danh tính *được mượn tạm*: Lambda, EC2, user khác "assume" role để nhận credential ngắn hạn. Đây là cách chuẩn. |
| **Policy** | Tài liệu JSON liệt kê `Effect` (Allow/Deny), `Action`, `Resource`, `Condition`. |
| **Trust policy** | Gắn với role: *ai* được phép assume role này (vd `lambda.amazonaws.com`). |
| **ARN** | Tên định danh toàn cục: `arn:aws:s3:::my-bucket`, `arn:aws:iam::123456789012:role/app`. |

Quy tắc đánh giá: mặc định **Deny** → có `Allow` khớp thì được → có `Deny` tường minh thì luôn thắng.

## Khi nào nghĩ tới

- Cho Lambda đọc S3: role của Lambda cần policy `s3:GetObject` trên bucket đó.
- Cho CI deploy: role có trust tới GitHub OIDC, không dùng access key cố định.
- Nguyên tắc **least privilege**: chỉ cấp đúng action, đúng resource cần.

## LocalStack lưu ý

Mặc định LocalStack **không kiểm tra** quyền IAM (mọi lời gọi đều được). Bật kiểm tra để học:
`ENFORCE_IAM=1` (Pro). Tab *IAM Policy Stream* trên web UI cho thấy policy nào cần cho mỗi request.

## Lệnh hay dùng

```bash
aws iam create-role --role-name app --assume-role-policy-document file://trust.json
aws iam put-role-policy --role-name app --policy-name s3-read --policy-document file://policy.json
aws iam list-roles --query 'Roles[].RoleName'
aws sts get-caller-identity
```

Chạy thử: `./demo.sh`, dọn dẹp: `./cleanup.sh`.
