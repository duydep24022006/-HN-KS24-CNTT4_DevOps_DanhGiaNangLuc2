# Bài làm DevOps – ShopLite

Họ tên: Lê Bá Duy
Mã sinh viên: K24DTCN205
Lớp: HN-KS24-CNTT4
Repository: https://github.com/duydep24022006/-HN-KS24-CNTT4_DevOps_DanhGiaNangLuc2

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose up` báo lỗi cấu hình ngay lúc khởi tạo: `service "web" depends on undefined service "api"` | Trong `junior/docker-compose.yml`, service `web` khai báo `depends_on: - api` nhưng tên service backend thực tế là `shop` | Đổi `depends_on` của `web` sang `shop` với điều kiện `condition: service_healthy` | `docker compose -f junior/docker-compose.yml config` |
| 2 | Container `web` báo lỗi mount volume (`not a directory` / `Are you trying to mount a directory onto a file`) | `junior/docker-compose.yml` mount cả thư mục `./nginx` vào đường dẫn tệp `/etc/nginx/conf.d/default.conf` | Sửa đường dẫn nguồn thành `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro` | `docker compose -f junior/docker-compose.yml ps` |
| 3 | Service `shop` crash khi khởi động với lỗi `FATAL: database "shoplite" does not exist` (xem qua `docker compose logs shop`) | Service `db` khởi tạo `POSTGRES_DB: shop` trong khi `shop` cấu hình kết nối tới `DB_NAME: shoplite` | Đổi `POSTGRES_DB: shoplite` ở service `db` cho khớp với `DB_NAME: shoplite` | `docker compose -f junior/docker-compose.yml logs db` |
| 4 | Truy cập `http://localhost:8085` trả về `502 Bad Gateway` (xem qua `docker compose logs web`) | `junior/nginx/default.conf` cấu hình `proxy_pass http://shop:8080;` nhưng theo quy định `shop` chạy ở cổng `9090` (`SERVER_PORT: "9090"`) | Sửa `proxy_pass http://shop:9090;` trong `junior/nginx/default.conf` | `curl -i http://localhost:8085/actuator/health` |
| 5 | Khởi động lần đầu trên volume trống, `shop` lỗi kết nối DB do PostgreSQL chưa kịp sẵn sàng | `depends_on` mặc định chỉ chờ container `db` start chứ chưa chờ dịch vụ Postgres sẵn sàng nhận kết nối | Thêm `healthcheck` (`pg_isready`) cho `db`, `healthcheck` (`localhost:9090/actuator/health`) cho `shop`, dùng `condition: service_healthy`, chung network `tk-net` và `restart: unless-stopped` | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d` |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Thiếu `distribution` trong `actions/setup-java@v4`:** Action `setup-java@v4` yêu cầu khai báo `distribution: temurin` cùng `java-version: '17'` và bật `cache: gradle`.
2. **Sai lệnh gọi Gradle trên Linux:** Bước `Test` chạy `gradlew test` thiếu tiền tố `./` và chưa cấp quyền thực thi (`chmod +x gradlew && ./gradlew test`).
3. **Không đẩy image lên registry & thiếu quyền ghi package:** `docker/build-push-action@v6` đang đặt `push: false` và `permissions` chỉ có `contents: read`. Đã sửa thành `push: true` và bổ sung `packages: write`.
4. **Sai tên biến & chưa chuẩn hóa chữ thường cho tên image GHCR:** Sửa `ghcr.io/${{ github.repository_owner }}/shoplite-shop:${{ github.ref_name }}` sang dùng bước chuyển chữ thường `ghcr.io/${{ steps.repo.outputs.owner }}/shoplite-shop:${{ github.ref_name }}` (kèm tag `latest`), tách riêng job `test` chạy trước (`needs: test`) và truyền `build-args: APP_VERSION=${{ github.ref_name }}`.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Nhờ AI phân tích lỗi khi chạy `junior/docker-compose.yml` (`undefined service "api"`, lỗi mount volume Nginx, lỗi DB và `502 Bad Gateway`) | AI chỉ ra lỗi tên service `api` -> `shop`, lỗi mount thư mục `./nginx` vào tệp `default.conf`, lệch `POSTGRES_DB: shop` với `DB_NAME: shoplite`, sai cổng `8080` -> `9090` ở Nginx và gợi ý thêm `healthcheck` | **Giữ** toàn bộ phần sửa tên service, đường dẫn mount file Nginx, đồng bộ `POSTGRES_DB: shoplite` và cổng `9090`. **Sửa** lệnh healthcheck của `shop` trỏ đúng vào cổng `9090` và dùng `wget -qO-` vì image `eclipse-temurin:17-jre-alpine` không cài sẵn `curl` |
| 2 | Nhờ AI kiểm tra và sửa lỗi `.github/workflows/release.yml` để tự động build & push image `shoplite-shop` lên GHCR | AI gợi ý bổ sung `distribution: temurin`, đổi `./gradlew test`, bật `push: true`, thêm `permissions: packages: write`, sửa cú pháp tag và tách job `test` trước `image` | **Giữ** cấu trúc 2 job (`test` -> `image`) và các biểu thức `${{ ... }}`. **Sửa** bổ sung bước chuyển `github.repository_owner` sang chữ thường để tuân thủ quy chuẩn đặt tên image của GHCR |
