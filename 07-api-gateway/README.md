# 07 · API Gateway

**Là gì:** "cửa trước" HTTP cho backend: nhận request, xác thực, giới hạn tốc độ, rồi chuyển tới Lambda / HTTP service / AWS service.

## Ba loại API

| Loại | Dùng khi |
|---|---|
| **HTTP API** (v2) | Mặc định cho API mới: rẻ hơn ~70%, nhanh hơn, JWT authorizer sẵn. |
| **REST API** (v1) | Cần tính năng nâng cao: API key + usage plan, request validation, cache, WAF, private API. |
| **WebSocket API** | Kết nối hai chiều (chat, realtime). |

## Khái niệm chính (REST API)

| Khái niệm | Giải thích |
|---|---|
| **Resource / Method** | Đường dẫn (`/hello`) + HTTP method (`GET`). |
| **Integration** | Đích xử lý. `AWS_PROXY` = chuyển nguyên request cho Lambda, Lambda tự trả `statusCode/headers/body`. |
| **Stage** | Môi trường đã deploy (`dev`, `prod`) có URL riêng. Thay đổi phải `create-deployment` mới có hiệu lực. |
| **Authorizer** | Cognito, JWT, hoặc Lambda authorizer tự viết. |
| **Throttling** | Giới hạn request/giây, trả 429 khi vượt. |

## Luồng điển hình

```
Client ──HTTPS──▶ API Gateway ──(AWS_PROXY)──▶ Lambda ──▶ DynamoDB
                    │ auth, CORS, throttle
```

## URL trên LocalStack

```
http://<api-id>.execute-api.localhost.localstack.cloud:4566/<stage>/<path>
# hoặc dạng không cần DNS:
http://localhost:4566/_aws/execute-api/<api-id>/<stage>/<path>
```

## Lệnh hay dùng

```bash
aws apigateway create-rest-api --name my-api
aws apigateway get-resources --rest-api-id $API
aws apigateway put-method / put-integration ...
aws apigateway create-deployment --rest-api-id $API --stage-name dev
# HTTP API (v2) gọn hơn nhiều: tạo luôn route + integration tới Lambda
aws apigatewayv2 create-api --name my-http-api --protocol-type HTTP --target $LAMBDA_ARN
```

Demo chạy `06-lambda` trước để có function `demo-hello`.
