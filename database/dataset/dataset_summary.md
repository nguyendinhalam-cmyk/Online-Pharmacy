# Thống kê Mô tả Bộ Dữ liệu Mô phỏng (F1 Online Pharmacy – TV3)

- **Script sinh dữ liệu:** `database/dataset/generate_full_seed.py` (Random seed: `20260430`)
- **File SQL đầu ra:** `database/seeders/seed_full.sql` (tương thích 100% `database/schema.sql` v2.1 – 43 bảng)
- **Khoảng thời gian mô phỏng:** 180 ngày (~6 tháng, cố định ngày mốc `2027-01-02` để số liệu ổn định giữa báo cáo và buổi bảo vệ)
- **Tổng doanh thu đơn hoàn tất (`completed`):** 120,813,250 VNĐ

## 1. Số lượng bản ghi theo 43 bảng
| STT | Bảng | Số bản ghi |
|---:|---|---:|
| 1 | `roles` | 4 |
| 2 | `categories` | 4 |
| 3 | `system_settings` | 4 |
| 4 | `users` | 60 |
| 5 | `pharmacist_profiles` | 4 |
| 6 | `manufacturers` | 8 |
| 7 | `products` | 64 |
| 8 | `ingredients` | 49 |
| 9 | `product_ingredients` | 53 |
| 10 | `product_images` | 64 |
| 11 | `suppliers` | 4 |
| 12 | `purchase_receipts` | 12 |
| 13 | `product_batches` | 135 |
| 14 | `purchase_receipt_items` | 135 |
| 15 | `inventory_transactions` | 1,209 |
| 16 | `carts` | 12 |
| 17 | `cart_items` | 20 |
| 18 | `vouchers` | 8 |
| 19 | `voucher_categories` | 12 |
| 20 | `orders` | 360 |
| 21 | `order_items` | 582 |
| 22 | `order_item_batches` | 534 |
| 23 | `order_status_histories` | 719 |
| 24 | `prescriptions` | 91 |
| 25 | `prescription_items` | 91 |
| 26 | `prescription_reviews` | 91 |
| 27 | `payments` | 349 |
| 28 | `inventory_reservations` | 326 |
| 29 | `inventory_reservation_items` | 534 |
| 30 | `pickup_records` | 322 |
| 31 | `pickup_record_items` | 529 |
| 32 | `voucher_redemptions` | 70 |
| 33 | `product_reviews` | 120 |
| 34 | `chat_conversations` | 96 |
| 35 | `chat_messages` | 288 |
| 36 | `medication_reminders` | 40 |
| 37 | `reminder_logs` | 115 |
| 38 | `activity_logs` | 4,702 |
| 39 | `audit_logs` | 188 |
| 40 | `diseases` | 12 |
| 41 | `articles` | 16 |
| 42 | `article_products` | 38 |
| 43 | `article_ingredients` | 15 |
| | **Tổng cộng** | **12,089** |

## 2. Phân bố đơn hàng theo trạng thái (`orders`)
| Trạng thái | Số đơn |
|---|---:|
| `completed` | 310 |
| `cancelled` | 33 |
| `refunded` | 12 |
| `expired` | 2 |
| `approved` | 2 |
| `pending` | 1 |

## 3. Phân bố đơn hàng theo nguồn UTM / Kênh (`orders`)
| Nguồn (`utm_source` / Kênh) | Số đơn |
|---|---:|
| `google` | 102 |
| `counter` | 76 |
| `facebook` | 57 |
| `tiktok` | 54 |
| `direct` | 40 |
| `email` | 31 |

## 4. Phễu sự kiện hành vi (`activity_logs`)
| Loại sự kiện (`event_type`) | Số bản ghi |
|---|---:|
| `page_view` | 1,803 |
| `search` | 581 |
| `product_view` | 1,094 |
| `add_to_cart` | 580 |
| `begin_checkout` | 360 |
| `purchase` | 284 |

## 5. Phân bố Aging lô thuốc (`product_batches`)
| Nhóm hạn sử dụng | Số lô |
|---|---:|
| > 180 ngày (An toàn) | 64 |
| 31–90 ngày (Cảnh báo cận date) | 22 |
| 1–30 ngày (Cận date khẩn) | 16 |
| <= 0 ngày (Đã hết hạn) | 10 |
| 91–180 ngày (Trung bình) | 23 |

## 6. Sự kiện giám sát an toàn (`audit_logs`)
| Hành động (`action`) | Số bản ghi |
|---|---:|
| `login_success` | 110 |
| `login_failed` | 63 |
| `suspicious_payment` | 12 |
| `account_locked` | 3 |
