-- DỮ LIỆU MẪU (giả lập, chỉ dùng để phát triển và kiểm thử)
-- Chạy MỘT LẦN, ngay sau schema.sql.
-- Tài khoản mẫu: admin@ / duocsi1@ / staff1@ / khach1@example.com, mật khẩu Demo@12345
-- (mật khẩu băm theo định dạng pbkdf2_sha256 của Django)
-- Ngày tháng tính theo ngày chạy file, nên dashboard luôn có dữ liệu gần đây.

USE online_pharmacy;
SET NAMES utf8mb4;
SET @today := CURDATE();
START TRANSACTION;

-- ===== Dữ liệu tham chiếu =====
INSERT INTO roles (name, code, description) VALUES
('Quản trị viên', 'admin', 'Quản lý toàn bộ hệ thống'),
('Khách hàng', 'customer', 'Người mua thuốc và sản phẩm chăm sóc sức khỏe'),
('Dược sĩ', 'pharmacist', 'Duyệt đơn thuốc và tư vấn'),
('Nhân viên nhà thuốc', 'staff', 'Xử lý đơn, nhập kho và xác nhận nhận thuốc tại quầy');

INSERT INTO categories (code, name, slug, description, display_order) VALUES
('CAT01', 'Thuốc kê đơn', 'thuoc-ke-don', 'Sản phẩm thuốc cần đơn hợp lệ theo quy định', 1),
('CAT02', 'Thuốc không kê đơn', 'thuoc-khong-ke-don', 'Sản phẩm thuốc không kê đơn (OTC)', 2),
('CAT03', 'Thực phẩm chức năng', 'thuc-pham-chuc-nang', 'Thực phẩm bảo vệ sức khỏe và thực phẩm chức năng', 3),
('CAT04', 'Chăm sóc sức khỏe & Thiết bị y tế', 'cham-soc-suc-khoe-thiet-bi-y-te', 'Sản phẩm chăm sóc sức khỏe và thiết bị y tế', 4);

INSERT INTO system_settings (setting_key, setting_value, description) VALUES
('expiry_warning_days', '90', 'Ngưỡng ngày cảnh báo lô thuốc cận date (1..90 ngày)'),
('aging_buckets', '[0, 30, 90, 180]', 'Mốc ngày phân nhóm biểu đồ Cohort/Aging trên Dashboard'),
('default_hold_hours', '24', 'Thời gian giữ thuốc kê đơn mặc định sau khi dược sĩ duyệt (giờ)'),
('online_min_remaining_days_default', '30', 'Số ngày hạn dùng tối thiểu mặc định để cho phép bán online');

INSERT INTO diseases (name, slug, summary, is_chronic, display_order) VALUES
('Bệnh tim mạch', 'benh-tim-mach', 'Nhóm bệnh lý liên quan đến tim và mạch máu', TRUE, 1),
('Bệnh nội tiết – chuyển hóa', 'benh-noi-tiet-chuyen-hoa', 'Các rối loạn nội tiết và chuyển hóa mạn tính', TRUE, 2),
('Bệnh hô hấp', 'benh-ho-hap', 'Các bệnh lý đường hô hấp trên và dưới', FALSE, 3),
('Bệnh tiêu hóa', 'benh-tieu-hoa', 'Các vấn đề sức khỏe đường tiêu hóa thường gặp', FALSE, 4),
('Bệnh cơ xương khớp', 'benh-co-xuong-khop', 'Các bệnh lý về cơ, xương và khớp', TRUE, 5),
('Chăm sóc da & Dị ứng', 'cham-soc-da-di-ung', 'Các vấn đề da liễu và phản ứng dị ứng phổ biến', FALSE, 6);

-- ===== users =====
INSERT INTO users (id, role_id, full_name, email, phone, password, gender, address, status, email_verified_at, created_at) VALUES
(1, 1, 'Quản trị Demo', 'admin@example.com', '0000000001', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -117 DAY, '09:00:00')),
(2, 3, 'Dược sĩ Minh Anh', 'duocsi1@example.com', '0000000002', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'female', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -114 DAY, '09:00:00')),
(3, 3, 'Dược sĩ Quốc Bảo', 'duocsi2@example.com', '0000000003', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -111 DAY, '09:00:00')),
(4, 4, 'Nhân viên Thu Hà', 'staff1@example.com', '0000000004', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'female', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -108 DAY, '09:00:00')),
(5, 4, 'Nhân viên Văn Nam', 'staff2@example.com', '0000000005', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -105 DAY, '09:00:00')),
(6, 2, 'Khách hàng Demo 1', 'khach1@example.com', '0000000006', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'female', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -102 DAY, '09:00:00')),
(7, 2, 'Khách hàng Demo 2', 'khach2@example.com', '0000000007', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -99 DAY, '09:00:00')),
(8, 2, 'Khách hàng Demo 3', 'khach3@example.com', '0000000008', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'female', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -96 DAY, '09:00:00')),
(9, 2, 'Khách hàng Demo 4', 'khach4@example.com', '0000000009', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -93 DAY, '09:00:00')),
(10, 2, 'Khách hàng Demo 5', 'khach5@example.com', '0000000010', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'female', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -90 DAY, '09:00:00')),
(11, 2, 'Khách hàng Demo 6', 'khach6@example.com', '0000000011', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -87 DAY, '09:00:00')),
(12, 2, 'Khách hàng Demo 7', 'khach7@example.com', '0000000012', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'female', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -84 DAY, '09:00:00')),
(13, 2, 'Khách hàng Demo 8', 'khach8@example.com', '0000000013', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -81 DAY, '09:00:00')),
(14, 2, 'Khách hàng Demo 9', 'khach9@example.com', '0000000014', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'female', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'active', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -78 DAY, '09:00:00')),
(15, 2, 'Khách hàng Demo 10', 'khach10@example.com', '0000000015', 'pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU=', 'male', 'Địa chỉ mẫu, TP. Hồ Chí Minh', 'locked', TIMESTAMP(@today + INTERVAL -120 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -75 DAY, '09:00:00'));

-- ===== pharmacist_profiles =====
INSERT INTO pharmacist_profiles (id, user_id, license_number, specialization, qualification, work_start_date, availability_status, verification_status, verified_by, verified_at, bio) VALUES
(1, 2, 'CCHN-DEMO-001', 'Dược lâm sàng', 'Dược sĩ đại học', @today + INTERVAL -700 DAY, 'online', 'verified', 1, TIMESTAMP(@today + INTERVAL -100 DAY, '09:00:00'), 'Hồ sơ mẫu.'),
(2, 3, 'CCHN-DEMO-002', 'Dược lâm sàng', 'Dược sĩ đại học', @today + INTERVAL -700 DAY, 'offline', 'verified', 1, TIMESTAMP(@today + INTERVAL -100 DAY, '09:00:00'), 'Hồ sơ mẫu.');

-- ===== manufacturers =====
INSERT INTO manufacturers (id, name, country, contact_email, description) VALUES
(1, 'Dược phẩm Mẫu An Khang', 'Việt Nam', 'lienhe@example.com', 'Nhà sản xuất hư cấu dùng để thử nghiệm.'),
(2, 'Công ty Mẫu Bình Minh', 'Việt Nam', 'lienhe@example.com', 'Nhà sản xuất hư cấu dùng để thử nghiệm.'),
(3, 'Sample Health Co.', 'Singapore', 'lienhe@example.com', 'Nhà sản xuất hư cấu dùng để thử nghiệm.');

-- ===== products =====
INSERT INTO products (id, category_id, manufacturer_id, sku, barcode, name, slug, product_type, short_description, active_ingredient_summary, strength, unit, is_prescription, is_chronic, estimated_days_of_use, usage_instructions, warnings, price, compare_at_price, status, created_at) VALUES
(1, 2, 1, 'SKU-0001', 'DEMO-EAN-0001', 'Paracetamol 500mg', 'san-pham-mau-01', 'otc', 'Sản phẩm mẫu: Paracetamol 500mg.', 'Paracetamol', '500 mg', 'Hộp', FALSE, FALSE, 5, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 25000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(2, 2, 2, 'SKU-0002', 'DEMO-EAN-0002', 'Loratadin 10mg', 'san-pham-mau-02', 'otc', 'Sản phẩm mẫu: Loratadin 10mg.', 'Loratadin', '10 mg', 'Hộp', FALSE, FALSE, 10, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 35000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(3, 2, 3, 'SKU-0003', 'DEMO-EAN-0003', 'Oresol bù nước', 'san-pham-mau-03', 'otc', 'Sản phẩm mẫu: Oresol bù nước.', 'Natri clorid', '2,6 g/L', 'Hộp', FALSE, FALSE, 3, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 30000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(4, 1, 1, 'SKU-0004', 'DEMO-EAN-0004', 'Amlodipin 5mg', 'san-pham-mau-04', 'prescription', 'Sản phẩm mẫu: Amlodipin 5mg.', 'Amlodipin', '5 mg', 'Hộp', TRUE, TRUE, 30, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 60000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(5, 1, 2, 'SKU-0005', 'DEMO-EAN-0005', 'Metformin 500mg', 'san-pham-mau-05', 'prescription', 'Sản phẩm mẫu: Metformin 500mg.', 'Metformin', '500 mg', 'Hộp', TRUE, TRUE, 30, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 75000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(6, 1, 3, 'SKU-0006', 'DEMO-EAN-0006', 'Amoxicillin 500mg', 'san-pham-mau-06', 'prescription', 'Sản phẩm mẫu: Amoxicillin 500mg.', 'Amoxicillin', '500 mg', 'Hộp', TRUE, FALSE, 7, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 90000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(7, 3, 1, 'SKU-0007', 'DEMO-EAN-0007', 'Vitamin C 500mg', 'san-pham-mau-07', 'supplement', 'Sản phẩm mẫu: Vitamin C 500mg.', 'Acid ascorbic', '500 mg', 'Hộp', FALSE, FALSE, 30, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 120000, 144000, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(8, 3, 2, 'SKU-0008', 'DEMO-EAN-0008', 'Canxi + Vitamin D3', 'san-pham-mau-08', 'supplement', 'Sản phẩm mẫu: Canxi + Vitamin D3.', 'Canxi carbonat', '600 mg', 'Hộp', FALSE, FALSE, 30, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 180000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(9, 3, 3, 'SKU-0009', 'DEMO-EAN-0009', 'Omega-3 1000mg', 'san-pham-mau-09', 'supplement', 'Sản phẩm mẫu: Omega-3 1000mg.', 'Dầu cá', '1000 mg', 'Hộp', FALSE, FALSE, 60, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 250000, 300000, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(10, 4, 1, 'SKU-0010', 'DEMO-EAN-0010', 'Nhiệt kế điện tử', 'san-pham-mau-10', 'medical_device', 'Sản phẩm mẫu: Nhiệt kế điện tử.', NULL, NULL, 'Hộp', FALSE, FALSE, NULL, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 150000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(11, 4, 2, 'SKU-0011', 'DEMO-EAN-0011', 'Máy đo huyết áp bắp tay', 'san-pham-mau-11', 'medical_device', 'Sản phẩm mẫu: Máy đo huyết áp bắp tay.', NULL, NULL, 'Hộp', FALSE, FALSE, NULL, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 850000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00')),
(12, 4, 3, 'SKU-0012', 'DEMO-EAN-0012', 'Khẩu trang y tế 50 cái', 'san-pham-mau-12', 'healthcare', 'Sản phẩm mẫu: Khẩu trang y tế 50 cái.', NULL, NULL, 'Hộp', FALSE, FALSE, 25, 'Đọc kỹ hướng dẫn sử dụng hoặc làm theo chỉ định của bác sĩ.', 'Dữ liệu mẫu, không dùng để tư vấn y tế.', 45000, NULL, 'active', TIMESTAMP(@today + INTERVAL -110 DAY, '09:00:00'));

-- ===== ingredients =====
INSERT INTO ingredients (id, name, slug, description) VALUES
(1, 'Paracetamol', 'hoat-chat-mau-1', 'Mô tả hoạt chất mẫu.'),
(2, 'Loratadin', 'hoat-chat-mau-2', 'Mô tả hoạt chất mẫu.'),
(3, 'Natri clorid', 'hoat-chat-mau-3', 'Mô tả hoạt chất mẫu.'),
(4, 'Amlodipin', 'hoat-chat-mau-4', 'Mô tả hoạt chất mẫu.'),
(5, 'Metformin', 'hoat-chat-mau-5', 'Mô tả hoạt chất mẫu.'),
(6, 'Amoxicillin', 'hoat-chat-mau-6', 'Mô tả hoạt chất mẫu.'),
(7, 'Acid ascorbic', 'hoat-chat-mau-7', 'Mô tả hoạt chất mẫu.'),
(8, 'Canxi carbonat', 'hoat-chat-mau-8', 'Mô tả hoạt chất mẫu.'),
(9, 'Dầu cá', 'hoat-chat-mau-9', 'Mô tả hoạt chất mẫu.');

-- ===== product_ingredients =====
INSERT INTO product_ingredients (id, product_id, ingredient_id, amount) VALUES
(1, 1, 1, '500 mg'),
(2, 2, 2, '10 mg'),
(3, 3, 3, '2,6 g/L'),
(4, 4, 4, '5 mg'),
(5, 5, 5, '500 mg'),
(6, 6, 6, '500 mg'),
(7, 7, 7, '500 mg'),
(8, 8, 8, '600 mg'),
(9, 9, 9, '1000 mg');

-- ===== product_images =====
INSERT INTO product_images (id, product_id, image_url, alt_text, is_primary) VALUES
(1, 1, '/static/images/products/sku-0001.jpg', 'Paracetamol 500mg', TRUE),
(2, 2, '/static/images/products/sku-0002.jpg', 'Loratadin 10mg', TRUE),
(3, 3, '/static/images/products/sku-0003.jpg', 'Oresol bù nước', TRUE),
(4, 4, '/static/images/products/sku-0004.jpg', 'Amlodipin 5mg', TRUE),
(5, 5, '/static/images/products/sku-0005.jpg', 'Metformin 500mg', TRUE),
(6, 6, '/static/images/products/sku-0006.jpg', 'Amoxicillin 500mg', TRUE),
(7, 7, '/static/images/products/sku-0007.jpg', 'Vitamin C 500mg', TRUE),
(8, 8, '/static/images/products/sku-0008.jpg', 'Canxi + Vitamin D3', TRUE),
(9, 9, '/static/images/products/sku-0009.jpg', 'Omega-3 1000mg', TRUE),
(10, 10, '/static/images/products/sku-0010.jpg', 'Nhiệt kế điện tử', TRUE),
(11, 11, '/static/images/products/sku-0011.jpg', 'Máy đo huyết áp bắp tay', TRUE),
(12, 12, '/static/images/products/sku-0012.jpg', 'Khẩu trang y tế 50 cái', TRUE);

-- ===== suppliers =====
INSERT INTO suppliers (id, code, name, tax_code, contact_person, email) VALUES
(1, 'NCC01', 'Nhà phân phối Mẫu Phương Nam', 'DEMO-TAX-1', 'Người liên hệ mẫu', 'ncc1@example.com'),
(2, 'NCC02', 'Nhà phân phối Mẫu Sài Gòn', 'DEMO-TAX-2', 'Người liên hệ mẫu', 'ncc2@example.com');

-- ===== purchase_receipts =====
INSERT INTO purchase_receipts (id, receipt_code, supplier_id, receipt_date, status, created_by, confirmed_by, confirmed_at, subtotal, total_amount) VALUES
(1, 'PN-DEMO-001', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '09:00:00'), 'confirmed', 4, 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00'), 55875000, 55875000),
(2, 'PN-DEMO-002', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '09:00:00'), 'confirmed', 4, 1, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00'), 23850000, 23850000);

-- ===== product_batches =====
INSERT INTO product_batches (id, product_id, purchase_receipt_id, batch_number, barcode, qr_code, quantity_received, quantity_on_hand, reserved_quantity, manufacture_date, expiry_date, unit_cost, is_blocked, block_reason) VALUES
(1, 1, 1, 'A', 'LOT-01-A', 'QR-01-A', 60, 60, 0, @today + INTERVAL -320 DAY, @today + INTERVAL 410 DAY, 15000, FALSE, NULL),
(2, 2, 2, 'A', 'LOT-02-A', 'QR-02-A', 60, 57, 0, @today + INTERVAL -310 DAY, @today + INTERVAL 420 DAY, 21000, FALSE, NULL),
(3, 3, 1, 'A', 'LOT-03-A', 'QR-03-A', 60, 58, 0, @today + INTERVAL -300 DAY, @today + INTERVAL 430 DAY, 18000, FALSE, NULL),
(4, 4, 2, 'A', 'LOT-04-A', 'QR-04-A', 60, 58, 1, @today + INTERVAL -290 DAY, @today + INTERVAL 440 DAY, 38000, FALSE, NULL),
(5, 5, 1, 'A', 'LOT-05-A', 'QR-05-A', 60, 58, 0, @today + INTERVAL -280 DAY, @today + INTERVAL 450 DAY, 48000, FALSE, NULL),
(6, 6, 2, 'A', 'LOT-06-A', 'QR-06-A', 60, 60, 0, @today + INTERVAL -270 DAY, @today + INTERVAL 460 DAY, 60000, FALSE, NULL),
(7, 7, 1, 'A', 'LOT-07-A', 'QR-07-A', 60, 55, 0, @today + INTERVAL -260 DAY, @today + INTERVAL 470 DAY, 75000, FALSE, NULL),
(8, 8, 2, 'A', 'LOT-08-A', 'QR-08-A', 60, 57, 1, @today + INTERVAL -250 DAY, @today + INTERVAL 480 DAY, 115000, FALSE, NULL),
(9, 9, 1, 'A', 'LOT-09-A', 'QR-09-A', 60, 59, 0, @today + INTERVAL -240 DAY, @today + INTERVAL 490 DAY, 160000, FALSE, NULL),
(10, 10, 2, 'A', 'LOT-10-A', 'QR-10-A', 60, 59, 0, @today + INTERVAL -230 DAY, @today + INTERVAL 500 DAY, 95000, FALSE, NULL),
(11, 11, 1, 'A', 'LOT-11-A', 'QR-11-A', 60, 59, 0, @today + INTERVAL -220 DAY, @today + INTERVAL 510 DAY, 600000, FALSE, NULL),
(12, 12, 2, 'A', 'LOT-12-A', 'QR-12-A', 60, 55, 0, @today + INTERVAL -210 DAY, @today + INTERVAL 520 DAY, 25000, FALSE, NULL),
(13, 1, 1, 'B', 'LOT-01-B', 'QR-01-B', 40, 34, 0, @today + INTERVAL -670 DAY, @today + INTERVAL 60 DAY, 15000, FALSE, NULL),
(14, 7, 2, 'B', 'LOT-07-B', 'QR-07-B', 30, 30, 0, @today + INTERVAL -710 DAY, @today + INTERVAL 20 DAY, 75000, FALSE, NULL),
(15, 2, 1, 'B', 'LOT-02-B', 'QR-02-B', 15, 15, 0, @today + INTERVAL -735 DAY, @today + INTERVAL -5 DAY, 21000, FALSE, NULL),
(16, 3, 2, 'B', 'LOT-03-B', 'QR-03-B', 20, 20, 0, @today + INTERVAL -430 DAY, @today + INTERVAL 300 DAY, 18000, TRUE, 'Thu hồi mẫu để thử nghiệm');

-- ===== purchase_receipt_items =====
INSERT INTO purchase_receipt_items (id, receipt_id, product_id, batch_id, quantity, unit_cost, line_total) VALUES
(1, 1, 1, 1, 60, 15000, 900000),
(2, 2, 2, 2, 60, 21000, 1260000),
(3, 1, 3, 3, 60, 18000, 1080000),
(4, 2, 4, 4, 60, 38000, 2280000),
(5, 1, 5, 5, 60, 48000, 2880000),
(6, 2, 6, 6, 60, 60000, 3600000),
(7, 1, 7, 7, 60, 75000, 4500000),
(8, 2, 8, 8, 60, 115000, 6900000),
(9, 1, 9, 9, 60, 160000, 9600000),
(10, 2, 10, 10, 60, 95000, 5700000),
(11, 1, 11, 11, 60, 600000, 36000000),
(12, 2, 12, 12, 60, 25000, 1500000),
(13, 1, 1, 13, 40, 15000, 600000),
(14, 2, 7, 14, 30, 75000, 2250000),
(15, 1, 2, 15, 15, 21000, 315000),
(16, 2, 3, 16, 20, 18000, 360000);

-- ===== inventory_transactions =====
INSERT INTO inventory_transactions (id, product_id, batch_id, user_id, transaction_type, quantity, reference_type, reference_id, created_at) VALUES
(1, 1, 1, 4, 'purchase_in', 60, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(2, 2, 2, 4, 'purchase_in', 60, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(3, 3, 3, 4, 'purchase_in', 60, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(4, 4, 4, 4, 'purchase_in', 60, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(5, 5, 5, 4, 'purchase_in', 60, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(6, 6, 6, 4, 'purchase_in', 60, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(7, 7, 7, 4, 'purchase_in', 60, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(8, 8, 8, 4, 'purchase_in', 60, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(9, 9, 9, 4, 'purchase_in', 60, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(10, 10, 10, 4, 'purchase_in', 60, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(11, 11, 11, 4, 'purchase_in', 60, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(12, 12, 12, 4, 'purchase_in', 60, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(13, 1, 13, 4, 'purchase_in', 40, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(14, 7, 14, 4, 'purchase_in', 30, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(15, 2, 15, 4, 'purchase_in', 15, 'purchase_receipt', 1, TIMESTAMP(@today + INTERVAL -99 DAY, '11:00:00')),
(16, 3, 16, 4, 'purchase_in', 20, 'purchase_receipt', 2, TIMESTAMP(@today + INTERVAL -98 DAY, '11:00:00')),
(17, 1, 13, 4, 'reserve', 2, 'order', 1, TIMESTAMP(@today + INTERVAL -80 DAY, '10:00:00')),
(18, 1, 13, 4, 'sale_out', 2, 'order', 1, TIMESTAMP(@today + INTERVAL -80 DAY, '15:00:00')),
(19, 7, 7, 4, 'reserve', 1, 'order', 1, TIMESTAMP(@today + INTERVAL -80 DAY, '10:00:00')),
(20, 7, 7, 4, 'sale_out', 1, 'order', 1, TIMESTAMP(@today + INTERVAL -80 DAY, '15:00:00')),
(21, 4, 4, 4, 'reserve', 1, 'order', 2, TIMESTAMP(@today + INTERVAL -72 DAY, '10:00:00')),
(22, 4, 4, 4, 'sale_out', 1, 'order', 2, TIMESTAMP(@today + INTERVAL -72 DAY, '15:00:00')),
(23, 8, 8, 4, 'reserve', 1, 'order', 3, TIMESTAMP(@today + INTERVAL -65 DAY, '10:00:00')),
(24, 8, 8, 4, 'sale_out', 1, 'order', 3, TIMESTAMP(@today + INTERVAL -65 DAY, '15:00:00')),
(25, 10, 10, 4, 'reserve', 1, 'order', 3, TIMESTAMP(@today + INTERVAL -65 DAY, '10:00:00')),
(26, 10, 10, 4, 'sale_out', 1, 'order', 3, TIMESTAMP(@today + INTERVAL -65 DAY, '15:00:00')),
(27, 1, 13, 4, 'reserve', 1, 'order', 4, TIMESTAMP(@today + INTERVAL -58 DAY, '10:00:00')),
(28, 1, 13, 4, 'sale_out', 1, 'order', 4, TIMESTAMP(@today + INTERVAL -58 DAY, '15:00:00')),
(29, 12, 12, 4, 'reserve', 2, 'order', 4, TIMESTAMP(@today + INTERVAL -58 DAY, '10:00:00')),
(30, 12, 12, 4, 'sale_out', 2, 'order', 4, TIMESTAMP(@today + INTERVAL -58 DAY, '15:00:00')),
(31, 9, 9, 4, 'reserve', 1, 'order', 5, TIMESTAMP(@today + INTERVAL -50 DAY, '10:00:00')),
(32, 9, 9, 4, 'sale_out', 1, 'order', 5, TIMESTAMP(@today + INTERVAL -50 DAY, '15:00:00')),
(33, 5, 5, 4, 'reserve', 2, 'order', 6, TIMESTAMP(@today + INTERVAL -45 DAY, '10:00:00')),
(34, 5, 5, 4, 'sale_out', 2, 'order', 6, TIMESTAMP(@today + INTERVAL -45 DAY, '15:00:00')),
(35, 11, 11, 4, 'reserve', 1, 'order', 7, TIMESTAMP(@today + INTERVAL -40 DAY, '10:00:00')),
(36, 11, 11, 4, 'sale_out', 1, 'order', 7, TIMESTAMP(@today + INTERVAL -40 DAY, '15:00:00')),
(37, 2, 2, 4, 'reserve', 1, 'order', 8, TIMESTAMP(@today + INTERVAL -33 DAY, '10:00:00')),
(38, 2, 2, 4, 'sale_out', 1, 'order', 8, TIMESTAMP(@today + INTERVAL -33 DAY, '15:00:00')),
(39, 3, 3, 4, 'reserve', 2, 'order', 8, TIMESTAMP(@today + INTERVAL -33 DAY, '10:00:00')),
(40, 3, 3, 4, 'sale_out', 2, 'order', 8, TIMESTAMP(@today + INTERVAL -33 DAY, '15:00:00')),
(41, 4, 4, 4, 'reserve', 1, 'order', 9, TIMESTAMP(@today + INTERVAL -28 DAY, '10:00:00')),
(42, 4, 4, 4, 'sale_out', 1, 'order', 9, TIMESTAMP(@today + INTERVAL -28 DAY, '15:00:00')),
(43, 7, 7, 4, 'reserve', 1, 'order', 9, TIMESTAMP(@today + INTERVAL -28 DAY, '10:00:00')),
(44, 7, 7, 4, 'sale_out', 1, 'order', 9, TIMESTAMP(@today + INTERVAL -28 DAY, '15:00:00')),
(45, 2, 2, 4, 'reserve', 2, 'order', 10, TIMESTAMP(@today + INTERVAL -22 DAY, '10:00:00')),
(46, 2, 2, 4, 'sale_out', 2, 'order', 10, TIMESTAMP(@today + INTERVAL -22 DAY, '15:00:00')),
(47, 8, 8, 4, 'reserve', 2, 'order', 11, TIMESTAMP(@today + INTERVAL -18 DAY, '10:00:00')),
(48, 8, 8, 4, 'sale_out', 2, 'order', 11, TIMESTAMP(@today + INTERVAL -18 DAY, '15:00:00')),
(49, 7, 7, 4, 'reserve', 2, 'order', 12, TIMESTAMP(@today + INTERVAL -14 DAY, '10:00:00')),
(50, 7, 7, 4, 'sale_out', 2, 'order', 12, TIMESTAMP(@today + INTERVAL -14 DAY, '15:00:00')),
(51, 6, 6, 4, 'reserve', 1, 'order', 13, TIMESTAMP(@today + INTERVAL -10 DAY, '10:00:00')),
(52, 6, 6, 4, 'release', 1, 'order', 13, TIMESTAMP(@today + INTERVAL -9 DAY, '10:00:00')),
(53, 12, 12, 4, 'reserve', 3, 'order', 14, TIMESTAMP(@today + INTERVAL -7 DAY, '10:00:00')),
(54, 12, 12, 4, 'sale_out', 3, 'order', 14, TIMESTAMP(@today + INTERVAL -7 DAY, '15:00:00')),
(55, 1, 13, 4, 'reserve', 2, 'order', 14, TIMESTAMP(@today + INTERVAL -7 DAY, '10:00:00')),
(56, 1, 13, 4, 'sale_out', 2, 'order', 14, TIMESTAMP(@today + INTERVAL -7 DAY, '15:00:00')),
(57, 1, 13, 4, 'reserve', 1, 'order', 16, TIMESTAMP(@today + INTERVAL -3 DAY, '10:00:00')),
(58, 1, 13, 4, 'sale_out', 1, 'order', 16, TIMESTAMP(@today + INTERVAL -3 DAY, '15:00:00')),
(59, 7, 7, 4, 'reserve', 1, 'order', 16, TIMESTAMP(@today + INTERVAL -3 DAY, '10:00:00')),
(60, 7, 7, 4, 'sale_out', 1, 'order', 16, TIMESTAMP(@today + INTERVAL -3 DAY, '15:00:00')),
(61, 8, 8, 4, 'reserve', 1, 'order', 17, TIMESTAMP(@today + INTERVAL 0 DAY, '10:00:00')),
(62, 4, 4, 4, 'reserve', 1, 'order', 18, TIMESTAMP(@today + INTERVAL 0 DAY, '10:00:00'));

-- ===== carts =====
INSERT INTO carts (id, user_id, status) VALUES
(1, 12, 'active'),
(2, 13, 'abandoned'),
(3, 14, 'converted');

-- ===== cart_items =====
INSERT INTO cart_items (id, cart_id, product_id, quantity, unit_price_snapshot) VALUES
(1, 1, 7, 1, 120000),
(2, 1, 10, 1, 150000),
(3, 2, 9, 2, 250000),
(4, 3, 6, 1, 90000);

-- ===== vouchers =====
INSERT INTO vouchers (id, code, name, discount_type, discount_value, min_order_amount, max_discount_amount, usage_limit, per_user_limit, starts_at, ends_at, is_flash_sale, status) VALUES
(1, 'CHAOBAN10', 'Giảm 10% chào bạn mới', 'percentage', 10, 100000, 50000, 100, 2, TIMESTAMP(@today + INTERVAL -90 DAY, '00:00:00'), TIMESTAMP(@today + INTERVAL 90 DAY, '23:00:00'), FALSE, 'active'),
(2, 'GIAM30K', 'Giảm 30.000đ', 'fixed_amount', 30000, 200000, NULL, 100, 2, TIMESTAMP(@today + INTERVAL -60 DAY, '00:00:00'), TIMESTAMP(@today + INTERVAL 30 DAY, '23:00:00'), FALSE, 'active'),
(3, 'FLASH20', 'Flash Sale 20%', 'percentage', 20, 100000, 80000, 100, 2, TIMESTAMP(@today + INTERVAL -1 DAY, '00:00:00'), TIMESTAMP(@today + INTERVAL 2 DAY, '23:00:00'), TRUE, 'active'),
(4, 'HETHAN', 'Voucher đã hết hạn', 'fixed_amount', 20000, 0, NULL, 100, 2, TIMESTAMP(@today + INTERVAL -90 DAY, '00:00:00'), TIMESTAMP(@today + INTERVAL -60 DAY, '23:00:00'), FALSE, 'expired');

-- ===== voucher_categories =====
INSERT INTO voucher_categories (id, voucher_id, category_id) VALUES
(1, 1, 2),
(2, 1, 3),
(3, 2, 3),
(4, 2, 4),
(5, 3, 3),
(6, 4, 2);

-- ===== orders =====
INSERT INTO orders (id, order_code, user_id, created_by, voucher_id, order_channel, utm_source, utm_medium, utm_campaign, fulfillment_method, status, payment_status, subtotal, discount_amount, total_amount, paid_amount, cancel_reason, placed_at, expires_at, completed_at, cancelled_at, created_at) VALUES
(1, 'DH-DEMO-0001', 6, NULL, 1, 'online', 'google', 'organic', NULL, 'pickup_at_store', 'completed', 'paid', 170000, 17000, 153000, 153000, NULL, TIMESTAMP(@today + INTERVAL -80 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -80 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -80 DAY, '09:00:00')),
(2, 'DH-DEMO-0002', 7, NULL, NULL, 'online', 'tiktok', 'social', 'flash_sale_thang', 'pickup_at_store', 'completed', 'paid', 60000, 0, 60000, 60000, NULL, TIMESTAMP(@today + INTERVAL -72 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -72 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -72 DAY, '09:00:00')),
(3, 'DH-DEMO-0003', 8, NULL, 2, 'online', 'email', 'email', 'nhac_mua_lai', 'pickup_at_store', 'completed', 'paid', 330000, 30000, 300000, 300000, NULL, TIMESTAMP(@today + INTERVAL -65 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -65 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -65 DAY, '09:00:00')),
(4, 'DH-DEMO-0004', NULL, 4, NULL, 'counter', NULL, NULL, NULL, 'counter_direct', 'completed', 'paid', 115000, 0, 115000, 115000, NULL, TIMESTAMP(@today + INTERVAL -58 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -58 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -58 DAY, '09:00:00')),
(5, 'DH-DEMO-0005', 9, NULL, 1, 'online', 'facebook', 'cpc', 'tet_suc_khoe', 'pickup_at_store', 'completed', 'paid', 250000, 25000, 225000, 225000, NULL, TIMESTAMP(@today + INTERVAL -50 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -50 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -50 DAY, '09:00:00')),
(6, 'DH-DEMO-0006', 6, NULL, NULL, 'online', 'google', 'organic', NULL, 'pickup_at_store', 'completed', 'paid', 150000, 0, 150000, 150000, NULL, TIMESTAMP(@today + INTERVAL -45 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -45 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -45 DAY, '09:00:00')),
(7, 'DH-DEMO-0007', 10, NULL, NULL, 'online', 'tiktok', 'social', 'flash_sale_thang', 'pickup_at_store', 'completed', 'paid', 850000, 0, 850000, 850000, NULL, TIMESTAMP(@today + INTERVAL -40 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -40 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -40 DAY, '09:00:00')),
(8, 'DH-DEMO-0008', 11, NULL, NULL, 'online', 'email', 'email', 'nhac_mua_lai', 'pickup_at_store', 'completed', 'paid', 95000, 0, 95000, 95000, NULL, TIMESTAMP(@today + INTERVAL -33 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -33 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -33 DAY, '09:00:00')),
(9, 'DH-DEMO-0009', 7, NULL, NULL, 'online', NULL, NULL, NULL, 'pickup_at_store', 'completed', 'paid', 180000, 0, 180000, 180000, NULL, TIMESTAMP(@today + INTERVAL -28 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -28 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -28 DAY, '09:00:00')),
(10, 'DH-DEMO-0010', NULL, 4, NULL, 'counter', NULL, NULL, NULL, 'counter_direct', 'completed', 'paid', 70000, 0, 70000, 70000, NULL, TIMESTAMP(@today + INTERVAL -22 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -22 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -22 DAY, '09:00:00')),
(11, 'DH-DEMO-0011', 12, NULL, 2, 'online', 'google', 'organic', NULL, 'pickup_at_store', 'refunded', 'refunded', 360000, 30000, 330000, 0, NULL, TIMESTAMP(@today + INTERVAL -18 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -18 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -18 DAY, '09:00:00')),
(12, 'DH-DEMO-0012', 13, NULL, 1, 'online', 'tiktok', 'social', 'flash_sale_thang', 'pickup_at_store', 'completed', 'paid', 240000, 24000, 216000, 216000, NULL, TIMESTAMP(@today + INTERVAL -14 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -14 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -14 DAY, '09:00:00')),
(13, 'DH-DEMO-0013', 14, NULL, NULL, 'online', 'email', 'email', 'nhac_mua_lai', 'pickup_at_store', 'expired', 'unpaid', 90000, 0, 90000, 0, 'Quá thời gian giữ thuốc', TIMESTAMP(@today + INTERVAL -10 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -9 DAY, '10:00:00'), NULL, NULL, TIMESTAMP(@today + INTERVAL -10 DAY, '09:00:00')),
(14, 'DH-DEMO-0014', 8, NULL, NULL, 'online', NULL, NULL, NULL, 'pickup_at_store', 'completed', 'paid', 185000, 0, 185000, 185000, NULL, TIMESTAMP(@today + INTERVAL -7 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -7 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -7 DAY, '09:00:00')),
(15, 'DH-DEMO-0015', 15, NULL, 1, 'online', 'facebook', 'cpc', 'tet_suc_khoe', 'pickup_at_store', 'cancelled', 'unpaid', 250000, 25000, 225000, 0, 'Khách đổi ý', TIMESTAMP(@today + INTERVAL -5 DAY, '09:00:00'), NULL, NULL, TIMESTAMP(@today + INTERVAL -5 DAY, '12:00:00'), TIMESTAMP(@today + INTERVAL -5 DAY, '09:00:00')),
(16, 'DH-DEMO-0016', 6, NULL, 1, 'online', 'google', 'organic', NULL, 'pickup_at_store', 'completed', 'paid', 145000, 14500, 130500, 130500, NULL, TIMESTAMP(@today + INTERVAL -3 DAY, '09:00:00'), NULL, TIMESTAMP(@today + INTERVAL -3 DAY, '15:00:00'), NULL, TIMESTAMP(@today + INTERVAL -3 DAY, '09:00:00')),
(17, 'DH-DEMO-0017', 9, NULL, 3, 'online', 'tiktok', 'social', 'flash_sale_thang', 'pickup_at_store', 'ready_for_pickup', 'paid', 180000, 36000, 144000, 144000, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'), NULL, NULL, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(18, 'DH-DEMO-0018', 7, NULL, NULL, 'online', 'email', 'email', 'nhac_mua_lai', 'pickup_at_store', 'approved', 'unpaid', 60000, 0, 60000, 0, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL 1 DAY, '10:00:00'), NULL, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(19, 'DH-DEMO-0019', 10, NULL, NULL, 'online', NULL, NULL, NULL, 'pickup_at_store', 'awaiting_pharmacist', 'unpaid', 75000, 0, 75000, 0, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'), NULL, NULL, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(20, 'DH-DEMO-0020', 11, NULL, NULL, 'online', 'facebook', 'cpc', 'tet_suc_khoe', 'pickup_at_store', 'pending', 'unpaid', 35000, 0, 35000, 0, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'), NULL, NULL, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'));

-- ===== order_items =====
INSERT INTO order_items (id, order_id, product_id, product_name_snapshot, sku_snapshot, unit_snapshot, quantity, unit_price, discount_amount, line_total, created_at) VALUES
(1, 1, 1, 'Paracetamol 500mg', 'SKU-0001', 'Hộp', 2, 25000, 17000, 33000, TIMESTAMP(@today + INTERVAL -80 DAY, '09:00:00')),
(2, 1, 7, 'Vitamin C 500mg', 'SKU-0007', 'Hộp', 1, 120000, 0, 120000, TIMESTAMP(@today + INTERVAL -80 DAY, '09:00:00')),
(3, 2, 4, 'Amlodipin 5mg', 'SKU-0004', 'Hộp', 1, 60000, 0, 60000, TIMESTAMP(@today + INTERVAL -72 DAY, '09:00:00')),
(4, 3, 8, 'Canxi + Vitamin D3', 'SKU-0008', 'Hộp', 1, 180000, 30000, 150000, TIMESTAMP(@today + INTERVAL -65 DAY, '09:00:00')),
(5, 3, 10, 'Nhiệt kế điện tử', 'SKU-0010', 'Hộp', 1, 150000, 0, 150000, TIMESTAMP(@today + INTERVAL -65 DAY, '09:00:00')),
(6, 4, 1, 'Paracetamol 500mg', 'SKU-0001', 'Hộp', 1, 25000, 0, 25000, TIMESTAMP(@today + INTERVAL -58 DAY, '09:00:00')),
(7, 4, 12, 'Khẩu trang y tế 50 cái', 'SKU-0012', 'Hộp', 2, 45000, 0, 90000, TIMESTAMP(@today + INTERVAL -58 DAY, '09:00:00')),
(8, 5, 9, 'Omega-3 1000mg', 'SKU-0009', 'Hộp', 1, 250000, 25000, 225000, TIMESTAMP(@today + INTERVAL -50 DAY, '09:00:00')),
(9, 6, 5, 'Metformin 500mg', 'SKU-0005', 'Hộp', 2, 75000, 0, 150000, TIMESTAMP(@today + INTERVAL -45 DAY, '09:00:00')),
(10, 7, 11, 'Máy đo huyết áp bắp tay', 'SKU-0011', 'Hộp', 1, 850000, 0, 850000, TIMESTAMP(@today + INTERVAL -40 DAY, '09:00:00')),
(11, 8, 2, 'Loratadin 10mg', 'SKU-0002', 'Hộp', 1, 35000, 0, 35000, TIMESTAMP(@today + INTERVAL -33 DAY, '09:00:00')),
(12, 8, 3, 'Oresol bù nước', 'SKU-0003', 'Hộp', 2, 30000, 0, 60000, TIMESTAMP(@today + INTERVAL -33 DAY, '09:00:00')),
(13, 9, 4, 'Amlodipin 5mg', 'SKU-0004', 'Hộp', 1, 60000, 0, 60000, TIMESTAMP(@today + INTERVAL -28 DAY, '09:00:00')),
(14, 9, 7, 'Vitamin C 500mg', 'SKU-0007', 'Hộp', 1, 120000, 0, 120000, TIMESTAMP(@today + INTERVAL -28 DAY, '09:00:00')),
(15, 10, 2, 'Loratadin 10mg', 'SKU-0002', 'Hộp', 2, 35000, 0, 70000, TIMESTAMP(@today + INTERVAL -22 DAY, '09:00:00')),
(16, 11, 8, 'Canxi + Vitamin D3', 'SKU-0008', 'Hộp', 2, 180000, 30000, 330000, TIMESTAMP(@today + INTERVAL -18 DAY, '09:00:00')),
(17, 12, 7, 'Vitamin C 500mg', 'SKU-0007', 'Hộp', 2, 120000, 24000, 216000, TIMESTAMP(@today + INTERVAL -14 DAY, '09:00:00')),
(18, 13, 6, 'Amoxicillin 500mg', 'SKU-0006', 'Hộp', 1, 90000, 0, 90000, TIMESTAMP(@today + INTERVAL -10 DAY, '09:00:00')),
(19, 14, 12, 'Khẩu trang y tế 50 cái', 'SKU-0012', 'Hộp', 3, 45000, 0, 135000, TIMESTAMP(@today + INTERVAL -7 DAY, '09:00:00')),
(20, 14, 1, 'Paracetamol 500mg', 'SKU-0001', 'Hộp', 2, 25000, 0, 50000, TIMESTAMP(@today + INTERVAL -7 DAY, '09:00:00')),
(21, 15, 9, 'Omega-3 1000mg', 'SKU-0009', 'Hộp', 1, 250000, 25000, 225000, TIMESTAMP(@today + INTERVAL -5 DAY, '09:00:00')),
(22, 16, 1, 'Paracetamol 500mg', 'SKU-0001', 'Hộp', 1, 25000, 14500, 10500, TIMESTAMP(@today + INTERVAL -3 DAY, '09:00:00')),
(23, 16, 7, 'Vitamin C 500mg', 'SKU-0007', 'Hộp', 1, 120000, 0, 120000, TIMESTAMP(@today + INTERVAL -3 DAY, '09:00:00')),
(24, 17, 8, 'Canxi + Vitamin D3', 'SKU-0008', 'Hộp', 1, 180000, 36000, 144000, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(25, 18, 4, 'Amlodipin 5mg', 'SKU-0004', 'Hộp', 1, 60000, 0, 60000, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(26, 19, 5, 'Metformin 500mg', 'SKU-0005', 'Hộp', 1, 75000, 0, 75000, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(27, 20, 2, 'Loratadin 10mg', 'SKU-0002', 'Hộp', 1, 35000, 0, 35000, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'));

-- ===== order_item_batches =====
INSERT INTO order_item_batches (id, order_item_id, batch_id, quantity_allocated, quantity_reserved, quantity_picked, unit_cost_snapshot) VALUES
(1, 1, 13, 2, 0, 2, 15000),
(2, 2, 7, 1, 0, 1, 75000),
(3, 3, 4, 1, 0, 1, 38000),
(4, 4, 8, 1, 0, 1, 115000),
(5, 5, 10, 1, 0, 1, 95000),
(6, 6, 13, 1, 0, 1, 15000),
(7, 7, 12, 2, 0, 2, 25000),
(8, 8, 9, 1, 0, 1, 160000),
(9, 9, 5, 2, 0, 2, 48000),
(10, 10, 11, 1, 0, 1, 600000),
(11, 11, 2, 1, 0, 1, 21000),
(12, 12, 3, 2, 0, 2, 18000),
(13, 13, 4, 1, 0, 1, 38000),
(14, 14, 7, 1, 0, 1, 75000),
(15, 15, 2, 2, 0, 2, 21000),
(16, 16, 8, 2, 0, 2, 115000),
(17, 17, 7, 2, 0, 2, 75000),
(18, 18, 6, 1, 0, 0, 60000),
(19, 19, 12, 3, 0, 3, 25000),
(20, 20, 13, 2, 0, 2, 15000),
(21, 22, 13, 1, 0, 1, 15000),
(22, 23, 7, 1, 0, 1, 75000),
(23, 24, 8, 1, 1, 0, 115000),
(24, 25, 4, 1, 1, 0, 38000);

-- ===== order_status_histories =====
INSERT INTO order_status_histories (id, order_id, old_status, new_status, changed_by, created_at) VALUES
(1, 1, NULL, 'pending', 6, TIMESTAMP(@today + INTERVAL -80 DAY, '09:00:00')),
(2, 1, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -80 DAY, '16:00:00')),
(3, 2, NULL, 'awaiting_pharmacist', 7, TIMESTAMP(@today + INTERVAL -72 DAY, '09:00:00')),
(4, 2, 'awaiting_pharmacist', 'completed', 4, TIMESTAMP(@today + INTERVAL -72 DAY, '16:00:00')),
(5, 3, NULL, 'pending', 8, TIMESTAMP(@today + INTERVAL -65 DAY, '09:00:00')),
(6, 3, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -65 DAY, '16:00:00')),
(7, 4, NULL, 'pending', 4, TIMESTAMP(@today + INTERVAL -58 DAY, '09:00:00')),
(8, 4, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -58 DAY, '16:00:00')),
(9, 5, NULL, 'pending', 9, TIMESTAMP(@today + INTERVAL -50 DAY, '09:00:00')),
(10, 5, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -50 DAY, '16:00:00')),
(11, 6, NULL, 'awaiting_pharmacist', 6, TIMESTAMP(@today + INTERVAL -45 DAY, '09:00:00')),
(12, 6, 'awaiting_pharmacist', 'completed', 4, TIMESTAMP(@today + INTERVAL -45 DAY, '16:00:00')),
(13, 7, NULL, 'pending', 10, TIMESTAMP(@today + INTERVAL -40 DAY, '09:00:00')),
(14, 7, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -40 DAY, '16:00:00')),
(15, 8, NULL, 'pending', 11, TIMESTAMP(@today + INTERVAL -33 DAY, '09:00:00')),
(16, 8, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -33 DAY, '16:00:00')),
(17, 9, NULL, 'awaiting_pharmacist', 7, TIMESTAMP(@today + INTERVAL -28 DAY, '09:00:00')),
(18, 9, 'awaiting_pharmacist', 'completed', 4, TIMESTAMP(@today + INTERVAL -28 DAY, '16:00:00')),
(19, 10, NULL, 'pending', 4, TIMESTAMP(@today + INTERVAL -22 DAY, '09:00:00')),
(20, 10, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -22 DAY, '16:00:00')),
(21, 11, NULL, 'pending', 12, TIMESTAMP(@today + INTERVAL -18 DAY, '09:00:00')),
(22, 11, 'pending', 'refunded', 4, TIMESTAMP(@today + INTERVAL -18 DAY, '16:00:00')),
(23, 12, NULL, 'pending', 13, TIMESTAMP(@today + INTERVAL -14 DAY, '09:00:00')),
(24, 12, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -14 DAY, '16:00:00')),
(25, 13, NULL, 'awaiting_pharmacist', 14, TIMESTAMP(@today + INTERVAL -10 DAY, '09:00:00')),
(26, 13, 'awaiting_pharmacist', 'expired', 4, TIMESTAMP(@today + INTERVAL -10 DAY, '16:00:00')),
(27, 14, NULL, 'pending', 8, TIMESTAMP(@today + INTERVAL -7 DAY, '09:00:00')),
(28, 14, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -7 DAY, '16:00:00')),
(29, 15, NULL, 'pending', 15, TIMESTAMP(@today + INTERVAL -5 DAY, '09:00:00')),
(30, 15, 'pending', 'cancelled', 4, TIMESTAMP(@today + INTERVAL -5 DAY, '16:00:00')),
(31, 16, NULL, 'pending', 6, TIMESTAMP(@today + INTERVAL -3 DAY, '09:00:00')),
(32, 16, 'pending', 'completed', 4, TIMESTAMP(@today + INTERVAL -3 DAY, '16:00:00')),
(33, 17, NULL, 'pending', 9, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(34, 17, 'pending', 'ready_for_pickup', 4, TIMESTAMP(@today + INTERVAL 0 DAY, '16:00:00')),
(35, 18, NULL, 'awaiting_pharmacist', 7, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(36, 18, 'awaiting_pharmacist', 'approved', 4, TIMESTAMP(@today + INTERVAL 0 DAY, '16:00:00')),
(37, 19, NULL, 'awaiting_pharmacist', 10, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(38, 20, NULL, 'pending', 11, TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'));

-- ===== prescriptions =====
INSERT INTO prescriptions (id, user_id, order_id, prescription_code, file_path, original_filename, mime_type, file_size, original_prescription_presented, doctor_name, clinic_name, issued_date, status, uploaded_at) VALUES
(1, 7, 2, 'DT-DEMO-001', 'media/private_prescriptions/demo_001.jpg', 'don_thuoc_mau.jpg', 'image/jpeg', 204800, TRUE, 'Bác sĩ Mẫu', 'Phòng khám Mẫu', @today + INTERVAL -73 DAY, 'used', TIMESTAMP(@today + INTERVAL -72 DAY, '09:00:00')),
(2, 6, 6, 'DT-DEMO-002', 'media/private_prescriptions/demo_002.jpg', 'don_thuoc_mau.jpg', 'image/jpeg', 204800, TRUE, 'Bác sĩ Mẫu', 'Phòng khám Mẫu', @today + INTERVAL -46 DAY, 'used', TIMESTAMP(@today + INTERVAL -45 DAY, '09:00:00')),
(3, 7, 9, 'DT-DEMO-003', 'media/private_prescriptions/demo_003.jpg', 'don_thuoc_mau.jpg', 'image/jpeg', 204800, TRUE, 'Bác sĩ Mẫu', 'Phòng khám Mẫu', @today + INTERVAL -29 DAY, 'used', TIMESTAMP(@today + INTERVAL -28 DAY, '09:00:00')),
(4, 14, 13, 'DT-DEMO-004', 'media/private_prescriptions/demo_004.jpg', 'don_thuoc_mau.jpg', 'image/jpeg', 204800, FALSE, 'Bác sĩ Mẫu', 'Phòng khám Mẫu', @today + INTERVAL -11 DAY, 'expired', TIMESTAMP(@today + INTERVAL -10 DAY, '09:00:00')),
(5, 7, 18, 'DT-DEMO-005', 'media/private_prescriptions/demo_005.jpg', 'don_thuoc_mau.jpg', 'image/jpeg', 204800, FALSE, 'Bác sĩ Mẫu', 'Phòng khám Mẫu', @today + INTERVAL -1 DAY, 'approved', TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00')),
(6, 10, 19, 'DT-DEMO-006', 'media/private_prescriptions/demo_006.jpg', 'don_thuoc_mau.jpg', 'image/jpeg', 204800, FALSE, 'Bác sĩ Mẫu', 'Phòng khám Mẫu', @today + INTERVAL -1 DAY, 'submitted', TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'));

-- ===== prescription_items =====
INSERT INTO prescription_items (id, prescription_id, product_id, medicine_name, dosage, frequency, duration_days, quantity) VALUES
(1, 1, 4, 'Amlodipin 5mg', 'Theo đơn', 'Theo chỉ định bác sĩ', 30, 1),
(2, 2, 5, 'Metformin 500mg', 'Theo đơn', 'Theo chỉ định bác sĩ', 30, 2),
(3, 3, 4, 'Amlodipin 5mg', 'Theo đơn', 'Theo chỉ định bác sĩ', 30, 1),
(4, 3, 7, 'Vitamin C 500mg', 'Theo đơn', 'Theo chỉ định bác sĩ', 30, 1),
(5, 4, 6, 'Amoxicillin 500mg', 'Theo đơn', 'Theo chỉ định bác sĩ', 7, 1),
(6, 5, 4, 'Amlodipin 5mg', 'Theo đơn', 'Theo chỉ định bác sĩ', 30, 1),
(7, 6, 5, 'Metformin 500mg', 'Theo đơn', 'Theo chỉ định bác sĩ', 30, 1);

-- ===== prescription_reviews =====
INSERT INTO prescription_reviews (id, prescription_id, pharmacist_id, decision, review_note, hold_duration_hours, reviewed_at) VALUES
(1, 1, 3, 'approved', 'Đơn mẫu hợp lệ.', 24, TIMESTAMP(@today + INTERVAL -72 DAY, '10:00:00')),
(2, 2, 2, 'approved', 'Đơn mẫu hợp lệ.', 24, TIMESTAMP(@today + INTERVAL -45 DAY, '10:00:00')),
(3, 3, 3, 'approved', 'Đơn mẫu hợp lệ.', 24, TIMESTAMP(@today + INTERVAL -28 DAY, '10:00:00')),
(4, 4, 2, 'approved', 'Đơn mẫu hợp lệ.', 24, TIMESTAMP(@today + INTERVAL -10 DAY, '10:00:00')),
(5, 5, 3, 'approved', 'Đơn mẫu hợp lệ.', 24, TIMESTAMP(@today + INTERVAL 0 DAY, '10:00:00'));

-- ===== payments =====
INSERT INTO payments (id, order_id, payment_code, payment_method, provider_transaction_id, amount, status, paid_at, verified_at, created_at) VALUES
(1, 1, 'TT-DEMO-0001', 'vnpay', 'DEMO-TXN-0001', 153000, 'successful', TIMESTAMP(@today + INTERVAL -80 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -80 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -80 DAY, '09:30:00')),
(2, 2, 'TT-DEMO-0002', 'momo', 'DEMO-TXN-0002', 60000, 'successful', TIMESTAMP(@today + INTERVAL -72 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -72 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -72 DAY, '09:30:00')),
(3, 3, 'TT-DEMO-0003', 'vnpay', 'DEMO-TXN-0003', 300000, 'successful', TIMESTAMP(@today + INTERVAL -65 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -65 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -65 DAY, '09:30:00')),
(4, 4, 'TT-DEMO-0004', 'cash_at_store', NULL, 115000, 'successful', TIMESTAMP(@today + INTERVAL -58 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -58 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -58 DAY, '09:30:00')),
(5, 5, 'TT-DEMO-0005', 'vnpay', 'DEMO-TXN-0005', 225000, 'successful', TIMESTAMP(@today + INTERVAL -50 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -50 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -50 DAY, '09:30:00')),
(6, 6, 'TT-DEMO-0006', 'vnpay', 'DEMO-TXN-0006', 150000, 'successful', TIMESTAMP(@today + INTERVAL -45 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -45 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -45 DAY, '09:30:00')),
(7, 7, 'TT-DEMO-0007', 'momo', 'DEMO-TXN-0007', 850000, 'successful', TIMESTAMP(@today + INTERVAL -40 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -40 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -40 DAY, '09:30:00')),
(8, 8, 'TT-DEMO-0008', 'cash_at_store', NULL, 95000, 'successful', TIMESTAMP(@today + INTERVAL -33 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -33 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -33 DAY, '09:30:00')),
(9, 9, 'TT-DEMO-0009', 'vnpay', 'DEMO-TXN-0009', 180000, 'successful', TIMESTAMP(@today + INTERVAL -28 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -28 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -28 DAY, '09:30:00')),
(10, 10, 'TT-DEMO-0010', 'cash_at_store', NULL, 70000, 'successful', TIMESTAMP(@today + INTERVAL -22 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -22 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -22 DAY, '09:30:00')),
(11, 11, 'TT-DEMO-0011', 'vnpay', 'DEMO-TXN-0011', 330000, 'refunded', TIMESTAMP(@today + INTERVAL -18 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -18 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -18 DAY, '09:30:00')),
(12, 12, 'TT-DEMO-0012', 'vnpay', 'DEMO-TXN-0012', 216000, 'successful', TIMESTAMP(@today + INTERVAL -14 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -14 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -14 DAY, '09:30:00')),
(13, 14, 'TT-DEMO-0014', 'vnpay', 'DEMO-TXN-0014', 185000, 'successful', TIMESTAMP(@today + INTERVAL -7 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -7 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -7 DAY, '09:30:00')),
(14, 16, 'TT-DEMO-0016', 'vnpay', 'DEMO-TXN-0016', 130500, 'successful', TIMESTAMP(@today + INTERVAL -3 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL -3 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL -3 DAY, '09:30:00')),
(15, 17, 'TT-DEMO-0017', 'vnpay', 'DEMO-TXN-0017', 144000, 'successful', TIMESTAMP(@today + INTERVAL 0 DAY, '09:30:00'), TIMESTAMP(@today + INTERVAL 0 DAY, '09:31:00'), TIMESTAMP(@today + INTERVAL 0 DAY, '09:30:00')),
(16, 19, 'TT-DEMO-0019', 'vnpay', NULL, 75000, 'pending', NULL, NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '09:30:00'));

-- ===== inventory_reservations =====
INSERT INTO inventory_reservations (id, order_id, prescription_review_id, reserved_by, status, reserved_at, expires_at, released_at, release_reason) VALUES
(1, 1, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -80 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -79 DAY, '10:00:00'), NULL, NULL),
(2, 2, 1, 2, 'fulfilled', TIMESTAMP(@today + INTERVAL -72 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -71 DAY, '10:00:00'), NULL, NULL),
(3, 3, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -65 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -64 DAY, '10:00:00'), NULL, NULL),
(4, 4, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -58 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -57 DAY, '10:00:00'), NULL, NULL),
(5, 5, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -50 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -49 DAY, '10:00:00'), NULL, NULL),
(6, 6, 2, 2, 'fulfilled', TIMESTAMP(@today + INTERVAL -45 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -44 DAY, '10:00:00'), NULL, NULL),
(7, 7, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -40 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -39 DAY, '10:00:00'), NULL, NULL),
(8, 8, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -33 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -32 DAY, '10:00:00'), NULL, NULL),
(9, 9, 3, 2, 'fulfilled', TIMESTAMP(@today + INTERVAL -28 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -27 DAY, '10:00:00'), NULL, NULL),
(10, 10, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -22 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -21 DAY, '10:00:00'), NULL, NULL),
(11, 11, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -18 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -17 DAY, '10:00:00'), NULL, NULL),
(12, 12, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -14 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -13 DAY, '10:00:00'), NULL, NULL),
(13, 13, 4, 2, 'expired', TIMESTAMP(@today + INTERVAL -10 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -9 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -9 DAY, '10:00:00'), 'Quá thời gian giữ'),
(14, 14, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -7 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -6 DAY, '10:00:00'), NULL, NULL),
(15, 16, NULL, NULL, 'fulfilled', TIMESTAMP(@today + INTERVAL -3 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL -2 DAY, '10:00:00'), NULL, NULL),
(16, 17, NULL, NULL, 'active', TIMESTAMP(@today + INTERVAL 0 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL 1 DAY, '10:00:00'), NULL, NULL),
(17, 18, 5, 2, 'active', TIMESTAMP(@today + INTERVAL 0 DAY, '10:00:00'), TIMESTAMP(@today + INTERVAL 1 DAY, '10:00:00'), NULL, NULL);

-- ===== inventory_reservation_items =====
INSERT INTO inventory_reservation_items (id, reservation_id, order_item_batch_id, batch_id, quantity_reserved, quantity_released, quantity_consumed) VALUES
(1, 1, 1, 13, 2, 0, 2),
(2, 1, 2, 7, 1, 0, 1),
(3, 2, 3, 4, 1, 0, 1),
(4, 3, 4, 8, 1, 0, 1),
(5, 3, 5, 10, 1, 0, 1),
(6, 4, 6, 13, 1, 0, 1),
(7, 4, 7, 12, 2, 0, 2),
(8, 5, 8, 9, 1, 0, 1),
(9, 6, 9, 5, 2, 0, 2),
(10, 7, 10, 11, 1, 0, 1),
(11, 8, 11, 2, 1, 0, 1),
(12, 8, 12, 3, 2, 0, 2),
(13, 9, 13, 4, 1, 0, 1),
(14, 9, 14, 7, 1, 0, 1),
(15, 10, 15, 2, 2, 0, 2),
(16, 11, 16, 8, 2, 0, 2),
(17, 12, 17, 7, 2, 0, 2),
(18, 13, 18, 6, 1, 1, 0),
(19, 14, 19, 12, 3, 0, 3),
(20, 14, 20, 13, 2, 0, 2),
(21, 15, 21, 13, 1, 0, 1),
(22, 15, 22, 7, 1, 0, 1),
(23, 16, 23, 8, 1, 0, 0),
(24, 17, 24, 4, 1, 0, 0);

-- ===== pickup_records =====
INSERT INTO pickup_records (id, order_id, pickup_code, processed_by, pickup_status, picked_up_at) VALUES
(1, 1, 'NH-DEMO-0001', 4, 'completed', TIMESTAMP(@today + INTERVAL -80 DAY, '15:00:00')),
(2, 2, 'NH-DEMO-0002', 4, 'completed', TIMESTAMP(@today + INTERVAL -72 DAY, '15:00:00')),
(3, 3, 'NH-DEMO-0003', 4, 'completed', TIMESTAMP(@today + INTERVAL -65 DAY, '15:00:00')),
(4, 4, 'NH-DEMO-0004', 4, 'completed', TIMESTAMP(@today + INTERVAL -58 DAY, '15:00:00')),
(5, 5, 'NH-DEMO-0005', 4, 'completed', TIMESTAMP(@today + INTERVAL -50 DAY, '15:00:00')),
(6, 6, 'NH-DEMO-0006', 4, 'completed', TIMESTAMP(@today + INTERVAL -45 DAY, '15:00:00')),
(7, 7, 'NH-DEMO-0007', 4, 'completed', TIMESTAMP(@today + INTERVAL -40 DAY, '15:00:00')),
(8, 8, 'NH-DEMO-0008', 4, 'completed', TIMESTAMP(@today + INTERVAL -33 DAY, '15:00:00')),
(9, 9, 'NH-DEMO-0009', 4, 'completed', TIMESTAMP(@today + INTERVAL -28 DAY, '15:00:00')),
(10, 10, 'NH-DEMO-0010', 4, 'completed', TIMESTAMP(@today + INTERVAL -22 DAY, '15:00:00')),
(11, 11, 'NH-DEMO-0011', 4, 'completed', TIMESTAMP(@today + INTERVAL -18 DAY, '15:00:00')),
(12, 12, 'NH-DEMO-0012', 4, 'completed', TIMESTAMP(@today + INTERVAL -14 DAY, '15:00:00')),
(13, 14, 'NH-DEMO-0014', 4, 'completed', TIMESTAMP(@today + INTERVAL -7 DAY, '15:00:00')),
(14, 16, 'NH-DEMO-0016', 4, 'completed', TIMESTAMP(@today + INTERVAL -3 DAY, '15:00:00')),
(15, 17, 'NH-DEMO-0017', NULL, 'pending', NULL);

-- ===== pickup_record_items =====
INSERT INTO pickup_record_items (id, pickup_record_id, order_item_batch_id, batch_id, quantity_picked, scanned_barcode, verified_at) VALUES
(1, 1, 1, 13, 2, 'LOT-01-B', TIMESTAMP(@today + INTERVAL -80 DAY, '15:00:00')),
(2, 1, 2, 7, 1, 'LOT-07-A', TIMESTAMP(@today + INTERVAL -80 DAY, '15:00:00')),
(3, 2, 3, 4, 1, 'LOT-04-A', TIMESTAMP(@today + INTERVAL -72 DAY, '15:00:00')),
(4, 3, 4, 8, 1, 'LOT-08-A', TIMESTAMP(@today + INTERVAL -65 DAY, '15:00:00')),
(5, 3, 5, 10, 1, 'LOT-10-A', TIMESTAMP(@today + INTERVAL -65 DAY, '15:00:00')),
(6, 4, 6, 13, 1, 'LOT-01-B', TIMESTAMP(@today + INTERVAL -58 DAY, '15:00:00')),
(7, 4, 7, 12, 2, 'LOT-12-A', TIMESTAMP(@today + INTERVAL -58 DAY, '15:00:00')),
(8, 5, 8, 9, 1, 'LOT-09-A', TIMESTAMP(@today + INTERVAL -50 DAY, '15:00:00')),
(9, 6, 9, 5, 2, 'LOT-05-A', TIMESTAMP(@today + INTERVAL -45 DAY, '15:00:00')),
(10, 7, 10, 11, 1, 'LOT-11-A', TIMESTAMP(@today + INTERVAL -40 DAY, '15:00:00')),
(11, 8, 11, 2, 1, 'LOT-02-A', TIMESTAMP(@today + INTERVAL -33 DAY, '15:00:00')),
(12, 8, 12, 3, 2, 'LOT-03-A', TIMESTAMP(@today + INTERVAL -33 DAY, '15:00:00')),
(13, 9, 13, 4, 1, 'LOT-04-A', TIMESTAMP(@today + INTERVAL -28 DAY, '15:00:00')),
(14, 9, 14, 7, 1, 'LOT-07-A', TIMESTAMP(@today + INTERVAL -28 DAY, '15:00:00')),
(15, 10, 15, 2, 2, 'LOT-02-A', TIMESTAMP(@today + INTERVAL -22 DAY, '15:00:00')),
(16, 11, 16, 8, 2, 'LOT-08-A', TIMESTAMP(@today + INTERVAL -18 DAY, '15:00:00')),
(17, 12, 17, 7, 2, 'LOT-07-A', TIMESTAMP(@today + INTERVAL -14 DAY, '15:00:00')),
(18, 13, 19, 12, 3, 'LOT-12-A', TIMESTAMP(@today + INTERVAL -7 DAY, '15:00:00')),
(19, 13, 20, 13, 2, 'LOT-01-B', TIMESTAMP(@today + INTERVAL -7 DAY, '15:00:00')),
(20, 14, 21, 13, 1, 'LOT-01-B', TIMESTAMP(@today + INTERVAL -3 DAY, '15:00:00')),
(21, 14, 22, 7, 1, 'LOT-07-A', TIMESTAMP(@today + INTERVAL -3 DAY, '15:00:00'));

-- ===== voucher_redemptions =====
INSERT INTO voucher_redemptions (id, voucher_id, user_id, order_id, discount_amount, status, redeemed_at, reversed_at) VALUES
(1, 1, 6, 1, 17000, 'applied', TIMESTAMP(@today + INTERVAL -80 DAY, '09:00:00'), NULL),
(2, 2, 8, 3, 30000, 'applied', TIMESTAMP(@today + INTERVAL -65 DAY, '09:00:00'), NULL),
(3, 1, 9, 5, 25000, 'applied', TIMESTAMP(@today + INTERVAL -50 DAY, '09:00:00'), NULL),
(4, 2, 12, 11, 30000, 'reversed', TIMESTAMP(@today + INTERVAL -18 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -18 DAY, '16:00:00')),
(5, 1, 13, 12, 24000, 'applied', TIMESTAMP(@today + INTERVAL -14 DAY, '09:00:00'), NULL),
(6, 1, 15, 15, 25000, 'reversed', TIMESTAMP(@today + INTERVAL -5 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -5 DAY, '16:00:00')),
(7, 1, 6, 16, 14500, 'applied', TIMESTAMP(@today + INTERVAL -3 DAY, '09:00:00'), NULL),
(8, 3, 9, 17, 36000, 'applied', TIMESTAMP(@today + INTERVAL 0 DAY, '09:00:00'), NULL);

-- ===== product_reviews =====
INSERT INTO product_reviews (id, product_id, user_id, order_item_id, rating, title, content, status) VALUES
(1, 1, 6, 1, 5, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'published'),
(2, 7, 6, 2, 4, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'published'),
(3, 8, 8, 4, 5, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'published'),
(4, 10, 8, 5, 3, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'published'),
(5, 9, 9, 8, 5, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'published'),
(6, 11, 10, 10, 4, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'published'),
(7, 2, 11, 11, 5, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'published'),
(8, 3, 11, 12, 3, 'Đánh giá mẫu', 'Đóng gói cẩn thận, nhận hàng nhanh.', 'pending');

-- ===== chat_conversations =====
INSERT INTO chat_conversations (id, customer_id, pharmacist_id, status, subject, started_at, first_response_at, last_message_at, closed_at) VALUES
(1, 6, 2, 'closed', 'Hỏi về cách nhận thuốc tại quầy', TIMESTAMP(@today + INTERVAL -20 DAY, '08:00:00'), TIMESTAMP(@today + INTERVAL -20 DAY, '08:04:00'), TIMESTAMP(@today + INTERVAL -20 DAY, '08:04:00'), TIMESTAMP(@today + INTERVAL -20 DAY, '09:00:00')),
(2, 7, 3, 'open', 'Hỏi về cách nhận thuốc tại quầy', TIMESTAMP(@today + INTERVAL -2 DAY, '08:00:00'), TIMESTAMP(@today + INTERVAL -2 DAY, '08:12:00'), TIMESTAMP(@today + INTERVAL -2 DAY, '08:12:00'), NULL),
(3, 8, NULL, 'waiting', 'Hỏi về cách nhận thuốc tại quầy', TIMESTAMP(@today + INTERVAL 0 DAY, '08:00:00'), NULL, TIMESTAMP(@today + INTERVAL 0 DAY, '08:00:00'), NULL);

-- ===== chat_messages =====
INSERT INTO chat_messages (id, conversation_id, sender_id, message_text, created_at) VALUES
(1, 1, 6, 'Cho tôi hỏi thủ tục nhận thuốc tại quầy.', TIMESTAMP(@today + INTERVAL -20 DAY, '08:00:00')),
(2, 1, 2, 'Bạn mang theo mã nhận hàng, thuốc kê đơn cần thêm đơn gốc.', TIMESTAMP(@today + INTERVAL -20 DAY, '08:04:00')),
(3, 2, 7, 'Cho tôi hỏi thủ tục nhận thuốc tại quầy.', TIMESTAMP(@today + INTERVAL -2 DAY, '08:00:00')),
(4, 2, 3, 'Bạn mang theo mã nhận hàng, thuốc kê đơn cần thêm đơn gốc.', TIMESTAMP(@today + INTERVAL -2 DAY, '08:12:00')),
(5, 3, 8, 'Cho tôi hỏi thủ tục nhận thuốc tại quầy.', TIMESTAMP(@today + INTERVAL 0 DAY, '08:00:00'));

-- ===== medication_reminders =====
INSERT INTO medication_reminders (id, user_id, product_id, source_order_item_id, reminder_type, medication_name, dosage_instruction, estimated_usage_days, frequency_per_day, frequency_days, reminder_time, start_date, end_date, next_reorder_date, next_reminder_at, status) VALUES
(1, 6, 7, 2, 'suggested', 'Vitamin C 500mg', 'Theo chỉ định', 30, 1, 1, '08:00:00', @today + INTERVAL -15 DAY, @today + INTERVAL 15 DAY, @today + INTERVAL 10 DAY, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'active'),
(2, 7, 4, 3, 'suggested', 'Amlodipin 5mg', 'Theo chỉ định', 30, 1, 1, '08:00:00', @today + INTERVAL -15 DAY, @today + INTERVAL 15 DAY, @today + INTERVAL 10 DAY, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'active'),
(3, 6, 5, 9, 'suggested', 'Metformin 500mg', 'Theo chỉ định', 30, 1, 1, '08:00:00', @today + INTERVAL -15 DAY, @today + INTERVAL 15 DAY, @today + INTERVAL 10 DAY, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'active'),
(4, 7, 4, 13, 'suggested', 'Amlodipin 5mg', 'Theo chỉ định', 30, 1, 1, '08:00:00', @today + INTERVAL -15 DAY, @today + INTERVAL 15 DAY, @today + INTERVAL 10 DAY, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'active');

-- ===== reminder_logs =====
INSERT INTO reminder_logs (id, reminder_id, scheduled_at, sent_at, channel, status, message) VALUES
(1, 1, TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), 'in_app', 'sent', 'Đến giờ dùng thuốc.'),
(3, 2, TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), 'in_app', 'sent', 'Đến giờ dùng thuốc.'),
(5, 3, TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), 'in_app', 'sent', 'Đến giờ dùng thuốc.'),
(7, 4, TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), TIMESTAMP(@today + INTERVAL -1 DAY, '08:00:00'), 'in_app', 'sent', 'Đến giờ dùng thuốc.');
INSERT INTO reminder_logs (id, reminder_id, scheduled_at, channel, status, message) VALUES
(2, 1, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'in_app', 'pending', 'Đến giờ dùng thuốc.'),
(4, 2, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'in_app', 'pending', 'Đến giờ dùng thuốc.'),
(6, 3, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'in_app', 'pending', 'Đến giờ dùng thuốc.'),
(8, 4, TIMESTAMP(@today + INTERVAL 1 DAY, '08:00:00'), 'in_app', 'pending', 'Đến giờ dùng thuốc.');

-- ===== activity_logs =====
INSERT INTO activity_logs (id, event_type, user_id, session_id, target_type, target_id, utm_source, utm_campaign, device_type, page_url, metadata, created_at) VALUES
(1, 'page_view', 6, 'sess-order-1', NULL, NULL, 'google', NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -80 DAY, '08:40:00')),
(2, 'product_view', 6, 'sess-order-1', 'product', 1, 'google', NULL, 'desktop', '/products/san-pham-mau-01', '{}', TIMESTAMP(@today + INTERVAL -80 DAY, '08:43:00')),
(3, 'search', 6, 'sess-order-1', NULL, NULL, 'google', NULL, 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -80 DAY, '08:46:00')),
(4, 'add_to_cart', 6, 'sess-order-1', 'product', 1, 'google', NULL, 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -80 DAY, '08:49:00')),
(5, 'begin_checkout', 6, 'sess-order-1', NULL, NULL, 'google', NULL, 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -80 DAY, '08:52:00')),
(6, 'purchase', 6, 'sess-order-1', NULL, NULL, 'google', NULL, 'desktop', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -80 DAY, '08:55:00')),
(7, 'page_view', 7, 'sess-order-2', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -72 DAY, '08:40:00')),
(8, 'product_view', 7, 'sess-order-2', 'product', 4, 'tiktok', 'flash_sale_thang', 'mobile', '/products/san-pham-mau-04', '{}', TIMESTAMP(@today + INTERVAL -72 DAY, '08:43:00')),
(9, 'search', 7, 'sess-order-2', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -72 DAY, '08:46:00')),
(10, 'add_to_cart', 7, 'sess-order-2', 'product', 4, 'tiktok', 'flash_sale_thang', 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -72 DAY, '08:49:00')),
(11, 'begin_checkout', 7, 'sess-order-2', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -72 DAY, '08:52:00')),
(12, 'purchase', 7, 'sess-order-2', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -72 DAY, '08:55:00')),
(13, 'page_view', 8, 'sess-order-3', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -65 DAY, '08:40:00')),
(14, 'product_view', 8, 'sess-order-3', 'product', 8, 'email', 'nhac_mua_lai', 'desktop', '/products/san-pham-mau-08', '{}', TIMESTAMP(@today + INTERVAL -65 DAY, '08:43:00')),
(15, 'search', 8, 'sess-order-3', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -65 DAY, '08:46:00')),
(16, 'add_to_cart', 8, 'sess-order-3', 'product', 8, 'email', 'nhac_mua_lai', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -65 DAY, '08:49:00')),
(17, 'begin_checkout', 8, 'sess-order-3', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -65 DAY, '08:52:00')),
(18, 'purchase', 8, 'sess-order-3', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -65 DAY, '08:55:00')),
(19, 'page_view', 9, 'sess-order-5', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -50 DAY, '08:40:00')),
(20, 'product_view', 9, 'sess-order-5', 'product', 9, 'facebook', 'tet_suc_khoe', 'desktop', '/products/san-pham-mau-09', '{}', TIMESTAMP(@today + INTERVAL -50 DAY, '08:43:00')),
(21, 'search', 9, 'sess-order-5', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -50 DAY, '08:46:00')),
(22, 'add_to_cart', 9, 'sess-order-5', 'product', 9, 'facebook', 'tet_suc_khoe', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -50 DAY, '08:49:00')),
(23, 'begin_checkout', 9, 'sess-order-5', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -50 DAY, '08:52:00')),
(24, 'purchase', 9, 'sess-order-5', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -50 DAY, '08:55:00')),
(25, 'page_view', 6, 'sess-order-6', NULL, NULL, 'google', NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -45 DAY, '08:40:00')),
(26, 'product_view', 6, 'sess-order-6', 'product', 5, 'google', NULL, 'mobile', '/products/san-pham-mau-05', '{}', TIMESTAMP(@today + INTERVAL -45 DAY, '08:43:00')),
(27, 'search', 6, 'sess-order-6', NULL, NULL, 'google', NULL, 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -45 DAY, '08:46:00')),
(28, 'add_to_cart', 6, 'sess-order-6', 'product', 5, 'google', NULL, 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -45 DAY, '08:49:00')),
(29, 'begin_checkout', 6, 'sess-order-6', NULL, NULL, 'google', NULL, 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -45 DAY, '08:52:00')),
(30, 'purchase', 6, 'sess-order-6', NULL, NULL, 'google', NULL, 'mobile', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -45 DAY, '08:55:00')),
(31, 'page_view', 10, 'sess-order-7', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -40 DAY, '08:40:00')),
(32, 'product_view', 10, 'sess-order-7', 'product', 11, 'tiktok', 'flash_sale_thang', 'desktop', '/products/san-pham-mau-11', '{}', TIMESTAMP(@today + INTERVAL -40 DAY, '08:43:00')),
(33, 'search', 10, 'sess-order-7', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -40 DAY, '08:46:00')),
(34, 'add_to_cart', 10, 'sess-order-7', 'product', 11, 'tiktok', 'flash_sale_thang', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -40 DAY, '08:49:00')),
(35, 'begin_checkout', 10, 'sess-order-7', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -40 DAY, '08:52:00')),
(36, 'purchase', 10, 'sess-order-7', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -40 DAY, '08:55:00')),
(37, 'page_view', 11, 'sess-order-8', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -33 DAY, '08:40:00')),
(38, 'product_view', 11, 'sess-order-8', 'product', 2, 'email', 'nhac_mua_lai', 'mobile', '/products/san-pham-mau-02', '{}', TIMESTAMP(@today + INTERVAL -33 DAY, '08:43:00')),
(39, 'search', 11, 'sess-order-8', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -33 DAY, '08:46:00')),
(40, 'add_to_cart', 11, 'sess-order-8', 'product', 2, 'email', 'nhac_mua_lai', 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -33 DAY, '08:49:00')),
(41, 'begin_checkout', 11, 'sess-order-8', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -33 DAY, '08:52:00')),
(42, 'purchase', 11, 'sess-order-8', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -33 DAY, '08:55:00')),
(43, 'page_view', 7, 'sess-order-9', NULL, NULL, NULL, NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -28 DAY, '08:40:00')),
(44, 'product_view', 7, 'sess-order-9', 'product', 4, NULL, NULL, 'desktop', '/products/san-pham-mau-04', '{}', TIMESTAMP(@today + INTERVAL -28 DAY, '08:43:00')),
(45, 'search', 7, 'sess-order-9', NULL, NULL, NULL, NULL, 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -28 DAY, '08:46:00')),
(46, 'add_to_cart', 7, 'sess-order-9', 'product', 4, NULL, NULL, 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -28 DAY, '08:49:00')),
(47, 'begin_checkout', 7, 'sess-order-9', NULL, NULL, NULL, NULL, 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -28 DAY, '08:52:00')),
(48, 'purchase', 7, 'sess-order-9', NULL, NULL, NULL, NULL, 'desktop', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -28 DAY, '08:55:00')),
(49, 'page_view', 12, 'sess-order-11', NULL, NULL, 'google', NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -18 DAY, '08:40:00')),
(50, 'product_view', 12, 'sess-order-11', 'product', 8, 'google', NULL, 'desktop', '/products/san-pham-mau-08', '{}', TIMESTAMP(@today + INTERVAL -18 DAY, '08:43:00')),
(51, 'search', 12, 'sess-order-11', NULL, NULL, 'google', NULL, 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -18 DAY, '08:46:00')),
(52, 'add_to_cart', 12, 'sess-order-11', 'product', 8, 'google', NULL, 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -18 DAY, '08:49:00')),
(53, 'begin_checkout', 12, 'sess-order-11', NULL, NULL, 'google', NULL, 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -18 DAY, '08:52:00')),
(54, 'page_view', 13, 'sess-order-12', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -14 DAY, '08:40:00')),
(55, 'product_view', 13, 'sess-order-12', 'product', 7, 'tiktok', 'flash_sale_thang', 'mobile', '/products/san-pham-mau-07', '{}', TIMESTAMP(@today + INTERVAL -14 DAY, '08:43:00')),
(56, 'search', 13, 'sess-order-12', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -14 DAY, '08:46:00')),
(57, 'add_to_cart', 13, 'sess-order-12', 'product', 7, 'tiktok', 'flash_sale_thang', 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -14 DAY, '08:49:00')),
(58, 'begin_checkout', 13, 'sess-order-12', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -14 DAY, '08:52:00')),
(59, 'purchase', 13, 'sess-order-12', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -14 DAY, '08:55:00')),
(60, 'page_view', 14, 'sess-order-13', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -10 DAY, '08:40:00')),
(61, 'product_view', 14, 'sess-order-13', 'product', 6, 'email', 'nhac_mua_lai', 'desktop', '/products/san-pham-mau-06', '{}', TIMESTAMP(@today + INTERVAL -10 DAY, '08:43:00')),
(62, 'search', 14, 'sess-order-13', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -10 DAY, '08:46:00')),
(63, 'add_to_cart', 14, 'sess-order-13', 'product', 6, 'email', 'nhac_mua_lai', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -10 DAY, '08:49:00')),
(64, 'begin_checkout', 14, 'sess-order-13', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -10 DAY, '08:52:00')),
(65, 'page_view', 8, 'sess-order-14', NULL, NULL, NULL, NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '08:40:00')),
(66, 'product_view', 8, 'sess-order-14', 'product', 12, NULL, NULL, 'mobile', '/products/san-pham-mau-12', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '08:43:00')),
(67, 'search', 8, 'sess-order-14', NULL, NULL, NULL, NULL, 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -7 DAY, '08:46:00')),
(68, 'add_to_cart', 8, 'sess-order-14', 'product', 12, NULL, NULL, 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -7 DAY, '08:49:00')),
(69, 'begin_checkout', 8, 'sess-order-14', NULL, NULL, NULL, NULL, 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '08:52:00')),
(70, 'purchase', 8, 'sess-order-14', NULL, NULL, NULL, NULL, 'mobile', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '08:55:00')),
(71, 'page_view', 15, 'sess-order-15', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '08:40:00')),
(72, 'product_view', 15, 'sess-order-15', 'product', 9, 'facebook', 'tet_suc_khoe', 'desktop', '/products/san-pham-mau-09', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '08:43:00')),
(73, 'search', 15, 'sess-order-15', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -5 DAY, '08:46:00')),
(74, 'add_to_cart', 15, 'sess-order-15', 'product', 9, 'facebook', 'tet_suc_khoe', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -5 DAY, '08:49:00')),
(75, 'begin_checkout', 15, 'sess-order-15', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '08:52:00')),
(76, 'page_view', 6, 'sess-order-16', NULL, NULL, 'google', NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '08:40:00')),
(77, 'product_view', 6, 'sess-order-16', 'product', 1, 'google', NULL, 'mobile', '/products/san-pham-mau-01', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '08:43:00')),
(78, 'search', 6, 'sess-order-16', NULL, NULL, 'google', NULL, 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -3 DAY, '08:46:00')),
(79, 'add_to_cart', 6, 'sess-order-16', 'product', 1, 'google', NULL, 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -3 DAY, '08:49:00')),
(80, 'begin_checkout', 6, 'sess-order-16', NULL, NULL, 'google', NULL, 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '08:52:00')),
(81, 'purchase', 6, 'sess-order-16', NULL, NULL, 'google', NULL, 'mobile', '/checkout/success', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '08:55:00')),
(82, 'page_view', 9, 'sess-order-17', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:40:00')),
(83, 'product_view', 9, 'sess-order-17', 'product', 8, 'tiktok', 'flash_sale_thang', 'desktop', '/products/san-pham-mau-08', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:43:00')),
(84, 'search', 9, 'sess-order-17', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:46:00')),
(85, 'add_to_cart', 9, 'sess-order-17', 'product', 8, 'tiktok', 'flash_sale_thang', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:49:00')),
(86, 'begin_checkout', 9, 'sess-order-17', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:52:00')),
(87, 'page_view', 7, 'sess-order-18', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:40:00')),
(88, 'product_view', 7, 'sess-order-18', 'product', 4, 'email', 'nhac_mua_lai', 'mobile', '/products/san-pham-mau-04', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:43:00')),
(89, 'search', 7, 'sess-order-18', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:46:00')),
(90, 'add_to_cart', 7, 'sess-order-18', 'product', 4, 'email', 'nhac_mua_lai', 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:49:00')),
(91, 'begin_checkout', 7, 'sess-order-18', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:52:00')),
(92, 'page_view', 10, 'sess-order-19', NULL, NULL, NULL, NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:40:00')),
(93, 'product_view', 10, 'sess-order-19', 'product', 5, NULL, NULL, 'desktop', '/products/san-pham-mau-05', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:43:00')),
(94, 'search', 10, 'sess-order-19', NULL, NULL, NULL, NULL, 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:46:00')),
(95, 'add_to_cart', 10, 'sess-order-19', 'product', 5, NULL, NULL, 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:49:00')),
(96, 'begin_checkout', 10, 'sess-order-19', NULL, NULL, NULL, NULL, 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:52:00')),
(97, 'page_view', 11, 'sess-order-20', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:40:00')),
(98, 'product_view', 11, 'sess-order-20', 'product', 2, 'facebook', 'tet_suc_khoe', 'mobile', '/products/san-pham-mau-02', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:43:00')),
(99, 'search', 11, 'sess-order-20', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:46:00')),
(100, 'add_to_cart', 11, 'sess-order-20', 'product', 2, 'facebook', 'tet_suc_khoe', 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:49:00')),
(101, 'begin_checkout', 11, 'sess-order-20', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL 0 DAY, '08:52:00')),
(102, 'page_view', NULL, 'sess-visit-1', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -1 DAY, '20:00:00')),
(103, 'page_view', NULL, 'sess-visit-2', NULL, NULL, 'google', NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -2 DAY, '20:00:00')),
(104, 'page_view', NULL, 'sess-visit-3', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '20:00:00')),
(105, 'product_view', NULL, 'sess-visit-3', 'product', 3, 'tiktok', 'flash_sale_thang', 'mobile', '/products/san-pham-mau-03', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '20:03:00')),
(106, 'page_view', NULL, 'sess-visit-4', NULL, NULL, 'email', 'nhac_mua_lai', 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -4 DAY, '20:00:00')),
(107, 'product_view', NULL, 'sess-visit-4', 'product', 4, 'email', 'nhac_mua_lai', 'tablet', '/products/san-pham-mau-04', '{}', TIMESTAMP(@today + INTERVAL -4 DAY, '20:03:00')),
(108, 'page_view', NULL, 'sess-visit-5', NULL, NULL, NULL, NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:00:00')),
(109, 'product_view', NULL, 'sess-visit-5', 'product', 5, NULL, NULL, 'mobile', '/products/san-pham-mau-05', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:03:00')),
(110, 'search', NULL, 'sess-visit-5', NULL, NULL, NULL, NULL, 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:06:00')),
(111, 'page_view', NULL, 'sess-visit-6', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -6 DAY, '20:00:00')),
(112, 'product_view', NULL, 'sess-visit-6', 'product', 6, 'facebook', 'tet_suc_khoe', 'desktop', '/products/san-pham-mau-06', '{}', TIMESTAMP(@today + INTERVAL -6 DAY, '20:03:00')),
(113, 'search', NULL, 'sess-visit-6', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -6 DAY, '20:06:00')),
(114, 'add_to_cart', NULL, 'sess-visit-6', 'product', 6, 'facebook', 'tet_suc_khoe', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -6 DAY, '20:09:00')),
(115, 'page_view', NULL, 'sess-visit-7', NULL, NULL, 'google', NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '20:00:00')),
(116, 'product_view', NULL, 'sess-visit-7', 'product', 7, 'google', NULL, 'mobile', '/products/san-pham-mau-07', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '20:03:00')),
(117, 'search', NULL, 'sess-visit-7', NULL, NULL, 'google', NULL, 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -7 DAY, '20:06:00')),
(118, 'add_to_cart', NULL, 'sess-visit-7', 'product', 7, 'google', NULL, 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -7 DAY, '20:09:00')),
(119, 'begin_checkout', NULL, 'sess-visit-7', NULL, NULL, 'google', NULL, 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '20:12:00')),
(120, 'page_view', NULL, 'sess-visit-8', NULL, NULL, 'tiktok', 'flash_sale_thang', 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -8 DAY, '20:00:00')),
(121, 'page_view', NULL, 'sess-visit-9', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -9 DAY, '20:00:00')),
(122, 'page_view', NULL, 'sess-visit-10', NULL, NULL, NULL, NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -10 DAY, '20:00:00')),
(123, 'product_view', NULL, 'sess-visit-10', 'product', 10, NULL, NULL, 'desktop', '/products/san-pham-mau-10', '{}', TIMESTAMP(@today + INTERVAL -10 DAY, '20:03:00')),
(124, 'page_view', NULL, 'sess-visit-11', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -11 DAY, '20:00:00')),
(125, 'product_view', NULL, 'sess-visit-11', 'product', 11, 'facebook', 'tet_suc_khoe', 'mobile', '/products/san-pham-mau-11', '{}', TIMESTAMP(@today + INTERVAL -11 DAY, '20:03:00')),
(126, 'page_view', NULL, 'sess-visit-12', NULL, NULL, 'google', NULL, 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -12 DAY, '20:00:00')),
(127, 'product_view', NULL, 'sess-visit-12', 'product', 12, 'google', NULL, 'tablet', '/products/san-pham-mau-12', '{}', TIMESTAMP(@today + INTERVAL -12 DAY, '20:03:00')),
(128, 'search', NULL, 'sess-visit-12', NULL, NULL, 'google', NULL, 'tablet', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -12 DAY, '20:06:00')),
(129, 'page_view', NULL, 'sess-visit-13', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -13 DAY, '20:00:00')),
(130, 'product_view', NULL, 'sess-visit-13', 'product', 1, 'tiktok', 'flash_sale_thang', 'mobile', '/products/san-pham-mau-01', '{}', TIMESTAMP(@today + INTERVAL -13 DAY, '20:03:00')),
(131, 'search', NULL, 'sess-visit-13', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -13 DAY, '20:06:00')),
(132, 'add_to_cart', NULL, 'sess-visit-13', 'product', 1, 'tiktok', 'flash_sale_thang', 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -13 DAY, '20:09:00')),
(133, 'page_view', NULL, 'sess-visit-14', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -14 DAY, '20:00:00')),
(134, 'product_view', NULL, 'sess-visit-14', 'product', 2, 'email', 'nhac_mua_lai', 'desktop', '/products/san-pham-mau-02', '{}', TIMESTAMP(@today + INTERVAL -14 DAY, '20:03:00')),
(135, 'search', NULL, 'sess-visit-14', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -14 DAY, '20:06:00')),
(136, 'add_to_cart', NULL, 'sess-visit-14', 'product', 2, 'email', 'nhac_mua_lai', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -14 DAY, '20:09:00')),
(137, 'begin_checkout', NULL, 'sess-visit-14', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -14 DAY, '20:12:00')),
(138, 'page_view', NULL, 'sess-visit-15', NULL, NULL, NULL, NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -15 DAY, '20:00:00')),
(139, 'page_view', NULL, 'sess-visit-16', NULL, NULL, 'facebook', 'tet_suc_khoe', 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -16 DAY, '20:00:00')),
(140, 'page_view', NULL, 'sess-visit-17', NULL, NULL, 'google', NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -17 DAY, '20:00:00')),
(141, 'product_view', NULL, 'sess-visit-17', 'product', 5, 'google', NULL, 'mobile', '/products/san-pham-mau-05', '{}', TIMESTAMP(@today + INTERVAL -17 DAY, '20:03:00')),
(142, 'page_view', NULL, 'sess-visit-18', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -18 DAY, '20:00:00')),
(143, 'product_view', NULL, 'sess-visit-18', 'product', 6, 'tiktok', 'flash_sale_thang', 'desktop', '/products/san-pham-mau-06', '{}', TIMESTAMP(@today + INTERVAL -18 DAY, '20:03:00')),
(144, 'page_view', NULL, 'sess-visit-19', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -19 DAY, '20:00:00')),
(145, 'product_view', NULL, 'sess-visit-19', 'product', 7, 'email', 'nhac_mua_lai', 'mobile', '/products/san-pham-mau-07', '{}', TIMESTAMP(@today + INTERVAL -19 DAY, '20:03:00')),
(146, 'search', NULL, 'sess-visit-19', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -19 DAY, '20:06:00')),
(147, 'page_view', NULL, 'sess-visit-20', NULL, NULL, NULL, NULL, 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -20 DAY, '20:00:00')),
(148, 'product_view', NULL, 'sess-visit-20', 'product', 8, NULL, NULL, 'tablet', '/products/san-pham-mau-08', '{}', TIMESTAMP(@today + INTERVAL -20 DAY, '20:03:00')),
(149, 'search', NULL, 'sess-visit-20', NULL, NULL, NULL, NULL, 'tablet', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -20 DAY, '20:06:00')),
(150, 'add_to_cart', NULL, 'sess-visit-20', 'product', 8, NULL, NULL, 'tablet', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -20 DAY, '20:09:00')),
(151, 'page_view', NULL, 'sess-visit-21', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -21 DAY, '20:00:00')),
(152, 'product_view', NULL, 'sess-visit-21', 'product', 9, 'facebook', 'tet_suc_khoe', 'mobile', '/products/san-pham-mau-09', '{}', TIMESTAMP(@today + INTERVAL -21 DAY, '20:03:00')),
(153, 'search', NULL, 'sess-visit-21', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -21 DAY, '20:06:00')),
(154, 'add_to_cart', NULL, 'sess-visit-21', 'product', 9, 'facebook', 'tet_suc_khoe', 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -21 DAY, '20:09:00')),
(155, 'begin_checkout', NULL, 'sess-visit-21', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -21 DAY, '20:12:00')),
(156, 'page_view', NULL, 'sess-visit-22', NULL, NULL, 'google', NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -22 DAY, '20:00:00')),
(157, 'page_view', NULL, 'sess-visit-23', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -23 DAY, '20:00:00')),
(158, 'page_view', NULL, 'sess-visit-24', NULL, NULL, 'email', 'nhac_mua_lai', 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -24 DAY, '20:00:00')),
(159, 'product_view', NULL, 'sess-visit-24', 'product', 12, 'email', 'nhac_mua_lai', 'tablet', '/products/san-pham-mau-12', '{}', TIMESTAMP(@today + INTERVAL -24 DAY, '20:03:00')),
(160, 'page_view', NULL, 'sess-visit-25', NULL, NULL, NULL, NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -25 DAY, '20:00:00')),
(161, 'product_view', NULL, 'sess-visit-25', 'product', 1, NULL, NULL, 'mobile', '/products/san-pham-mau-01', '{}', TIMESTAMP(@today + INTERVAL -25 DAY, '20:03:00')),
(162, 'page_view', NULL, 'sess-visit-26', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -26 DAY, '20:00:00')),
(163, 'product_view', NULL, 'sess-visit-26', 'product', 2, 'facebook', 'tet_suc_khoe', 'desktop', '/products/san-pham-mau-02', '{}', TIMESTAMP(@today + INTERVAL -26 DAY, '20:03:00')),
(164, 'search', NULL, 'sess-visit-26', NULL, NULL, 'facebook', 'tet_suc_khoe', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -26 DAY, '20:06:00')),
(165, 'page_view', NULL, 'sess-visit-27', NULL, NULL, 'google', NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -27 DAY, '20:00:00')),
(166, 'product_view', NULL, 'sess-visit-27', 'product', 3, 'google', NULL, 'mobile', '/products/san-pham-mau-03', '{}', TIMESTAMP(@today + INTERVAL -27 DAY, '20:03:00')),
(167, 'search', NULL, 'sess-visit-27', NULL, NULL, 'google', NULL, 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -27 DAY, '20:06:00')),
(168, 'add_to_cart', NULL, 'sess-visit-27', 'product', 3, 'google', NULL, 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -27 DAY, '20:09:00')),
(169, 'page_view', NULL, 'sess-visit-28', NULL, NULL, 'tiktok', 'flash_sale_thang', 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -28 DAY, '20:00:00')),
(170, 'product_view', NULL, 'sess-visit-28', 'product', 4, 'tiktok', 'flash_sale_thang', 'tablet', '/products/san-pham-mau-04', '{}', TIMESTAMP(@today + INTERVAL -28 DAY, '20:03:00')),
(171, 'search', NULL, 'sess-visit-28', NULL, NULL, 'tiktok', 'flash_sale_thang', 'tablet', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -28 DAY, '20:06:00')),
(172, 'add_to_cart', NULL, 'sess-visit-28', 'product', 4, 'tiktok', 'flash_sale_thang', 'tablet', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -28 DAY, '20:09:00')),
(173, 'begin_checkout', NULL, 'sess-visit-28', NULL, NULL, 'tiktok', 'flash_sale_thang', 'tablet', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -28 DAY, '20:12:00')),
(174, 'page_view', NULL, 'sess-visit-29', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -29 DAY, '20:00:00')),
(175, 'page_view', NULL, 'sess-visit-30', NULL, NULL, NULL, NULL, 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -30 DAY, '20:00:00')),
(176, 'page_view', NULL, 'sess-visit-31', NULL, NULL, 'facebook', 'tet_suc_khoe', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -1 DAY, '20:00:00')),
(177, 'product_view', NULL, 'sess-visit-31', 'product', 7, 'facebook', 'tet_suc_khoe', 'mobile', '/products/san-pham-mau-07', '{}', TIMESTAMP(@today + INTERVAL -1 DAY, '20:03:00')),
(178, 'page_view', NULL, 'sess-visit-32', NULL, NULL, 'google', NULL, 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -2 DAY, '20:00:00')),
(179, 'product_view', NULL, 'sess-visit-32', 'product', 8, 'google', NULL, 'tablet', '/products/san-pham-mau-08', '{}', TIMESTAMP(@today + INTERVAL -2 DAY, '20:03:00')),
(180, 'page_view', NULL, 'sess-visit-33', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '20:00:00')),
(181, 'product_view', NULL, 'sess-visit-33', 'product', 9, 'tiktok', 'flash_sale_thang', 'mobile', '/products/san-pham-mau-09', '{}', TIMESTAMP(@today + INTERVAL -3 DAY, '20:03:00')),
(182, 'search', NULL, 'sess-visit-33', NULL, NULL, 'tiktok', 'flash_sale_thang', 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -3 DAY, '20:06:00')),
(183, 'page_view', NULL, 'sess-visit-34', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -4 DAY, '20:00:00')),
(184, 'product_view', NULL, 'sess-visit-34', 'product', 10, 'email', 'nhac_mua_lai', 'desktop', '/products/san-pham-mau-10', '{}', TIMESTAMP(@today + INTERVAL -4 DAY, '20:03:00')),
(185, 'search', NULL, 'sess-visit-34', NULL, NULL, 'email', 'nhac_mua_lai', 'desktop', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -4 DAY, '20:06:00')),
(186, 'add_to_cart', NULL, 'sess-visit-34', 'product', 10, 'email', 'nhac_mua_lai', 'desktop', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -4 DAY, '20:09:00')),
(187, 'page_view', NULL, 'sess-visit-35', NULL, NULL, NULL, NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:00:00')),
(188, 'product_view', NULL, 'sess-visit-35', 'product', 11, NULL, NULL, 'mobile', '/products/san-pham-mau-11', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:03:00')),
(189, 'search', NULL, 'sess-visit-35', NULL, NULL, NULL, NULL, 'mobile', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:06:00')),
(190, 'add_to_cart', NULL, 'sess-visit-35', 'product', 11, NULL, NULL, 'mobile', '/cart', '{"quantity": 1}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:09:00')),
(191, 'begin_checkout', NULL, 'sess-visit-35', NULL, NULL, NULL, NULL, 'mobile', '/checkout', '{}', TIMESTAMP(@today + INTERVAL -5 DAY, '20:12:00')),
(192, 'page_view', NULL, 'sess-visit-36', NULL, NULL, 'facebook', 'tet_suc_khoe', 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -6 DAY, '20:00:00')),
(193, 'page_view', NULL, 'sess-visit-37', NULL, NULL, 'google', NULL, 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -7 DAY, '20:00:00')),
(194, 'page_view', NULL, 'sess-visit-38', NULL, NULL, 'tiktok', 'flash_sale_thang', 'desktop', '/', '{}', TIMESTAMP(@today + INTERVAL -8 DAY, '20:00:00')),
(195, 'product_view', NULL, 'sess-visit-38', 'product', 2, 'tiktok', 'flash_sale_thang', 'desktop', '/products/san-pham-mau-02', '{}', TIMESTAMP(@today + INTERVAL -8 DAY, '20:03:00')),
(196, 'page_view', NULL, 'sess-visit-39', NULL, NULL, 'email', 'nhac_mua_lai', 'mobile', '/', '{}', TIMESTAMP(@today + INTERVAL -9 DAY, '20:00:00')),
(197, 'product_view', NULL, 'sess-visit-39', 'product', 3, 'email', 'nhac_mua_lai', 'mobile', '/products/san-pham-mau-03', '{}', TIMESTAMP(@today + INTERVAL -9 DAY, '20:03:00')),
(198, 'page_view', NULL, 'sess-visit-40', NULL, NULL, NULL, NULL, 'tablet', '/', '{}', TIMESTAMP(@today + INTERVAL -10 DAY, '20:00:00')),
(199, 'product_view', NULL, 'sess-visit-40', 'product', 4, NULL, NULL, 'tablet', '/products/san-pham-mau-04', '{}', TIMESTAMP(@today + INTERVAL -10 DAY, '20:03:00')),
(200, 'search', NULL, 'sess-visit-40', NULL, NULL, NULL, NULL, 'tablet', '/search', '{"keyword": "vitamin"}', TIMESTAMP(@today + INTERVAL -10 DAY, '20:06:00'));

-- ===== audit_logs =====
INSERT INTO audit_logs (id, user_id, action, entity_type, entity_id, ip_address, user_agent, created_at) VALUES
(1, 1, 'login_success', 'user', 1, '192.0.2.10', 'Demo browser', TIMESTAMP(@today + INTERVAL -1 DAY, '22:00:00')),
(2, 6, 'login_failed', 'user', 6, '192.0.2.10', 'Demo browser', TIMESTAMP(@today + INTERVAL -4 DAY, '22:00:00')),
(3, 15, 'login_failed', 'user', 15, '192.0.2.10', 'Demo browser', TIMESTAMP(@today + INTERVAL -2 DAY, '22:00:00')),
(4, 15, 'login_failed', 'user', 15, '192.0.2.10', 'Demo browser', TIMESTAMP(@today + INTERVAL -2 DAY, '22:00:00')),
(5, 15, 'account_locked', 'user', 15, '192.0.2.10', 'Demo browser', TIMESTAMP(@today + INTERVAL -2 DAY, '22:00:00')),
(6, 1, 'suspicious_payment', 'payment', 1, '192.0.2.10', 'Demo browser', TIMESTAMP(@today + INTERVAL -6 DAY, '22:00:00'));

-- ===== diseases =====
INSERT INTO diseases (id, parent_id, icd10_code, name, slug, summary, is_chronic, display_order) VALUES
(7, 1, 'I10', 'Tăng huyết áp', 'tang-huyet-ap', 'Nội dung mẫu.', TRUE, 1),
(8, 2, 'E11', 'Đái tháo đường típ 2', 'dai-thao-duong-tip-2', 'Nội dung mẫu.', TRUE, 1);

-- ===== articles =====
INSERT INTO articles (id, disease_id, author_id, reviewed_by, article_type, title, slug, excerpt, content, medical_disclaimer, reading_time_minutes, view_count, status, submitted_at, reviewed_at, published_at, next_review_date) VALUES
(1, 7, 1, 2, 'disease_guide', 'Tìm hiểu về tăng huyết áp', 'bai-viet-mau-1', 'Bài viết mẫu.', 'Nội dung mẫu để kiểm thử giao diện.', 'Chỉ mang tính tham khảo, không thay thế chẩn đoán của bác sĩ.', 3, 100, 'published', TIMESTAMP(@today + INTERVAL -40 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -38 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -37 DAY, '09:00:00'), @today + INTERVAL 180 DAY),
(2, 8, 1, 2, 'disease_guide', 'Tìm hiểu về đái tháo đường típ 2', 'bai-viet-mau-2', 'Bài viết mẫu.', 'Nội dung mẫu để kiểm thử giao diện.', 'Chỉ mang tính tham khảo, không thay thế chẩn đoán của bác sĩ.', 3, 200, 'published', TIMESTAMP(@today + INTERVAL -40 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -38 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -37 DAY, '09:00:00'), @today + INTERVAL 180 DAY),
(3, NULL, 1, 2, 'ingredient_guide', 'Vitamin C là gì', 'bai-viet-mau-3', 'Bài viết mẫu.', 'Nội dung mẫu để kiểm thử giao diện.', 'Chỉ mang tính tham khảo, không thay thế chẩn đoán của bác sĩ.', 3, 300, 'published', TIMESTAMP(@today + INTERVAL -40 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -38 DAY, '09:00:00'), TIMESTAMP(@today + INTERVAL -37 DAY, '09:00:00'), @today + INTERVAL 180 DAY),
(4, 6, 1, NULL, 'health_tip', 'Chăm sóc da khi bị dị ứng', 'bai-viet-mau-4', 'Bài viết mẫu.', 'Nội dung mẫu để kiểm thử giao diện.', 'Chỉ mang tính tham khảo, không thay thế chẩn đoán của bác sĩ.', 3, 0, 'draft', NULL, NULL, NULL, NULL);

-- ===== article_products =====
INSERT INTO article_products (id, article_id, product_id, relation_type, display_order) VALUES
(1, 1, 4, 'mentioned', 0),
(2, 1, 11, 'related_device', 1),
(3, 2, 5, 'mentioned', 0),
(4, 3, 7, 'mentioned', 0),
(5, 4, 2, 'mentioned', 0);

-- ===== article_ingredients =====
INSERT INTO article_ingredients (id, article_id, ingredient_id, is_primary) VALUES
(1, 1, 4, TRUE),
(2, 2, 5, TRUE),
(3, 3, 7, TRUE),
(4, 4, 2, TRUE);

COMMIT;
