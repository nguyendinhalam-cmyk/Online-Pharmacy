# F1 Online Pharmacy – Django Starter

Bộ khung khởi tạo dự án nhà thuốc trực tuyến F1 bằng Python, Django và MySQL.

## 1. Yêu cầu
- Python 3.12
- MySQL Server 8.x
- Git
- VS Code

## 2. Cài đặt trên Windows

```bash
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
```

Sao chép `.env.example` thành `.env`, sau đó cập nhật mật khẩu MySQL và SECRET_KEY.

Tạo database trong MySQL:

```sql
CREATE DATABASE f1_online_pharmacy
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;
```

## 3. Chạy dự án

```bash
python manage.py check
python manage.py migrate
python manage.py runserver
```

Mở http://127.0.0.1:8000/

## 4. Lưu ý trước khi phát triển nghiệp vụ
- Đây là bộ khung dự án, chưa chứa toàn bộ chức năng thương mại điện tử.
- Nhóm cần đối chiếu và chuyển thiết kế CSDL đã thống nhất sang Django Models trước khi tạo migration nghiệp vụ.
- Nếu muốn dùng Custom User Model, phải quyết định và cấu hình `AUTH_USER_MODEL` trước migration đầu tiên.
- Không commit `.env`, `venv/`, dữ liệu khách hàng hoặc ảnh đơn thuốc lên GitHub.
- Không lưu ảnh đơn thuốc ở thư mục public. Cần kiểm soát quyền truy cập khi triển khai.

## 5. Phân công
- Thành viên 1: `templates/`, `static/` và giao diện.
- Thành viên 2: `config/`, `apps/` nghiệp vụ, MySQL và migration.
- Thành viên 3: `apps/analytics/`, `database/dataset/`, dashboard và dữ liệu phân tích.

Xem thêm `docs/` để biết quy tắc làm việc nhóm.
