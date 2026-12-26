# Thống kê Mô tả Bộ Dữ liệu Mô phỏng (F1 Online Pharmacy – TV3)

- **Script sinh dữ liệu:** `database/dataset/generate_full_seed.py` (Random seed: `20260430`)
- **File SQL đầu ra:** `database/seeders/seed_full.sql` (tương thích 100% `database/schema.sql` v2.1 – 43 bảng)
- **Khoảng thời gian mô phỏng:** 180 ngày (~6 tháng gần nhất, neo động theo `CURDATE()`)
- **Tổng doanh thu đơn hoàn tất (`completed`):** 112,726,050 VNĐ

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
| 15 | `inventory_transactions` | 1,187 |
| 16 | `carts` | 12 |
| 17 | `cart_items` | 15 |
| 18 | `vouchers` | 8 |
| 19 | `voucher_categories` | 14 |
| 20 | `orders` | 360 |
| 21 | `order_items` | 581 |
| 22 | `order_item_batches` | 525 |
| 23 | `order_status_histories` | 720 |
| 24 | `prescriptions` | 80 |
| 25 | `prescription_items` | 80 |
| 26 | `prescription_reviews` | 80 |
| 27 | `payments` | 342 |
| 28 | `inventory_reservations` | 324 |
| 29 | `inventory_reservation_items` | 525 |
| 30 | `pickup_records` | 312 |
| 31 | `pickup_record_items` | 502 |
| 32 | `voucher_redemptions` | 56 |
| 33 | `product_reviews` | 120 |
| 34 | `chat_conversations` | 96 |
| 35 | `chat_messages` | 288 |
| 36 | `medication_reminders` | 40 |
| 37 | `reminder_logs` | 124 |
| 38 | `activity_logs` | 4,712 |
| 39 | `audit_logs` | 188 |
| 40 | `diseases` | 12 |
| 41 | `articles` | 16 |
| 42 | `article_products` | 38 |
| 43 | `article_ingredients` | 15 |
| | **Tổng cộng** | **11,972** |

## 2. Phân bố đơn hàng theo trạng thái (`orders`)
| Trạng thái | Số đơn |
|---|---:|
| `completed` | 293 |
| `cancelled` | 36 |
| `refunded` | 15 |
| `expired` | 11 |
| `ready_for_pickup` | 4 |
| `approved` | 1 |

## 3. Phân bố đơn hàng theo nguồn UTM / Kênh (`orders`)
| Nguồn (`utm_source` / Kênh) | Số đơn |
|---|---:|
| `google` | 98 |
| `counter` | 74 |
| `facebook` | 74 |
| `tiktok` | 54 |
| `direct` | 36 |
| `email` | 24 |

## 4. Phễu sự kiện hành vi (`activity_logs`)
| Loại sự kiện (`event_type`) | Số bản ghi |
|---|---:|
| `page_view` | 1,805 |
| `search` | 581 |
| `product_view` | 1,095 |
| `add_to_cart` | 582 |
| `begin_checkout` | 363 |
| `purchase` | 286 |

## 5. Phân bố Aging lô thuốc (`product_batches`)
| Nhóm hạn sử dụng | Số lô |
|---|---:|
| > 180 ngày (An toàn) | 64 |
| <= 0 ngày (Đã hết hạn) | 10 |
| 31–90 ngày (Cảnh báo cận date) | 22 |
| 1–30 ngày (Cận date khẩn) | 16 |
| 91–180 ngày (Trung bình) | 23 |

## 6. Sự kiện giám sát an toàn (`audit_logs`)
| Hành động (`action`) | Số bản ghi |
|---|---:|
| `login_success` | 110 |
| `login_failed` | 63 |
| `suspicious_payment` | 12 |
| `account_locked` | 3 |
