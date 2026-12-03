# 03 · DynamoDB

**Là gì:** cơ sở dữ liệu NoSQL key-value / document, serverless, độ trễ một chữ số ms ở mọi quy mô.

## Khái niệm chính

| Khái niệm | Giải thích |
|---|---|
| **Table / Item / Attribute** | Bảng / bản ghi (tối đa 400 KB) / trường. Không có schema cố định ngoài khoá. |
| **Partition key (PK)** | Khoá băm, quyết định item nằm ở partition nào. Chọn PK phân tán đều. |
| **Sort key (SK)** | Khoá sắp xếp trong cùng PK, cho phép `Query` theo khoảng (`begins_with`, `between`). |
| **GSI / LSI** | Index phụ để truy vấn theo trường khác. |
| **Query vs Scan** | `Query` dùng khoá, rẻ và nhanh. `Scan` đọc cả bảng, đắt; tránh trong code production. |
| **Capacity mode** | *On-demand* (trả theo request) hoặc *Provisioned* (đặt trước RCU/WCU). |
| **Streams** | Luồng thay đổi của bảng → kích hoạt Lambda (CDC). |
| **TTL** | Tự xoá item khi tới thời điểm hết hạn. |

## Tư duy thiết kế

Khác SQL: **thiết kế theo câu truy vấn**, không theo thực thể. Liệt kê các access pattern trước, rồi chọn PK/SK.
Mẫu phổ biến *single-table design*: `PK=USER#42`, `SK=ORDER#2026-12-03#A1`, một `Query` lấy user cùng toàn bộ đơn hàng.

## Khi nào dùng

Session, giỏ hàng, profile, leaderboard, IoT, metadata cần đọc theo khoá cực nhanh.
**Không hợp**: báo cáo ad-hoc, JOIN phức tạp → dùng RDS/Aurora hoặc đẩy sang Athena/Redshift.

## Lệnh hay dùng

```bash
aws dynamodb create-table --table-name t --attribute-definitions AttributeName=pk,AttributeType=S \
  --key-schema AttributeName=pk,KeyType=HASH --billing-mode PAY_PER_REQUEST
aws dynamodb put-item --table-name t --item '{"pk":{"S":"1"},"name":{"S":"An"}}'
aws dynamodb get-item --table-name t --key '{"pk":{"S":"1"}}'
aws dynamodb query --table-name t --key-condition-expression 'pk = :p' --expression-attribute-values '{":p":{"S":"1"}}'
```

Kiểu dữ liệu trong JSON của CLI: `S` chuỗi, `N` số (vẫn viết dạng chuỗi), `BOOL`, `M` map, `L` list.
