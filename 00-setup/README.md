# 00 · Setup từng bước

Mục tiêu: chạy được "AWS giả" trên máy (LocalStack) và gọi nó bằng AWS CLI y như gọi AWS thật.

```
AWS CLI ──(profile localstack)──▶ http://localhost.localstack.cloud:4566 ──▶ container LocalStack
                                                                   ▲
                            app.localstack.cloud (web UI) ─────────┘
```

> `localhost.localstack.cloud` là một tên miền công khai luôn trỏ về `127.0.0.1`.
> Nó tồn tại để có chứng chỉ HTTPS hợp lệ và subdomain kiểu `bucket.s3.localhost.localstack.cloud`.

## Bước 1 · Docker

LocalStack chạy trong container. Cần một Docker engine: **OrbStack** (khuyên dùng trên Mac) hoặc Docker Desktop.

```bash
docker info --format '{{.ServerVersion}}'   # in ra version là được
```

## Bước 2 · Cài `lstk` (CLI mới của LocalStack)

```bash
brew trust localstack/tap          # brew mới yêu cầu tin cậy tap bên thứ ba
brew install --cask localstack/tap/lstk
lstk --version
```

> CLI cũ `localstack` (cài bằng pip) đã ngừng phát triển. Đừng cài song song.

## Bước 3 · Auth token

Lấy token ở <https://app.localstack.cloud/workspace/auth-token>. Lưu lại để không phải gõ mỗi lần:

```bash
lstk login                         # cách khuyên dùng, lưu token vào máy
# hoặc chỉ cho một lần chạy:
export LOCALSTACK_AUTH_TOKEN=ls-xxxx...
```

Không commit token vào git. Repo này có `.gitignore` chặn `.env`.

## Bước 4 · Khởi động emulator

```bash
lstk start                         # kéo image localstack-pro và chạy container localstack-aws
lstk status                        # xem trạng thái
lstk logs --follow                 # xem log từng request
lstk stop                          # dừng
```

Kiểm tra bằng HTTP:

```bash
curl -s localhost:4566/_localstack/info | jq
curl -s localhost:4566/_localstack/health | jq '.services | to_entries | map(select(.value=="running"))'
```

## Bước 5 · Cài AWS CLI v2

```bash
brew install awscli
aws --version
```

## Bước 6 · Tạo profile `localstack`

```bash
lstk setup aws
```

Lệnh này ghi:

`~/.aws/config`
```ini
[profile localstack]
region       = us-east-1
output       = json
endpoint_url = http://localhost.localstack.cloud:4566
services     = localstack

[services localstack]
s3 =
    endpoint_url = http://s3.localhost.localstack.cloud:4566
```

`~/.aws/credentials`: access key / secret key giả (LocalStack chấp nhận mọi giá trị).

Ba cách gọi tương đương:

```bash
aws --profile localstack s3 ls
AWS_PROFILE=localstack aws s3 ls
lstk aws s3 ls
```

Mẹo: thêm `export AWS_PROFILE=localstack` vào `~/.zshrc` khi chỉ làm với LocalStack.
**Cẩn thận**: khi có cả profile AWS thật, luôn nhìn profile trước khi chạy lệnh xoá.

## Bước 7 · Kiểm tra

```bash
./00-setup/check.sh
```

## Bước 8 · Web UI

Mở <https://app.localstack.cloud> → Instances → `localhost.localstack.cloud:4566` → Resource Browser.

Nếu báo *"Could not connect to running LocalStack instance"* mà `curl` vẫn chạy:
Chrome 14x+ chặn trang web gọi vào `localhost` (quyền **loopback network**).
Bấm biểu tượng bên trái thanh địa chỉ → Site settings → *Apps on device / Loopback network access* → **Allow** → tải lại.
Hoặc mở `chrome://settings/content/siteDetails?site=https://app.localstack.cloud`.

Chú ý ô **Region** trên web phải trùng region bạn tạo resource (`us-east-1`).

## Xử lý sự cố nhanh

| Triệu chứng | Nguyên nhân / cách sửa |
|---|---|
| `aws: Could not connect to the endpoint URL` | LocalStack chưa chạy → `lstk start` |
| `lstk start` treo, báo cổng bận | Có container khác giữ 4566 → `docker ps`, `lstk stop` |
| Lệnh đi ra AWS thật | Quên `--profile localstack` / `AWS_PROFILE` |
| Lambda tạo được nhưng invoke lỗi | Container cần `/var/run/docker.sock` để chạy function; xem `lstk logs` |
| Dữ liệu mất sau `lstk stop` | Mặc định không lưu state. Dùng `lstk save` / `lstk load` hoặc Cloud Pods |
| brew báo thiếu Xcode Command Line Tools | `xcode-select --install`, hoặc dùng `--cask` (binary sẵn, không cần build) |
