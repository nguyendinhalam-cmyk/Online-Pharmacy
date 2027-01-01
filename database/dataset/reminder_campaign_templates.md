# Bộ Mẫu Nội dung & Kịch bản Nhắc lịch Mua thuốc Định kỳ (TV3 → TV2)

**Mục đích:** Bàn giao cho Thành viên 2 tích hợp vào luồng `apps/reminders/` (khớp bảng `medication_reminders` và `reminder_logs` trong `database/schema.sql` v2.1) và đưa vào **Chương 5 (Tiếp thị số & Phát triển Traffic)** của báo cáo.

**Link UTM chuẩn gắn trong thông báo (đồng bộ `tracker.js` & Dashboard TV3):**
`http://127.0.0.1:8000/marketing/chien-dich/?utm_source=email&utm_medium=email&utm_campaign=nhac_mua_lai_man_tinh`

---

## 1. Kịch bản 3 mốc thời gian (áp dụng nhóm sản phẩm `is_chronic = TRUE`)

| Mốc gửi | Thời điểm (`scheduled_at`) | Kênh (`channel`) | Mục tiêu |
| :--- | :--- | :--- | :--- |
| **Mốc 1: Nhắc sớm** | Trước `next_reorder_date` **3 ngày** (08:30) | `in_app` + `email` | Nhắc khách chủ động đặt lại trước để không bị gián đoạn. |
| **Mốc 2: Đúng hạn** | Đúng ngày `next_reorder_date` (08:30) | `in_app` + `sms_demo` | Nhắc ghé quầy / đặt lại ngay (kèm ưu đãi voucher nhóm không kê đơn). |
| **Mốc 3: Quá hạn** | Sau `next_reorder_date` **3 ngày** (09:00) | `email` | Chăm sóc hậu mãi, mời chat tư vấn với dược sĩ nếu cần hỗ trợ. |

---

## 2. Nội dung mẫu có biến động (TV2 dùng `.format()` theo bản ghi DB)

### Mẫu 1 — Thông báo trong ứng dụng (`in_app`) / Tin nhắn mô phỏng (`sms_demo`)
> **[F1 Pharmacy]** Chào `{full_name}`, theo lịch bạn đã cài đặt, sản phẩm **{medication_name}** dự kiến sắp hết vào ngày **{next_reorder_date}**. Bạn có thể đặt lại trực tuyến hoặc chuẩn bị đơn thuốc hợp lệ (nếu là thuốc kê đơn) để nhận nhanh tại quầy. *(Thông báo mô phỏng phục vụ đồ án, không thay thế chỉ định của bác sĩ.)*

### Mẫu 2 — Email nhắc tái mua (`email`) — Mốc trước 3 ngày
- **Tiêu đề:** `[F1 Online Pharmacy] Nhắc lịch dự kiến tái mua {medication_name} ({next_reorder_date})`
- **Nội dung:**
  > Kính chào **{full_name}**,
  >
  > Hệ thống nhắc lịch định kỳ của **F1 Online Pharmacy** ghi nhận sản phẩm **{medication_name}** (ước tính sử dụng `{estimated_usage_days}` ngày) sắp đến ngày tái mua dự kiến **{next_reorder_date}**.
  >
  > - **Nếu là thuốc kê đơn:** Vui lòng tải lên đơn thuốc mới còn hiệu lực để dược sĩ kiểm duyệt và giữ thuốc tại quầy.
  > - **Nếu là sản phẩm chăm sóc sức khỏe / TPCN:** Bạn có thể áp dụng mã ưu đãi **`NHACMUATAI10`** (giảm 10% cho đơn từ 100.000đ, *không áp dụng cho thuốc kê đơn*).
  >
  > Đặt lại nhanh tại đây: `http://127.0.0.1:8000/marketing/chien-dich/?utm_source=email&utm_medium=email&utm_campaign=nhac_mua_lai_man_tinh`
  >
  > *Lưu ý: Đây là chức năng nhắc lịch mô phỏng phục vụ đồ án môn Thương mại điện tử, không phải khuyến nghị liều dùng hay thay thế tư vấn chuyên môn của bác sĩ.*

### Mẫu 3 — Email chăm sóc quá hạn (`email`) — Mốc sau 3 ngày
- **Tiêu đề:** `[F1 Online Pharmacy] Bạn cần dược sĩ hỗ trợ đặt lại {medication_name}?`
- **Nội dung:**
  > Chào **{full_name}**, lịch tái mua dự kiến cho **{medication_name}** đã qua 3 ngày. Nếu bạn đã đổi lịch sử dụng hoặc cần dược sĩ tư vấn thêm về sản phẩm chăm sóc sức khỏe, hãy nhắn trực tiếp tại mục Tư vấn trực tuyến hoặc cập nhật lại ngày nhắc lịch trong tài khoản nhé. *(Nội dung mô phỏng đồ án.)*
