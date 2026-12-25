# Quy ước tích hợp giao diện và backend

Trước khi triển khai mỗi chức năng, nhóm thống nhất:
- URL và HTTP method.
- Quyền truy cập.
- Tên trường dữ liệu đầu vào.
- Cấu trúc dữ liệu trả về hoặc context truyền vào template.
- Quy tắc validate và thông báo lỗi.

Ưu tiên Django Template cho các trang server-rendered ở giai đoạn đầu.
Nếu một chức năng cần API JSON, thống nhất riêng endpoint và schema trước khi code.
