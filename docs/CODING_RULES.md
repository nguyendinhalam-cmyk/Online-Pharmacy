# Quy tắc code nhóm

1. Mỗi thành viên làm việc trên branch riêng.
2. Không commit `.env`, `venv/`, dữ liệu khách hàng hoặc ảnh đơn thuốc.
3. Không tự ý sửa Model, migration, URL hoặc tên trường đã được nhóm thống nhất.
4. Mỗi Django App quản lý một nhóm nghiệp vụ rõ ràng.
5. Thành viên 2 quản lý migration nghiệp vụ và cấu hình dự án.
6. Thành viên 3 phối hợp thành viên 2 trước khi cần thay đổi schema phục vụ analytics.
7. Mọi thay đổi phải được kiểm tra trước khi merge vào `dev`.
8. Dùng `python manage.py check` trước khi tạo Pull Request.
