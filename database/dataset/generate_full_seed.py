#!/usr/bin/env python3
"""
F1 Online Pharmacy – Full 6-Month Synthetic Seed Data Generator (TV3)
Generates:
  1) database/seeders/seed_full.sql  (MySQL 8.0.16+, relative to CURDATE(), 43 tables)
  2) database/dataset/dataset_summary.md (Descriptive statistics for Report Chapter 3)

Usage:
  python database/dataset/generate_full_seed.py
"""

from __future__ import annotations

import hashlib
import json
import random
from collections import Counter, defaultdict
from pathlib import Path

SEED = 20260430
ANCHOR_DATE = "2027-01-02"  # Fixed snapshot date so report numbers match defense demo 100%
random.seed(SEED)

REPO_ROOT = Path(__file__).resolve().parents[2]
SQL_OUT = REPO_ROOT / "database" / "seeders" / "seed_full.sql"
SUMMARY_OUT = REPO_ROOT / "database" / "dataset" / "dataset_summary.md"

DEMO_PW_HASH = "pbkdf2_sha256$1000000$demoSeedSalt$q4wGf5sVLFkQP7m9K/VKmbwbZaRhahNZdTK/ZAfJyEU="


# ---------- SQL Formatting Helpers ----------
def sql_str(val: str | None) -> str:
    if val is None:
        return "NULL"
    escaped = val.replace("\\", "\\\\").replace("'", "\\'")
    return f"'{escaped}'"


def sql_bool(val: bool) -> str:
    return "TRUE" if val else "FALSE"


def sql_num(val: int | float | None) -> str:
    if val is None:
        return "NULL"
    if isinstance(val, float):
        return f"{val:.2f}"
    return str(val)


def sql_json(obj: dict | list | None) -> str:
    if obj is None:
        return "NULL"
    return sql_str(json.dumps(obj, ensure_ascii=False))


def sql_date(day_offset: int) -> str:
    return f"(@today + INTERVAL {day_offset} DAY)"


def sql_ts(day_offset: int, hour: int = 9, minute: int = 0, second: int = 0) -> str:
    return f"TIMESTAMP(@today + INTERVAL {day_offset} DAY, '{hour:02d}:{minute:02d}:{second:02d}')"


def sql_ts_plus_minutes(day_offset: int, hour: int, minute: int, add_minutes: int) -> str:
    return f"DATE_ADD({sql_ts(day_offset, hour, minute, 0)}, INTERVAL {add_minutes} MINUTE)"


def format_inserts(table: str, columns: list[str], rows: list[tuple], chunk_size: int = 200) -> list[str]:
    if not rows:
        return []
    out = [f"\n-- ===== {table} ({len(rows)} rows) ====="]
    col_str = ", ".join(columns)
    for i in range(0, len(rows), chunk_size):
        chunk = rows[i : i + chunk_size]
        out.append(f"INSERT INTO {table} ({col_str}) VALUES")
        lines = [f"({', '.join(r)})" for r in chunk]
        out.append(",\n".join(lines) + ";")
    return out


# ---------- Reference & Master Data Definitions ----------
PRODUCTS_CATALOG = [
    # (category_id, mfg_id, name, slug, product_type, ingredient, strength, dosage_form, unit, is_chronic, est_days, price, compare_at_price)
    # CAT01: Prescription (16)
    (1, 1, "Amlodipin 5mg", "amlodipin-5mg", "prescription", "Amlodipin", "5 mg", "Viên nén", "Hộp", True, 30, 60000, None),
    (1, 2, "Metformin 500mg", "metformin-500mg", "prescription", "Metformin", "500 mg", "Viên nén bao phim", "Hộp", True, 30, 75000, None),
    (1, 3, "Amoxicillin 500mg", "amoxicillin-500mg", "prescription", "Amoxicillin", "500 mg", "Viên nang cứng", "Hộp", False, 7, 90000, None),
    (1, 4, "Losartan 50mg", "losartan-50mg", "prescription", "Losartan", "50 mg", "Viên nén bao phim", "Hộp", True, 30, 95000, None),
    (1, 5, "Atorvastatin 20mg", "atorvastatin-20mg", "prescription", "Atorvastatin", "20 mg", "Viên nén bao phim", "Hộp", True, 30, 135000, None),
    (1, 6, "Glimepirid 2mg", "glimepirid-2mg", "prescription", "Glimepirid", "2 mg", "Viên nén", "Hộp", True, 30, 88000, None),
    (1, 1, "Bisoprolol 5mg", "bisoprolol-5mg", "prescription", "Bisoprolol", "5 mg", "Viên nén bao phim", "Hộp", True, 30, 110000, None),
    (1, 2, "Cefuroxim 500mg", "cefuroxim-500mg", "prescription", "Cefuroxim", "500 mg", "Viên nén bao phim", "Hộp", False, 7, 145000, None),
    (1, 3, "Azithromycin 500mg", "azithromycin-500mg", "prescription", "Azithromycin", "500 mg", "Viên nén bao phim", "Hộp", False, 5, 125000, None),
    (1, 4, "Esomeprazol 40mg", "esomeprazol-40mg", "prescription", "Esomeprazol", "40 mg", "Viên nang kháng dịch vị", "Hộp", False, 14, 165000, None),
    (1, 5, "Salbutamol 100mcg (Bình xịt)", "salbutamol-100mcg", "prescription", "Salbutamol", "100 mcg/liều", "Hỗn dịch xịt định liều", "Bình", True, 60, 140000, None),
    (1, 6, "Celecoxib 200mg", "celecoxib-200mg", "prescription", "Celecoxib", "200 mg", "Viên nang cứng", "Hộp", False, 10, 115000, None),
    (1, 7, "Clopidogrel 75mg", "clopidogrel-75mg", "prescription", "Clopidogrel", "75 mg", "Viên nén bao phim", "Hộp", True, 30, 185000, None),
    (1, 8, "Rosuvastatin 10mg", "rosuvastatin-10mg", "prescription", "Rosuvastatin", "10 mg", "Viên nén bao phim", "Hộp", True, 30, 175000, None),
    (1, 1, "Levofloxacin 500mg", "levofloxacin-500mg", "prescription", "Levofloxacin", "500 mg", "Viên nén bao phim", "Hộp", False, 7, 130000, None),
    (1, 2, "Montelukast 10mg", "montelukast-10mg", "prescription", "Montelukast", "10 mg", "Viên nén bao phim", "Hộp", True, 30, 155000, None),
    # CAT02: OTC (18)
    (2, 1, "Paracetamol 500mg", "paracetamol-500mg", "otc", "Paracetamol", "500 mg", "Viên nén", "Hộp", False, 5, 25000, None),
    (2, 2, "Loratadin 10mg", "loratadin-10mg", "otc", "Loratadin", "10 mg", "Viên nén", "Hộp", False, 10, 35000, None),
    (2, 3, "Oresol bù nước điện giải", "oresol-bu-nuoc", "otc", "Natri clorid", "2,6 g/L", "Bột pha dung dịch uống", "Hộp", False, 3, 30000, None),
    (2, 4, "Paracetamol 500mg Sủi", "paracetamol-500mg-sui", "otc", "Paracetamol", "500 mg", "Viên nén sủi bọt", "Tuýp", False, 5, 48000, 55000),
    (2, 5, "Cetirizin 10mg", "cetirizin-10mg", "otc", "Cetirizin", "10 mg", "Viên nén bao phim", "Hộp", False, 10, 42000, None),
    (2, 6, "Acetylcystein 200mg", "acetylcystein-200mg", "otc", "Acetylcystein", "200 mg", "Gói bột pha uống", "Hộp", False, 7, 65000, None),
    (2, 7, "Ambroxol 30mg", "ambroxol-30mg", "otc", "Ambroxol", "30 mg", "Viên nén", "Hộp", False, 7, 38000, None),
    (2, 8, "Diosmectit 3g (Hỗ trợ tiêu chảy)", "diosmectit-3g", "otc", "Diosmectit", "3 g", "Bột pha hỗn dịch uống", "Hộp", False, 5, 115000, 128000),
    (2, 1, "Nhôm hydroxyd + Magnesi (Kháng acid)", "khang-acid-da-day", "otc", "Nhôm hydroxyd", "400 mg", "Hỗn dịch uống", "Hộp", False, 10, 85000, None),
    (2, 2, "Nước muối sinh lý NaCl 0,9% nhỏ mắt", "nacl-09-nho-mat", "otc", "Natri clorid", "0,9%", "Dung dịch nhỏ mắt", "Chai", False, 15, 18000, None),
    (2, 3, "Nước biển sâu xịt mũi 70ml", "nuoc-bien-sau-xit-mui", "otc", "Natri clorid", "0,9%", "Dung dịch xịt mũi", "Chai", False, 30, 52000, 60000),
    (2, 4, "Berberin 100mg", "berberin-100mg", "otc", "Berberin", "100 mg", "Viên nén bao đường", "Lọ", False, 7, 32000, None),
    (2, 5, "Ibuprofen 400mg", "ibuprofen-400mg", "otc", "Ibuprofen", "400 mg", "Viên nén bao phim", "Hộp", False, 5, 58000, None),
    (2, 6, "Viên ngậm ho thảo dược mật ong", "vien-ngam-ho-thao-duoc", "otc", "Menthol", "5 mg", "Viên ngậm", "Hộp", False, 10, 45000, None),
    (2, 7, "Gel bôi giảm đau cơ khớp Diclofenac 1%", "gel-diclofenac-1", "otc", "Diclofenac", "1%", "Gel bôi ngoài da", "Tuýp", False, 14, 78000, 89000),
    (2, 8, "Kem bôi dịu da Panthenol 5%", "kem-panthenol-5", "otc", "Dexpanthenol", "5%", "Kem bôi da", "Tuýp", False, 20, 68000, None),
    (2, 1, "Dung dịch sát khuẩn Povidon Iod 10%", "povidon-iod-10", "otc", "Povidon iod", "10%", "Dung dịch dùng ngoài", "Chai", False, 30, 28000, None),
    (2, 2, "Men vi sinh Bacillus clausii (20 ống)", "men-vi-sinh-bacillus", "otc", "Bacillus clausii", "2 tỷ bào tử", "Hỗn dịch uống", "Hộp", False, 10, 155000, 175000),
    # CAT03: Supplements (16)
    (3, 1, "Vitamin C 500mg", "vitamin-c-500mg", "supplement", "Acid ascorbic", "500 mg", "Viên nén bao phim", "Hộp", False, 30, 120000, 144000),
    (3, 2, "Canxi + Vitamin D3", "canxi-vitamin-d3", "supplement", "Canxi carbonat", "600 mg", "Viên nén", "Hộp", False, 30, 180000, 210000),
    (3, 3, "Omega-3 1000mg Dầu cá tinh khiết", "omega-3-1000mg", "supplement", "Dầu cá", "1000 mg", "Viên nang mềm", "Hộp", False, 60, 250000, 300000),
    (3, 4, "Vitamin tổng hợp Multivitamin A-Z", "multivitamin-a-z", "supplement", "Acid ascorbic", "Tổng hợp", "Viên nén", "Lọ", False, 30, 220000, 260000),
    (3, 5, "Kẽm Gluconat 70mg tăng đề kháng", "kem-gluconat-70mg", "supplement", "Kẽm gluconat", "70 mg", "Viên nén", "Hộp", False, 30, 95000, None),
    (3, 6, "Glucosamin 1500mg hỗ trợ khớp", "glucosamin-1500mg", "supplement", "Glucosamin", "1500 mg", "Viên nén bao phim", "Lọ", True, 60, 340000, 395000),
    (3, 7, "Viên uống bổ gan Silymarin 140mg", "bo-gan-silymarin-140mg", "supplement", "Silymarin", "140 mg", "Viên nang mềm", "Hộp", False, 30, 195000, 225000),
    (3, 8, "Viên uống bổ mắt Lutein + Zeaxanthin", "bo-mat-lutein", "supplement", "Lutein", "20 mg", "Viên nang mềm", "Lọ", False, 30, 275000, 315000),
    (3, 3, "Magnesi B6 giảm căng thẳng", "magnesi-b6", "supplement", "Magnesi lactat", "470 mg", "Viên nén bao phim", "Hộp", False, 30, 85000, None),
    (3, 4, "Sắt hữu cơ + Acid Folic", "sat-huu-co-acid-folic", "supplement", "Sắt fumarat", "100 mg", "Viên nang", "Hộp", False, 30, 145000, None),
    (3, 5, "Vitamin D3 + K2 nhỏ giọt", "vitamin-d3-k2-nho-giot", "supplement", "Cholecalciferol", "400 IU", "Dung dịch nhỏ giọt", "Chai", False, 60, 260000, 290000),
    (3, 6, "Collagen Peptide 2500mg + Vitamin C", "collagen-peptide-2500mg", "supplement", "Collagen peptide", "2500 mg", "Gói bột hòa tan", "Hộp", False, 30, 420000, 480000),
    (3, 7, "Hoạt huyết Ginkgo Biloba 120mg", "ginkgo-biloba-120mg", "supplement", "Ginkgo biloba", "120 mg", "Viên nang mềm", "Hộp", False, 30, 210000, 245000),
    (3, 8, "Coenzyme Q10 100mg hỗ trợ tim mạch", "coenzyme-q10-100mg", "supplement", "Coenzyme Q10", "100 mg", "Viên nang mềm", "Lọ", True, 30, 380000, 430000),
    (3, 1, "Siro tăng đề kháng Betaglucan cho bé", "siro-betaglucan-cho-be", "supplement", "Betaglucan", "100 mg/5ml", "Siro uống", "Chai", False, 20, 165000, None),
    (3, 2, "Chất xơ hòa tan Inulin hỗ trợ tiêu hóa", "chat-xo-inulin", "supplement", "Inulin", "3 g", "Gói bột", "Hộp", False, 20, 130000, None),
    # CAT04: Healthcare & Medical Devices (14)
    (4, 3, "Nhiệt kế điện tử đầu mềm", "nhiet-ke-dien-tu", "medical_device", None, None, "Thiết bị y tế", "Hộp", False, None, 150000, 175000),
    (4, 8, "Máy đo huyết áp bắp tay tự động", "may-do-huyet-ap-bap-tay", "medical_device", None, None, "Thiết bị y tế", "Hộp", False, None, 850000, 990000),
    (4, 1, "Khẩu trang y tế 4 lớp (50 cái)", "khau-trang-y-te-50-cai", "healthcare", None, None, "Vật tư y tế", "Hộp", False, 25, 45000, 55000),
    (4, 8, "Máy đo đường huyết cá nhân + 10 que thử", "may-do-duong-huyet", "medical_device", None, None, "Thiết bị y tế", "Hộp", False, None, 690000, 780000),
    (4, 8, "Hộp 50 que thử đường huyết", "que-thu-duong-huyet-50", "medical_device", None, None, "Vật tư tiêu hao", "Hộp", True, 50, 290000, None),
    (4, 3, "Máy đo nồng độ oxy máu SpO2 kẹp ngón tay", "may-do-spo2", "medical_device", None, None, "Thiết bị y tế", "Hộp", False, None, 320000, 370000),
    (4, 8, "Máy xông khí dung mũi họng gia đình", "may-xong-khi-dung", "medical_device", None, None, "Thiết bị y tế", "Hộp", False, None, 920000, 1050000),
    (4, 2, "Băng gạc cá nhân thoáng khí (100 miếng)", "bang-gac-ca-nhan-100", "healthcare", None, None, "Vật tư sơ cứu", "Hộp", False, 60, 42000, None),
    (4, 2, "Bông y tế thấm nước tiệt trùng 100g", "bong-y-te-100g", "healthcare", None, None, "Vật tư sơ cứu", "Gói", False, 45, 22000, None),
    (4, 1, "Cồn y tế 70 độ 500ml", "con-y-te-70-do-500ml", "healthcare", "Ethanol", "70%", "Dung dịch sát khuẩn", "Chai", False, 60, 29000, None),
    (4, 4, "Nước súc miệng kháng khuẩn 500ml", "nuoc-suc-khoe-khang-khuan", "healthcare", "Chlorhexidin", "0,12%", "Dung dịch súc miệng", "Chai", False, 30, 89000, 105000),
    (4, 5, "Sữa rửa mặt dịu nhẹ cho da nhạy cảm 200ml", "sua-rua-mat-diu-nhe", "healthcare", None, None, "Dược mỹ phẩm", "Chai", False, 60, 245000, 280000),
    (4, 5, "Kem dưỡng ẩm phục hồi hàng rào da 100ml", "kem-duong-am-phuc-hoi", "healthcare", "Ceramide", "Phức hợp", "Dược mỹ phẩm", "Tuýp", False, 45, 310000, 350000),
    (4, 3, "Nhiệt kế hồng ngoại đo trán không tiếp xúc", "nhiet-ke-hong-ngoai", "medical_device", None, None, "Thiết bị y tế", "Hộp", False, None, 540000, 620000),
]

MANUFACTURERS = [
    (1, "Dược phẩm Mẫu An Khang", "Việt Nam", "KCN Tân Bình, TP.HCM", "https://ankhang-demo.example.com", "lienhe@ankhang.example.com", "02838000001"),
    (2, "Công ty Dược Mẫu Bình Minh", "Việt Nam", "KCN VSIP, Bình Dương", "https://binhminh-demo.example.com", "lienhe@binhminh.example.com", "02743000002"),
    (3, "Sample Health Singapore", "Singapore", "Tuas Biomedical Park", "https://samplehealth.example.com", "info@samplehealth.example.com", "+6560000003"),
    (4, "Dược phẩm Mẫu Phương Đông", "Việt Nam", "Quận Cầu Giấy, Hà Nội", "https://phuongdong-demo.example.com", "contact@phuongdong.example.com", "02438000004"),
    (5, "EuroCare Pharma Demo", "Pháp", "Lyon, France", "https://eurocare-demo.example.com", "care@eurocare.example.com", "+3340000005"),
    (6, "Dược Hậu Giang Mẫu", "Việt Nam", "Cần Thơ", "https://dhg-demo.example.com", "info@dhg-demo.example.com", "02923000006"),
    (7, "MediLine Korea Demo", "Hàn Quốc", "Seoul, South Korea", "https://mediline-demo.example.com", "export@mediline.example.com", "+8220000007"),
    (8, "Nippon MedTech Demo", "Nhật Bản", "Osaka, Japan", "https://nipponmed-demo.example.com", "support@nipponmed.example.com", "+8160000008"),
]

SUPPLIERS = [
    (1, "NCC01", "Nhà phân phối Dược Mẫu Phương Nam", "0300000001", "Nguyễn Văn Hùng", "0901000001", "ncc1@example.com", "Quận 10, TP.HCM"),
    (2, "NCC02", "Công ty Phân phối Y tế Mẫu Sài Gòn", "0300000002", "Trần Thị Lan", "0901000002", "ncc2@example.com", "Quận Tân Bình, TP.HCM"),
    (3, "NCC03", "Tổng kho Thiết bị Y tế Mẫu Miền Nam", "0300000003", "Lê Minh Tuấn", "0901000003", "ncc3@example.com", "TP. Thủ Đức, TP.HCM"),
    (4, "NCC04", "Công ty Nhập khẩu Dược phẩm Mẫu Á Châu", "0300000004", "Phạm Ngọc Mai", "0901000004", "ncc4@example.com", "Quận 3, TP.HCM"),
]

UTM_PROFILES = [
    # (utm_source, utm_medium, utm_campaign, weight)
    ("google", "organic", None, 22),
    ("google", "cpc", "tim_kiem_nha_thuoc", 12),
    ("facebook", "cpc", "cham_soc_suc_khoe_q4", 16),
    ("facebook", "social", "flash_sale_cuoi_tuan", 10),
    ("tiktok", "social", "flash_sale_thang", 18),
    ("email", "email", "nhac_mua_lai_man_tinh", 11),
    (None, None, None, 11),  # direct
]

SEARCH_KEYWORDS = [
    "paracetamol", "vitamin c", "may do huyet ap", "omega 3", "thuoc ho",
    "men vi sinh", "canxi d3", "amlodipin", "metformin", "kem duong am",
    "nhiet ke dien tu", "nuoc muoi sinh ly", "glucosamin", "bo gan", "khau trang y te",
]

CANCEL_REASONS = [
    "Khách hàng đổi ý không mua nữa",
    "Đặt nhầm số lượng / sản phẩm",
    "Không thể đến quầy nhận thuốc trong ngày",
    "Tìm được thuốc thay thế tại bệnh viện",
    "Quá thời gian thanh toán trực tuyến",
]

SUSPICIOUS_IPS = ["198.51.100.42", "203.0.113.77", "192.0.2.99"]
NORMAL_IPS = [f"192.0.2.{i}" for i in range(10, 60)]
USER_AGENTS = [
    "Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 Chrome/126.0",
    "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 Mobile",
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/126.0",
    "Mozilla/5.0 (iPad; CPU OS 17_4 like Mac OS X) AppleWebKit/605.1.15 Safari/604.1",
]


def weighted_choice(items_with_weights):
    items, weights = zip(*items_with_weights)
    return random.choices(items, weights=weights, k=1)[0]


def pick_utm():
    choices = [(p[:3], p[3]) for p in UTM_PROFILES]
    return weighted_choice(choices)


def main():
    lines: list[str] = []
    stats: dict[str, int] = {}

    lines.append("-- =============================================================")
    lines.append("-- F1 ONLINE PHARMACY – FULL 6-MONTH SEED DATASET (TV3)")
    lines.append("-- Compatible with: database/schema.sql (v2.1 - 43 tables)")
    lines.append("-- Run ONCE immediately after schema.sql.")
    lines.append("-- Demo logins: admin@ / duocsi1..4@ / staff1..3@ / khach1..52@example.com")
    lines.append("-- Demo password: Demo@12345 (Django pbkdf2_sha256)")
    lines.append(f"-- Fixed anchor date @today := DATE('{ANCHOR_DATE}') -> 100% stable between report & demo!")
    lines.append("-- =============================================================")
    lines.append("")
    lines.append("USE online_pharmacy;")
    lines.append("SET NAMES utf8mb4;")
    lines.append(f"SET @today := DATE('{ANCHOR_DATE}');")
    lines.append("START TRANSACTION;")

    # 1. roles
    roles_rows = [
        ("1", sql_str("Quản trị viên"), sql_str("admin"), sql_str("Quản lý toàn bộ hệ thống")),
        ("2", sql_str("Khách hàng"), sql_str("customer"), sql_str("Người mua thuốc và sản phẩm chăm sóc sức khỏe")),
        ("3", sql_str("Dược sĩ"), sql_str("pharmacist"), sql_str("Duyệt đơn thuốc và tư vấn")),
        ("4", sql_str("Nhân viên nhà thuốc"), sql_str("staff"), sql_str("Xử lý đơn, nhập kho và xác nhận nhận thuốc tại quầy")),
    ]
    lines.extend(format_inserts("roles", ["id", "name", "code", "description"], roles_rows))
    stats["roles"] = len(roles_rows)

    # 2. categories
    categories_rows = [
        ("1", "NULL", sql_str("CAT01"), sql_str("Thuốc kê đơn"), sql_str("thuoc-ke-don"), sql_str("Sản phẩm thuốc cần đơn hợp lệ theo quy định"), "1"),
        ("2", "NULL", sql_str("CAT02"), sql_str("Thuốc không kê đơn"), sql_str("thuoc-khong-ke-don"), sql_str("Sản phẩm thuốc không kê đơn (OTC)"), "2"),
        ("3", "NULL", sql_str("CAT03"), sql_str("Thực phẩm chức năng"), sql_str("thuc-pham-chuc-nang"), sql_str("Thực phẩm bảo vệ sức khỏe và thực phẩm chức năng"), "3"),
        ("4", "NULL", sql_str("CAT04"), sql_str("Chăm sóc sức khỏe & Thiết bị y tế"), sql_str("cham-soc-suc-khoe-thiet-bi-y-te"), sql_str("Sản phẩm chăm sóc sức khỏe và thiết bị y tế"), "4"),
    ]
    lines.extend(format_inserts("categories", ["id", "parent_id", "code", "name", "slug", "description", "display_order"], categories_rows))
    stats["categories"] = len(categories_rows)

    # 3. system_settings
    settings_rows = [
        (sql_str("expiry_warning_days"), sql_str("90"), sql_str("Ngưỡng ngày cảnh báo lô thuốc cận date (1..90 ngày)")),
        (sql_str("aging_buckets"), sql_str("[0, 30, 90, 180]"), sql_str("Mốc ngày phân nhóm biểu đồ Cohort/Aging trên Dashboard")),
        (sql_str("default_hold_hours"), sql_str("24"), sql_str("Thời gian giữ thuốc kê đơn mặc định sau khi dược sĩ duyệt (giờ)")),
        (sql_str("online_min_remaining_days_default"), sql_str("30"), sql_str("Số ngày hạn dùng tối thiểu mặc định để cho phép bán online")),
    ]
    lines.extend(format_inserts("system_settings", ["setting_key", "setting_value", "description"], settings_rows))
    stats["system_settings"] = len(settings_rows)

    # 4. users (60 total: 1 admin, 4 pharmacists, 3 staff, 52 customers)
    users_rows = []
    # Keep exact IDs 1..5 compatible with original seed.sql, expand pharmacists & staff cleanly:
    # ID 1: admin
    # ID 2,3: duocsi1, duocsi2; ID 4,5: staff1, staff2; ID 6..15: khach1..10 (15 locked)
    # ID 16,17: duocsi3, duocsi4; ID 18: staff3; ID 19..60: khach11..52
    fixed_users = [
        (1, 1, "Quản trị Demo", "admin@example.com", "0900000001", "male", "active", -200),
        (2, 3, "Dược sĩ Minh Anh", "duocsi1@example.com", "0900000002", "female", "active", -198),
        (3, 3, "Dược sĩ Quốc Bảo", "duocsi2@example.com", "0900000003", "male", "active", -196),
        (4, 4, "Nhân viên Thu Hà", "staff1@example.com", "0900000004", "female", "active", -195),
        (5, 4, "Nhân viên Văn Nam", "staff2@example.com", "0900000005", "male", "active", -194),
    ]
    districts = ["Quận 1", "Quận 3", "Quận 5", "Quận 7", "Quận 10", "Quận Bình Thạnh", "Quận Tân Bình", "TP. Thủ Đức"]
    first_names = ["Nguyễn", "Trần", "Lê", "Phạm", "Hoàng", "Huỳnh", "Phan", "Vũ", "Đặng", "Bùi"]
    mid_names = ["Minh", "Ngọc", "Thanh", "Gia", "Quốc", "Thị", "Văn", "Hoài", "Anh", "Khánh"]
    last_names = ["An", "Bình", "Châu", "Dũng", "Hà", "Hải", "Hương", "Khang", "Linh", "Long", "Mai", "Nam", "Nhi", "Phúc", "Quân", "Thảo", "Trang", "Tuấn", "Vy", "Yến"]

    for uid, rid, name, email, phone, gender, st, d_off in fixed_users:
        users_rows.append((
            str(uid), str(rid), sql_str(name), sql_str(email), sql_str(phone),
            sql_str(DEMO_PW_HASH), sql_str(gender), sql_str(f"{random.choice(districts)}, TP. Hồ Chí Minh"),
            sql_str(st), sql_ts(d_off, 9, 0), sql_ts(d_off, 9, 0),
        ))

    # khach1..10 (IDs 6..15, with ID 15 locked)
    for k in range(1, 11):
        uid = 5 + k
        st = "locked" if uid == 15 else "active"
        gender = "female" if k % 2 == 1 else "male"
        d_off = -190 + k * 2
        users_rows.append((
            str(uid), "2", sql_str(f"Khách hàng Demo {k}"), sql_str(f"khach{k}@example.com"),
            sql_str(f"09000000{uid:02d}"), sql_str(DEMO_PW_HASH), sql_str(gender),
            sql_str(f"{random.choice(districts)}, TP. Hồ Chí Minh"),
            sql_str(st), sql_ts(d_off, 10, 0), sql_ts(d_off, 10, 0),
        ))

    # Additional pharmacists (16, 17) and staff (18)
    extra_staff = [
        (16, 3, "Dược sĩ Thanh Thảo", "duocsi3@example.com", "0900000016", "female", "active", -185),
        (17, 3, "Dược sĩ Hoàng Phúc", "duocsi4@example.com", "0900000017", "male", "active", -184),
        (18, 4, "Nhân viên Mỹ Linh", "staff3@example.com", "0900000018", "female", "active", -183),
    ]
    for uid, rid, name, email, phone, gender, st, d_off in extra_staff:
        users_rows.append((
            str(uid), str(rid), sql_str(name), sql_str(email), sql_str(phone),
            sql_str(DEMO_PW_HASH), sql_str(gender), sql_str(f"{random.choice(districts)}, TP. Hồ Chí Minh"),
            sql_str(st), sql_ts(d_off, 9, 0), sql_ts(d_off, 9, 0),
        ))

    # khach11..52 (IDs 19..60, with IDs 45, 58 locked for security dashboard)
    customer_ids = list(range(6, 16))
    for k in range(11, 53):
        uid = 8 + k  # 19..60
        customer_ids.append(uid)
        full_name = f"{random.choice(first_names)} {random.choice(mid_names)} {random.choice(last_names)}"
        st = "locked" if uid in (45, 58) else "active"
        gender = random.choice(["male", "female"])
        d_off = random.randint(-185, -10)
        users_rows.append((
            str(uid), "2", sql_str(full_name), sql_str(f"khach{k}@example.com"),
            sql_str(f"09000000{uid:02d}"), sql_str(DEMO_PW_HASH), sql_str(gender),
            sql_str(f"{random.choice(districts)}, TP. Hồ Chí Minh"),
            sql_str(st), sql_ts(d_off, random.randint(8, 20), 0), sql_ts(d_off, random.randint(8, 20), 0),
        ))

    lines.extend(format_inserts(
        "users",
        ["id", "role_id", "full_name", "email", "phone", "password", "gender", "address", "status", "email_verified_at", "created_at"],
        users_rows,
    ))
    stats["users"] = len(users_rows)

    pharmacist_ids = [2, 3, 16, 17]
    # Different SLA profiles per pharmacist (min, max minutes) for clear SLA dashboard comparison
    pharmacist_sla = {
        2: (8, 20),    # DS Minh Anh: fastest
        17: (12, 26),  # DS Hoàng Phúc: fast
        3: (20, 40),   # DS Quốc Bảo: medium
        16: (30, 58),  # DS Thanh Thảo: slower (needs workload balancing insight!)
    }
    staff_ids = [4, 5, 18]
    active_customer_ids = [c for c in customer_ids if c not in (15, 45, 58)]

    # 5. pharmacist_profiles
    pharm_rows = [
        ("1", "2", sql_str("CCHN-DEMO-001"), sql_str("Dược lâm sàng & Tim mạch"), sql_str("Dược sĩ Đại học"), sql_date(-900), sql_str("online"), sql_str("verified"), "1", sql_ts(-180, 9, 0), sql_str("Hồ sơ dược sĩ mẫu phục vụ đồ án.")),
        ("2", "3", sql_str("CCHN-DEMO-002"), sql_str("Nội tiết & Chuyển hóa"), sql_str("Dược sĩ Đại học"), sql_date(-750), sql_str("busy"), sql_str("verified"), "1", sql_ts(-180, 9, 0), sql_str("Hồ sơ dược sĩ mẫu phục vụ đồ án.")),
        ("3", "16", sql_str("CCHN-DEMO-003"), sql_str("Hô hấp & Nhi khoa"), sql_str("Thạc sĩ Dược học"), sql_date(-620), sql_str("online"), sql_str("verified"), "1", sql_ts(-175, 9, 0), sql_str("Hồ sơ dược sĩ mẫu phục vụ đồ án.")),
        ("4", "17", sql_str("CCHN-DEMO-004"), sql_str("Dược liệu & Chăm sóc da"), sql_str("Dược sĩ Đại học"), sql_date(-540), sql_str("offline"), sql_str("verified"), "1", sql_ts(-175, 9, 0), sql_str("Hồ sơ dược sĩ mẫu phục vụ đồ án.")),
    ]
    lines.extend(format_inserts(
        "pharmacist_profiles",
        ["id", "user_id", "license_number", "specialization", "qualification", "work_start_date", "availability_status", "verification_status", "verified_by", "verified_at", "bio"],
        pharm_rows,
    ))
    stats["pharmacist_profiles"] = len(pharm_rows)

    # 6. manufacturers
    mfg_rows = [
        (str(m[0]), sql_str(m[1]), sql_str(m[2]), sql_str(m[3]), sql_str(m[4]), sql_str(m[5]), sql_str(m[6]), sql_str("Nhà sản xuất mô phỏng phục vụ đồ án."))
        for m in MANUFACTURERS
    ]
    lines.extend(format_inserts("manufacturers", ["id", "name", "country", "address", "website", "contact_email", "phone", "description"], mfg_rows))
    stats["manufacturers"] = len(mfg_rows)

    # 7. products, ingredients, product_ingredients, product_images
    products_rows = []
    ingredient_map: dict[str, int] = {}
    ingredients_rows = []
    prod_ing_rows = []
    prod_img_rows = []
    prod_info: dict[int, dict] = {}

    pi_id = 1
    for idx, p in enumerate(PRODUCTS_CATALOG, start=1):
        cat_id, mfg_id, name, slug, ptype, ing_name, strength, dosage_form, unit, is_chronic, est_days, price, compare_price = p
        is_rx = ptype == "prescription"
        sku = f"SKU-{idx:04d}"
        barcode = f"8938500{idx:06d}"
        seo_title = f"{name} chính hãng | Nhà thuốc F1 Online"
        seo_desc = f"Thông tin mô phỏng về {name}, thành phần, cách dùng và tra cứu lô hàng tại Nhà thuốc F1."
        products_rows.append((
            str(idx), str(cat_id), str(mfg_id), sql_str(sku), sql_str(barcode),
            sql_str(name), sql_str(slug), sql_str(ptype),
            sql_str(f"Sản phẩm mô phỏng: {name} ({dosage_form})."),
            sql_str(dosage_form), sql_str(ing_name), sql_str(strength), sql_str(unit),
            sql_bool(is_rx), sql_bool(is_chronic), sql_num(est_days), "30",
            sql_str("Đọc kỹ hướng dẫn sử dụng trước khi dùng hoặc theo chỉ định của bác sĩ."),
            sql_str("Dữ liệu mô phỏng phục vụ đồ án môn TMĐT; không thay thế tư vấn y tế chuyên môn."),
            sql_num(price), sql_num(compare_price),
            sql_str(seo_title), sql_str(seo_desc), sql_str("active"),
            sql_ts(-185, 9, 0),
        ))
        prod_info[idx] = {
            "id": idx, "category_id": cat_id, "sku": sku, "name": name, "slug": slug,
            "product_type": ptype, "unit": unit, "is_prescription": is_rx,
            "is_chronic": is_chronic, "est_days": est_days, "price": price,
            "unit_cost": int(price * 0.65),
        }
        prod_img_rows.append((
            str(idx), str(idx), sql_str(f"/static/images/products/{sku.lower()}.jpg"),
            sql_str(name), "TRUE", "0",
        ))
        if ing_name:
            if ing_name not in ingredient_map:
                ing_id = len(ingredient_map) + 1
                ingredient_map[ing_name] = ing_id
                ing_slug = f"hoat-chat-{ing_id:02d}"
                ingredients_rows.append((
                    str(ing_id), sql_str(ing_name), sql_str(ing_slug),
                    sql_str(f"Thông tin tổng quan mô phỏng về hoạt chất {ing_name}."),
                    sql_str(f"Hoạt chất {ing_name} – Công dụng & Lưu ý"),
                    sql_str(f"Tra cứu nhanh thông tin hoạt chất {ing_name} phục vụ đồ án TMĐT."),
                ))
            prod_ing_rows.append((str(pi_id), str(idx), str(ingredient_map[ing_name]), sql_str(strength)))
            pi_id += 1

    lines.extend(format_inserts(
        "products",
        [
            "id", "category_id", "manufacturer_id", "sku", "barcode", "name", "slug", "product_type",
            "short_description", "dosage_form", "active_ingredient_summary", "strength", "unit",
            "is_prescription", "is_chronic", "estimated_days_of_use", "min_remaining_days_online",
            "usage_instructions", "warnings", "price", "compare_at_price",
            "seo_title", "seo_description", "status", "created_at",
        ],
        products_rows,
    ))
    stats["products"] = len(products_rows)
    lines.extend(format_inserts("ingredients", ["id", "name", "slug", "description", "seo_title", "seo_description"], ingredients_rows))
    stats["ingredients"] = len(ingredients_rows)
    lines.extend(format_inserts("product_ingredients", ["id", "product_id", "ingredient_id", "amount"], prod_ing_rows))
    stats["product_ingredients"] = len(prod_ing_rows)
    lines.extend(format_inserts("product_images", ["id", "product_id", "image_url", "alt_text", "is_primary", "sort_order"], prod_img_rows))
    stats["product_images"] = len(prod_img_rows)

    # 8. suppliers
    sup_rows = [
        (str(s[0]), sql_str(s[1]), sql_str(s[2]), sql_str(s[3]), sql_str(s[4]), sql_str(s[5]), sql_str(s[6]), sql_str(s[7]), "TRUE")
        for s in SUPPLIERS
    ]
    lines.extend(format_inserts("suppliers", ["id", "code", "name", "tax_code", "contact_person", "phone", "email", "address", "is_active"], sup_rows))
    stats["suppliers"] = len(sup_rows)

    # 9. purchase_receipts, product_batches, purchase_receipt_items
    # Build 12 confirmed purchase receipts across -182..-15 days
    receipt_days = [-182, -180, -165, -150, -135, -120, -105, -90, -75, -60, -40, -18]
    batches_meta: list[dict] = []
    receipt_totals = defaultdict(int)
    batch_id = 1

    # Every product gets a healthy primary batch (A: >220..560 days remaining)
    # Scale quantity realistically by unit_cost so stock value stays balanced vs 6-month revenue
    for pid, info in prod_info.items():
        rec_id = (pid % 6) + 1  # receipts 1..6
        if info["unit_cost"] >= 300000:
            qty_rec = random.randint(12, 22)
        elif info["unit_cost"] >= 100000:
            qty_rec = random.randint(25, 45)
        else:
            qty_rec = random.randint(40, 75)
        exp_days = random.randint(240, 560)
        mfg_days = exp_days - 730
        batches_meta.append({
            "id": batch_id, "product_id": pid, "receipt_id": rec_id, "batch_number": f"LOT-{pid:03d}-A",
            "qty_rec": qty_rec, "qty_on_hand": qty_rec, "reserved": 0,
            "mfg_days": mfg_days, "exp_days": exp_days, "unit_cost": info["unit_cost"],
            "is_blocked": False, "block_reason": None, "receipt_day": receipt_days[rec_id - 1],
        })
        receipt_totals[rec_id] += qty_rec * info["unit_cost"]
        batch_id += 1

    # Add 71 extra batches covering all 5 Aging buckets cleanly:
    # 10 expired (<=0), 16 critical (1..30), 22 warning (31..90), 23 medium (91..180)
    aging_plan = (
        [("expired", -35, -1) for _ in range(10)]
        + [("1_30", 5, 28) for _ in range(16)]
        + [("31_90", 35, 88) for _ in range(22)]
        + [("91_180", 95, 175) for _ in range(23)]
    )
    random.shuffle(aging_plan)
    extra_pids = random.sample(list(prod_info.keys()), len(prod_info)) + random.sample(list(prod_info.keys()), len(aging_plan) - len(prod_info))
    used_bn = set((b["product_id"], b["batch_number"]) for b in batches_meta)

    for idx_e, (bucket_tag, lo, hi) in enumerate(aging_plan):
        pid = extra_pids[idx_e]
        info = prod_info[pid]
        rec_id = 7 + (idx_e % 6)  # receipts 7..12
        suffix = "B" if (pid, f"LOT-{pid:03d}-B") not in used_bn else "C"
        bn = f"LOT-{pid:03d}-{suffix}"
        used_bn.add((pid, bn))
        exp_days = random.randint(lo, hi)
        mfg_days = exp_days - 730
        if info["unit_cost"] >= 300000:
            qty_rec = random.randint(4, 9) if bucket_tag in ("expired", "1_30") else random.randint(6, 14)
        else:
            qty_rec = random.randint(8, 20) if bucket_tag in ("expired", "1_30") else random.randint(15, 35)
        is_blocked = idx_e in (3, 19, 37, 55) and bucket_tag != "expired"
        block_reason = "Thu hồi kiểm nghiệm mẫu lô sản xuất" if is_blocked else None
        batches_meta.append({
            "id": batch_id, "product_id": pid, "receipt_id": rec_id, "batch_number": bn,
            "qty_rec": qty_rec, "qty_on_hand": qty_rec, "reserved": 0,
            "mfg_days": mfg_days, "exp_days": exp_days, "unit_cost": info["unit_cost"],
            "is_blocked": is_blocked, "block_reason": block_reason, "receipt_day": receipt_days[rec_id - 1],
        })
        receipt_totals[rec_id] += qty_rec * info["unit_cost"]
        batch_id += 1

    # Map sellable batches per product (FEFO order: earliest expiry > 30 days & not blocked)
    product_sellable_batches: dict[int, list[dict]] = defaultdict(list)
    for b in batches_meta:
        if b["exp_days"] > 30 and not b["is_blocked"]:
            product_sellable_batches[b["product_id"]].append(b)
    for pid in product_sellable_batches:
        product_sellable_batches[pid].sort(key=lambda x: x["exp_days"])

    # 10. vouchers & voucher_categories (8 vouchers: 5 normal + 3 Flash Sale)
    # Decree 81/2018 & Commercial Law Art. 100: ONLY categories 3 (TPCN) & 4 (Chăm sóc sức khỏe / Thiết bị y tế)
    vouchers_def = [
        (1, "CHAOBAN10", "Giảm 10% chào bạn mới (TPCN & Thiết bị)", "percentage", 10, 100000, 50000, 300, 2, -180, 90, False, "active", [3, 4]),
        (2, "GIAM30K", "Giảm 30.000đ đơn từ 200K (TPCN & Thiết bị)", "fixed_amount", 30000, 200000, None, 250, 3, -150, 60, False, "active", [3, 4]),
        (3, "FLASH20", "Flash Sale 20% Thực phẩm chức năng", "percentage", 20, 100000, 80000, 80, 1, -2, 20, True, "active", [3]),
        (4, "HETHAN20K", "Voucher cũ đã hết hạn (TPCN)", "fixed_amount", 20000, 80000, None, 100, 1, -170, -110, False, "expired", [3]),
        (5, "SUCKHOE50K", "Giảm 50.000đ Thiết bị y tế", "fixed_amount", 50000, 350000, None, 150, 2, -140, 45, False, "active", [4]),
        (6, "FLASHO2O15", "Flash Sale Cuối Tuần 15% (TPCN & Thiết bị)", "percentage", 15, 120000, 60000, 60, 1, -30, 25, True, "active", [3, 4]),
        (7, "NHACMUATAI10", "Ưu đãi khách tái mua 10% (TPCN)", "percentage", 10, 100000, 40000, 200, 3, -120, 90, False, "active", [3]),
        (8, "FLASHDEAL25", "Flash Sale Giờ Vàng 25% (TPCN & Thiết bị)", "percentage", 25, 150000, 100000, 40, 1, -1, 28, True, "active", [3, 4]),
    ]
    voucher_rows = []
    vcat_rows = []
    vc_id = 1
    voucher_by_id = {}
    for v in vouchers_def:
        vid, code, name, dtype, dval, min_ord, max_disc, ulim, pulim, s_off, e_off, is_fs, st, cats = v
        voucher_rows.append((
            str(vid), sql_str(code), sql_str(name), sql_str(f"Chương trình khuyến mãi mô phỏng: {name}"),
            sql_str(dtype), sql_num(dval), sql_num(min_ord), sql_num(max_disc),
            str(ulim), str(pulim), sql_ts(s_off, 0, 0), sql_ts(e_off, 23, 59),
            sql_bool(is_fs), sql_str(st),
        ))
        voucher_by_id[vid] = {"id": vid, "code": code, "dtype": dtype, "dval": dval, "min_ord": min_ord, "max_disc": max_disc, "cats": set(cats), "s_off": s_off, "e_off": e_off}
        for cid in cats:
            vcat_rows.append((str(vc_id), str(vid), str(cid)))
            vc_id += 1

    # 11. Generate 360 Orders across 180 days (-179..0) with realistic growth trend & weekend lift
    orders_rows = []
    order_items_rows = []
    order_item_batches_rows = []
    order_histories_rows = []
    prescriptions_rows = []
    prescription_items_rows = []
    prescription_reviews_rows = []
    payments_rows = []
    reservations_rows = []
    reservation_items_rows = []
    pickup_rows = []
    pickup_items_rows = []
    voucher_redemptions_rows = []
    inv_txn_rows = []
    product_reviews_rows = []
    activity_rows = []
    audit_rows = []

    # Initial purchase_in inventory transactions
    inv_txn_id = 1
    for b in batches_meta:
        inv_txn_rows.append((
            str(inv_txn_id), str(b["product_id"]), str(b["id"]), "4", sql_str("purchase_in"),
            str(b["qty_rec"]), sql_str("purchase_receipt"), str(b["receipt_id"]),
            sql_str("Nhập kho theo phiếu nhập mẫu"), sql_ts(b["receipt_day"], 10, 30),
        ))
        inv_txn_id += 1

    # Add expired_out transactions for some expired batches (keep qty_on_hand positive for Aging display)
    for b in batches_meta:
        if b["exp_days"] <= 0 and b["qty_on_hand"] > 5:
            out_q = 3
            b["qty_on_hand"] -= out_q
            inv_txn_rows.append((
                str(inv_txn_id), str(b["product_id"]), str(b["id"]), "4", sql_str("expired_out"),
                str(out_q), sql_str("batch_audit"), str(b["id"]),
                sql_str("Xuất hủy một phần lô hết hạn"), sql_ts(max(-2, b["exp_days"] + 1), 16, 0),
            ))
            inv_txn_id += 1

    # Build day distribution for 360 orders (gradual upward trend over 6 months)
    order_days = []
    for _ in range(340):
        # Month 1..6 weights: 1.0, 1.15, 1.30, 1.45, 1.65, 1.90
        month_idx = random.choices(range(6), weights=[10, 11.5, 13, 14.5, 16.5, 19], k=1)[0]
        day_in_month = random.randint(0, 29)
        d_off = -179 + month_idx * 30 + day_in_month
        order_days.append(min(d_off, -2))
    # 20 recent/in-progress orders in last 2 days (-1..0)
    for _ in range(20):
        order_days.append(random.choice([-2, -1, 0]))
    order_days.sort()

    oi_id = 1
    oib_id = 1
    oh_id = 1
    rx_id = 1
    rxi_id = 1
    rxr_id = 1
    pay_id = 1
    res_id = 1
    resi_id = 1
    pk_id = 1
    pki_id = 1
    vr_id = 1
    rev_id = 1
    act_id = 1
    aud_id = 1

    completed_non_rx_items = []  # (order_item_id, product_id, user_id, order_day)
    chronic_order_items = []     # (order_item_id, product_id, user_id, order_day)
    orders_by_status = Counter()
    orders_by_utm = Counter()
    revenue_completed = 0

    all_pids = list(prod_info.keys())
    rx_pids = [p for p in all_pids if prod_info[p]["is_prescription"]]
    non_rx_pids = [p for p in all_pids if not prod_info[p]["is_prescription"]]

    for oid, d_off in enumerate(order_days, start=1):
        hour = random.randint(8, 21)
        minute = random.randint(0, 55)
        is_counter = random.random() < 0.22
        channel = "counter" if is_counter else "online"
        fulfillment = "counter_direct" if is_counter else "pickup_at_store"

        if is_counter:
            user_id = None if random.random() < 0.45 else random.choice(active_customer_ids)
            created_by = random.choice(staff_ids)
            utm_src, utm_med, utm_camp = None, None, None
        else:
            user_id = random.choice(active_customer_ids)
            created_by = None
            utm_src, utm_med, utm_camp = pick_utm()

        # Decide whether order contains prescription drug (~25%)
        has_rx = random.random() < 0.25
        chosen_pids = []
        if has_rx:
            chosen_pids.append(random.choice(rx_pids))
            if random.random() < 0.5:
                chosen_pids.append(random.choice(non_rx_pids))
        else:
            k_items = random.choices([1, 2, 3], weights=[48, 37, 15], k=1)[0]
            chosen_pids = random.sample(non_rx_pids, k_items)

        # Decide order status
        if d_off >= -1 and not is_counter and random.random() < 0.65:
            status = random.choice(["pending", "awaiting_pharmacist", "approved", "ready_for_pickup"])
            if not has_rx and status == "awaiting_pharmacist":
                status = "ready_for_pickup"
        elif is_counter:
            status = "completed"
        else:
            status = weighted_choice([
                ("completed", 76),
                ("cancelled", 11),
                ("refunded", 5),
                ("expired", 4),
                ("ready_for_pickup", 4),
            ])
            if status == "ready_for_pickup" and d_off < -3:
                status = "completed"

        # Build line items
        line_specs = []
        subtotal = 0
        for pid in chosen_pids:
            info = prod_info[pid]
            qty = 1 if info["price"] >= 400000 else random.choices([1, 2, 3], weights=[62, 28, 10], k=1)[0]
            line_sub = info["price"] * qty
            subtotal += line_sub
            line_specs.append((pid, info, qty, line_sub))

        # Apply voucher ONLY on eligible non-drug items (supplement / healthcare / medical_device — Decree 81/2018)
        voucher_id = None
        discount_amount = 0
        discount_target_idx = None
        if not is_counter and random.random() < 0.42:
            eligible_specs = [
                (i_idx, spec)
                for i_idx, spec in enumerate(line_specs)
                if spec[1]["product_type"] in ("supplement", "healthcare", "medical_device")
            ]
            if eligible_specs:
                eligible_cats = {spec[1]["category_id"] for _, spec in eligible_specs}
                eligible_sub = sum(spec[3] for _, spec in eligible_specs)
                eligible_vids = []
                for vid, v in voucher_by_id.items():
                    if v["s_off"] <= d_off <= v["e_off"] and eligible_sub >= v["min_ord"] and (eligible_cats & v["cats"]):
                        eligible_vids.append(vid)
                if eligible_vids:
                    voucher_id = random.choice(eligible_vids)
                    v = voucher_by_id[voucher_id]
                    # Compute eligible subtotal restricted to the voucher's allowed categories
                    v_eligible_specs = [(i_idx, spec) for i_idx, spec in eligible_specs if spec[1]["category_id"] in v["cats"]]
                    v_elig_sub = sum(spec[3] for _, spec in v_eligible_specs)
                    if v_elig_sub >= v["min_ord"] and v_eligible_specs:
                        if v["dtype"] == "percentage":
                            disc = int(v_elig_sub * v["dval"] / 100)
                            if v["max_disc"] is not None:
                                disc = min(disc, int(v["max_disc"]))
                            discount_amount = disc
                        else:
                            discount_amount = min(int(v["dval"]), v_elig_sub)
                        discount_target_idx = v_eligible_specs[0][0]
                    else:
                        voucher_id = None

        total_amount = subtotal - discount_amount

        # Payment status & paid_amount
        if status == "completed":
            pay_status = "paid"
            paid_amount = total_amount
            revenue_completed += total_amount
        elif status == "refunded":
            pay_status = "refunded"
            paid_amount = 0
        elif status == "ready_for_pickup":
            pay_status = "paid"
            paid_amount = total_amount
        elif status == "cancelled":
            pay_status = "failed" if random.random() < 0.4 else "unpaid"
            paid_amount = 0
        else:
            pay_status = "unpaid"
            paid_amount = 0

        cancel_reason = random.choice(CANCEL_REASONS) if status == "cancelled" else ("Quá thời gian giữ thuốc tại quầy" if status == "expired" else None)
        placed_ts = sql_ts(d_off, hour, minute)
        expires_ts = sql_ts(d_off + 1, hour, minute) if status in ("approved", "expired") else "NULL"
        completed_ts = sql_ts_plus_minutes(d_off, hour, minute, random.randint(90, 360)) if status in ("completed", "refunded") else "NULL"
        cancelled_ts = sql_ts_plus_minutes(d_off, hour, minute, random.randint(30, 180)) if status == "cancelled" else "NULL"

        order_code = f"DH-{oid:05d}"
        orders_rows.append((
            str(oid), sql_str(order_code), sql_num(user_id), sql_num(created_by), sql_num(voucher_id),
            sql_str(channel), sql_str(utm_src), sql_str(utm_med), sql_str(utm_camp),
            sql_str(fulfillment), sql_str(status), sql_str(pay_status),
            sql_num(subtotal), sql_num(discount_amount), sql_num(total_amount), sql_num(paid_amount),
            sql_str(cancel_reason), placed_ts, expires_ts, completed_ts, cancelled_ts, placed_ts,
        ))
        orders_by_status[status] += 1
        orders_by_utm[utm_src or ("counter" if is_counter else "direct")] += 1

        # Voucher redemption
        if voucher_id is not None:
            vr_status = "reversed" if status in ("cancelled", "refunded", "expired") else "applied"
            rev_ts = cancelled_ts if vr_status == "reversed" and cancelled_ts != "NULL" else (completed_ts if vr_status == "reversed" else "NULL")
            voucher_redemptions_rows.append((
                str(vr_id), str(voucher_id), sql_num(user_id), str(oid),
                sql_num(discount_amount), sql_str(vr_status), placed_ts, rev_ts,
            ))
            vr_id += 1

        # Order items + batch allocation + inventory transactions
        created_oibs = []  # (oib_id, batch_dict, qty)
        for i_idx, (pid, info, qty, line_sub) in enumerate(line_specs):
            item_disc = min(discount_amount, line_sub) if (discount_target_idx is not None and i_idx == discount_target_idx) else 0
            line_total = max(0, line_sub - item_disc)
            order_items_rows.append((
                str(oi_id), str(oid), str(pid), sql_str(info["name"]), sql_str(info["sku"]),
                sql_str(info["unit"]), str(qty), sql_num(info["price"]), sql_num(item_disc),
                sql_num(line_total), placed_ts,
            ))

            if status == "completed" and user_id is not None:
                if not info["is_prescription"]:
                    completed_non_rx_items.append((oi_id, pid, user_id, d_off))
                if info["is_chronic"]:
                    chronic_order_items.append((oi_id, pid, user_id, d_off))

            # Allocate FEFO batch if order progressed past pending/awaiting_pharmacist
            if status in ("completed", "refunded", "ready_for_pickup", "approved", "expired"):
                cand_batches = product_sellable_batches[pid]
                chosen_batch = None
                for cb in cand_batches:
                    if cb["qty_on_hand"] - cb["reserved"] >= qty:
                        chosen_batch = cb
                        break
                if chosen_batch is not None:
                    q_res = 0
                    q_pick = 0
                    if status in ("completed", "refunded"):
                        q_pick = qty
                        chosen_batch["qty_on_hand"] -= qty
                        inv_txn_rows.append((
                            str(inv_txn_id), str(pid), str(chosen_batch["id"]), str(random.choice(staff_ids)),
                            sql_str("reserve"), str(qty), sql_str("order"), str(oid),
                            sql_str("Giữ tồn kho cho đơn hàng"), sql_ts_plus_minutes(d_off, hour, minute, 20),
                        ))
                        inv_txn_id += 1
                        inv_txn_rows.append((
                            str(inv_txn_id), str(pid), str(chosen_batch["id"]), str(random.choice(staff_ids)),
                            sql_str("sale_out"), str(qty), sql_str("order"), str(oid),
                            sql_str("Xuất kho giao tại quầy"), completed_ts,
                        ))
                        inv_txn_id += 1
                    elif status in ("ready_for_pickup", "approved"):
                        q_res = qty
                        chosen_batch["reserved"] += qty
                        inv_txn_rows.append((
                            str(inv_txn_id), str(pid), str(chosen_batch["id"]), str(random.choice(staff_ids)),
                            sql_str("reserve"), str(qty), sql_str("order"), str(oid),
                            sql_str("Đang giữ tồn kho chờ nhận"), sql_ts_plus_minutes(d_off, hour, minute, 20),
                        ))
                        inv_txn_id += 1
                    elif status == "expired":
                        inv_txn_rows.append((
                            str(inv_txn_id), str(pid), str(chosen_batch["id"]), str(random.choice(staff_ids)),
                            sql_str("reserve"), str(qty), sql_str("order"), str(oid),
                            sql_str("Giữ tồn kho"), sql_ts_plus_minutes(d_off, hour, minute, 20),
                        ))
                        inv_txn_id += 1
                        inv_txn_rows.append((
                            str(inv_txn_id), str(pid), str(chosen_batch["id"]), str(random.choice(staff_ids)),
                            sql_str("release"), str(qty), sql_str("order"), str(oid),
                            sql_str("Giải phóng tồn kho do hết hạn giữ"), expires_ts,
                        ))
                        inv_txn_id += 1

                    order_item_batches_rows.append((
                        str(oib_id), str(oi_id), str(chosen_batch["id"]), str(qty),
                        str(q_res), str(q_pick), sql_num(chosen_batch["unit_cost"]),
                    ))
                    created_oibs.append((oib_id, chosen_batch, qty))
                    oib_id += 1

            oi_id += 1

        # Order status histories
        init_st = "awaiting_pharmacist" if has_rx else "pending"
        order_histories_rows.append((
            str(oh_id), str(oid), "NULL", sql_str(init_st), sql_num(user_id or created_by),
            sql_str("Khởi tạo đơn hàng"), placed_ts,
        ))
        oh_id += 1
        if status != init_st:
            end_ts = completed_ts if completed_ts != "NULL" else (cancelled_ts if cancelled_ts != "NULL" else sql_ts_plus_minutes(d_off, hour, minute, 60))
            order_histories_rows.append((
                str(oh_id), str(oid), sql_str(init_st), sql_str(status), str(random.choice(staff_ids)),
                sql_str(f"Chuyển trạng thái sang {status}"), end_ts,
            ))
            oh_id += 1

        # Prescription & Pharmacist review (with distinct pharmacist SLA profiles!)
        review_id_for_res = None
        if has_rx and user_id is not None:
            rx_status = {
                "completed": "used", "refunded": "used", "ready_for_pickup": "approved",
                "approved": "approved", "expired": "expired", "cancelled": "cancelled",
                "awaiting_pharmacist": "submitted", "pending": "submitted",
            }.get(status, "approved")
            prescriptions_rows.append((
                str(rx_id), str(user_id), str(oid), sql_str(f"DT-{rx_id:05d}"),
                sql_str(f"media/private_prescriptions/rx_{rx_id:05d}.jpg"),
                sql_str(f"don_thuoc_{rx_id:05d}.jpg"), sql_str("image/jpeg"), str(random.randint(140000, 480000)),
                sql_bool(status in ("completed", "refunded")),
                sql_str(f"BS. {random.choice(first_names)} {random.choice(last_names)}"),
                sql_str(random.choice(["BV Đại học Y Dược (Mẫu)", "BV Chợ Rẫy (Mẫu)", "PK Đa khoa Mẫu Sài Gòn"])),
                sql_date(d_off - 1), sql_str(rx_status), placed_ts,
            ))
            for pid, info, qty, _ in line_specs:
                if info["is_prescription"]:
                    prescription_items_rows.append((
                        str(rxi_id), str(rx_id), str(pid), sql_str(info["name"]),
                        sql_str("1 viên/lần"), sql_str("2 lần/ngày"), str(info["est_days"] or 14),
                        sql_num(qty), sql_str("Uống sau ăn theo chỉ định bác sĩ (dữ liệu mô phỏng)."),
                    ))
                    rxi_id += 1

            if rx_status != "submitted":
                ph_id = random.choice(pharmacist_ids)
                sla_lo, sla_hi = pharmacist_sla[ph_id]
                latency_min = random.randint(sla_lo, sla_hi)
                decision = "rejected" if status == "cancelled" and random.random() < 0.5 else "approved"
                reviewed_ts = sql_ts_plus_minutes(d_off, hour, minute, latency_min)
                prescription_reviews_rows.append((
                    str(rxr_id), str(rx_id), str(ph_id), sql_str(decision),
                    sql_str("Đơn thuốc hợp lệ, giữ thuốc 24h tại quầy." if decision == "approved" else "Ảnh đơn thuốc mờ, đề nghị bổ sung."),
                    "24" if decision == "approved" else "NULL", reviewed_ts,
                ))
                review_id_for_res = rxr_id
                rxr_id += 1
            rx_id += 1

        # Inventory reservations & Pickup records
        if created_oibs:
            res_st = {
                "completed": "fulfilled", "refunded": "fulfilled",
                "ready_for_pickup": "active", "approved": "active", "expired": "expired",
            }[status]
            res_ts = sql_ts_plus_minutes(d_off, hour, minute, 20)
            res_exp = sql_ts(d_off + 1, hour, minute)
            reservations_rows.append((
                str(res_id), str(oid), sql_num(review_id_for_res), str(random.choice(staff_ids)),
                sql_str(res_st), res_ts, res_exp,
                res_exp if res_st == "expired" else "NULL",
                sql_str("Hết thời gian giữ thuốc") if res_st == "expired" else "NULL",
            ))
            for oib_ref, cb, qty in created_oibs:
                q_rel = qty if res_st == "expired" else 0
                q_con = qty if res_st == "fulfilled" else 0
                reservation_items_rows.append((
                    str(resi_id), str(res_id), str(oib_ref), str(cb["id"]),
                    str(qty), str(q_rel), str(q_con),
                ))
                resi_id += 1
            res_id += 1

            if status in ("completed", "refunded", "ready_for_pickup"):
                pk_st = "completed" if status in ("completed", "refunded") else "pending"
                proc_by = random.choice(staff_ids) if pk_st == "completed" else None
                pickup_rows.append((
                    str(pk_id), str(oid), sql_str(f"PK-{oid:05d}"), sql_num(proc_by),
                    sql_str(pk_st), completed_ts if pk_st == "completed" else "NULL",
                ))
                for oib_ref, cb, qty in created_oibs:
                    pickup_items_rows.append((
                        str(pki_id), str(pk_id), str(oib_ref), str(cb["id"]),
                        str(qty), sql_str(f"BC-{cb['batch_number']}") if pk_st == "completed" else "NULL",
                        completed_ts if pk_st == "completed" else "NULL",
                    ))
                    pki_id += 1
                pk_id += 1

        # Payments (include ~8% failed payment attempts before success or on cancelled orders)
        pmethod = "cash_at_store" if is_counter else weighted_choice([("vnpay", 52), ("momo", 36), ("cash_at_store", 12)])
        if not is_counter and pmethod in ("vnpay", "momo") and random.random() < 0.08:
            # Record a failed payment attempt (feeds Security Dashboard payment error rate!)
            fail_ts = sql_ts_plus_minutes(d_off, hour, minute, 5)
            payments_rows.append((
                str(pay_id), str(oid), sql_str(f"PAY-{pay_id:05d}"), sql_str(pmethod),
                sql_str(f"TXN-FAIL-{pay_id:05d}"), sql_num(total_amount), sql_str("VND"),
                sql_str("failed"), "NULL", "NULL", sql_str("Lỗi xác thực OTP / Hết hạn phiên cổng thanh toán"), fail_ts,
            ))
            pay_id += 1

        if pay_status in ("paid", "refunded"):
            p_st = "refunded" if pay_status == "refunded" else "successful"
            p_ts = sql_ts_plus_minutes(d_off, hour, minute, 12)
            payments_rows.append((
                str(pay_id), str(oid), sql_str(f"PAY-{pay_id:05d}"), sql_str(pmethod),
                sql_str(f"TXN-{pmethod.upper()}-{pay_id:05d}") if pmethod != "cash_at_store" else "NULL",
                sql_num(total_amount), sql_str("VND"), sql_str(p_st), p_ts, p_ts,
                sql_str("Thanh toán thành công" if p_st == "successful" else "Đã hoàn tiền theo yêu cầu"), p_ts,
            ))
            pay_id += 1
        elif pay_status == "failed":
            p_ts = sql_ts_plus_minutes(d_off, hour, minute, 8)
            payments_rows.append((
                str(pay_id), str(oid), sql_str(f"PAY-{pay_id:05d}"), sql_str(pmethod),
                sql_str(f"TXN-ERR-{pay_id:05d}"), sql_num(total_amount), sql_str("VND"),
                sql_str("failed"), "NULL", "NULL", sql_str("Giao dịch thất bại tại cổng thanh toán"), p_ts,
            ))
            pay_id += 1

        # Matching full conversion funnel in activity_logs for online orders
        if not is_counter:
            sess_id = f"sess-ord-{oid:05d}"
            dev = weighted_choice([("mobile", 64), ("desktop", 28), ("tablet", 8)])
            ip_h = hashlib.sha256(f"ord-{oid}".encode()).hexdigest()[:32]
            ua = random.choice(USER_AGENTS)
            first_pid, first_info = line_specs[0][0], line_specs[0][1]
            funnel_steps = [
                ("page_view", None, None, "/", {"referrer": utm_src or "direct"}, -18),
                ("product_view", "product", first_pid, f"/products/{first_info['slug']}", {"price": first_info["price"]}, -14),
                ("add_to_cart", "product", first_pid, "/cart", {"quantity": line_specs[0][2], "unit_price": first_info["price"]}, -9),
                ("begin_checkout", None, None, "/checkout", {"cart_total": subtotal, "items_count": len(line_specs)}, -4),
                ("purchase", "order", oid, "/checkout/success", {"order_code": order_code, "total_amount": total_amount, "payment_method": pmethod}, 0),
            ]
            for ev, ttype, tid, purl, meta, m_delta in funnel_steps:
                ev_ts = sql_ts_plus_minutes(d_off, hour, minute, max(0, 18 + m_delta))
                activity_rows.append((
                    str(act_id), sql_str(ev), sql_num(user_id), sql_str(sess_id),
                    sql_str(ttype), sql_num(tid), sql_str(utm_src), sql_str(utm_camp),
                    sql_str(dev), sql_str(purl), sql_json(meta), sql_str(ip_h), sql_str(ua), ev_ts,
                ))
                act_id += 1

    # 12. Extra non-converting browsing sessions in activity_logs (~1,500 sessions -> ~3,500+ extra events)
    # Gives realistic Conversion Funnel (~1800 page_view -> ~1100 product_view -> ~500 add_to_cart -> ~320 begin_checkout -> ~280 purchase)
    for s_idx in range(1, 1520):
        month_idx = random.choices(range(6), weights=[10, 11.5, 13, 14.5, 16.5, 19], k=1)[0]
        d_off = min(-179 + month_idx * 30 + random.randint(0, 29), 0)
        hour = random.randint(7, 23)
        minute = random.randint(0, 50)
        utm_src, _, utm_camp = pick_utm()
        dev = weighted_choice([("mobile", 65), ("desktop", 27), ("tablet", 8)])
        uid = random.choice(active_customer_ids) if random.random() < 0.35 else None
        sess_id = f"sess-vis-{s_idx:05d}"
        ip_h = hashlib.sha256(f"vis-{s_idx}".encode()).hexdigest()[:32]
        ua = random.choice(USER_AGENTS)
        landing_url = "/chien-dich/flash-sale" if utm_camp and "flash" in utm_camp else random.choice(["/", "/bai-viet/tang-huyet-ap", "/san-pham"])

        # Step 1: page_view (100%)
        activity_rows.append((
            str(act_id), sql_str("page_view"), sql_num(uid), sql_str(sess_id),
            "NULL", "NULL", sql_str(utm_src), sql_str(utm_camp),
            sql_str(dev), sql_str(landing_url), sql_json({"referrer": utm_src or "direct"}),
            sql_str(ip_h), sql_str(ua), sql_ts(d_off, hour, minute),
        ))
        act_id += 1

        # Optional search (~38%)
        if random.random() < 0.38:
            kw = random.choice(SEARCH_KEYWORDS)
            activity_rows.append((
                str(act_id), sql_str("search"), sql_num(uid), sql_str(sess_id),
                "NULL", "NULL", sql_str(utm_src), sql_str(utm_camp),
                sql_str(dev), sql_str("/search"), sql_json({"keyword": kw, "results_count": random.randint(1, 12)}),
                sql_str(ip_h), sql_str(ua), sql_ts_plus_minutes(d_off, hour, minute, 2),
            ))
            act_id += 1

        # Step 2: product_view (~56% of non-buying sessions)
        if random.random() < 0.56:
            pid = random.choice(all_pids)
            info = prod_info[pid]
            activity_rows.append((
                str(act_id), sql_str("product_view"), sql_num(uid), sql_str(sess_id),
                sql_str("product"), str(pid), sql_str(utm_src), sql_str(utm_camp),
                sql_str(dev), sql_str(f"/products/{info['slug']}"),
                sql_json({"price": info["price"], "from_article_id": random.randint(1, 14) if landing_url.startswith("/bai-viet") else None}),
                sql_str(ip_h), sql_str(ua), sql_ts_plus_minutes(d_off, hour, minute, 4),
            ))
            act_id += 1

            # Step 3: add_to_cart (~32% of product_view)
            if random.random() < 0.32:
                qty = random.choice([1, 1, 2])
                activity_rows.append((
                    str(act_id), sql_str("add_to_cart"), sql_num(uid), sql_str(sess_id),
                    sql_str("product"), str(pid), sql_str(utm_src), sql_str(utm_camp),
                    sql_str(dev), sql_str("/cart"), sql_json({"quantity": qty, "unit_price": info["price"]}),
                    sql_str(ip_h), sql_str(ua), sql_ts_plus_minutes(d_off, hour, minute, 7),
                ))
                act_id += 1

                # Step 4: begin_checkout (~30% of add_to_cart -> abandoned checkout)
                if random.random() < 0.30:
                    activity_rows.append((
                        str(act_id), sql_str("begin_checkout"), sql_num(uid), sql_str(sess_id),
                        "NULL", "NULL", sql_str(utm_src), sql_str(utm_camp),
                        sql_str(dev), sql_str("/checkout"), sql_json({"cart_total": info["price"] * qty, "items_count": 1}),
                        sql_str(ip_h), sql_str(ua), sql_ts_plus_minutes(d_off, hour, minute, 11),
                    ))
                    act_id += 1

    # 13. Audit Logs (Security Dashboard: login_success, login_failed + brute-force bursts, account_locked, suspicious_payment)
    for _ in range(110):
        d_off = random.randint(-179, 0)
        uid = random.choice([1] + pharmacist_ids + staff_ids + active_customer_ids[:20])
        audit_rows.append((
            str(aud_id), str(uid), sql_str("login_success"), sql_str("user"), str(uid),
            sql_str(random.choice(NORMAL_IPS)), sql_str(random.choice(USER_AGENTS)),
            sql_ts(d_off, random.randint(7, 22), random.randint(0, 59)),
        ))
        aud_id += 1

    # Scattered normal login_failed
    for _ in range(42):
        d_off = random.randint(-179, 0)
        uid = random.choice(active_customer_ids)
        audit_rows.append((
            str(aud_id), str(uid), sql_str("login_failed"), sql_str("user"), str(uid),
            sql_str(random.choice(NORMAL_IPS)), sql_str(random.choice(USER_AGENTS)),
            sql_ts(d_off, random.randint(7, 23), random.randint(0, 59)),
        ))
        aud_id += 1

    # 3 Brute-force attack bursts leading to account_locked (IDs 15, 45, 58)
    bursts = [(15, -45, SUSPICIOUS_IPS[0]), (45, -18, SUSPICIOUS_IPS[1]), (58, -3, SUSPICIOUS_IPS[2])]
    for target_uid, b_day, bad_ip in bursts:
        for attempt in range(7):
            audit_rows.append((
                str(aud_id), str(target_uid), sql_str("login_failed"), sql_str("user"), str(target_uid),
                sql_str(bad_ip), sql_str("Python-urllib/3.12 (Suspicious Bot Demo)"),
                sql_ts_plus_minutes(b_day, 23, 5, attempt),
            ))
            aud_id += 1
        audit_rows.append((
            str(aud_id), str(target_uid), sql_str("account_locked"), sql_str("user"), str(target_uid),
            sql_str(bad_ip), sql_str("System Auto-Lock after 5+ failed logins"),
            sql_ts_plus_minutes(b_day, 23, 5, 8),
        ))
        aud_id += 1

    # 12 suspicious_payment alerts
    for s_pay in range(12):
        d_off = random.randint(-160, -1)
        audit_rows.append((
            str(aud_id), str(random.choice(active_customer_ids)), sql_str("suspicious_payment"),
            sql_str("payment"), str(random.randint(1, max(1, pay_id - 1))),
            sql_str(random.choice(SUSPICIOUS_IPS)), sql_str("Callback signature mismatch / duplicate probe"),
            sql_ts(d_off, random.randint(0, 23), random.randint(0, 59)),
        ))
        aud_id += 1

    # 14. Carts & Cart Items (12 carts)
    carts_rows = []
    cart_items_rows = []
    ci_id = 1
    for cid_idx in range(1, 13):
        c_uid = active_customer_ids[cid_idx]
        c_st = random.choice(["active", "abandoned", "converted"])
        carts_rows.append((str(cid_idx), str(c_uid), sql_str(c_st)))
        for pid in random.sample(non_rx_pids, random.choice([1, 2])):
            cart_items_rows.append((str(ci_id), str(cid_idx), str(pid), str(random.choice([1, 2])), sql_num(prod_info[pid]["price"])))
            ci_id += 1

    # 15. Product Reviews (~115 verified non-prescription reviews)
    review_samples = [
        (5, "Sản phẩm đóng gói cẩn thận", "Nhận tại quầy nhanh gọn, dược sĩ tư vấn nhiệt tình."),
        (5, "Rất hài lòng", "Hàng chuẩn, hạn sử dụng còn rất xa, quét mã kiểm tra lô rõ ràng."),
        (4, "Tốt, tiện lợi", "Đặt online trước rồi ghé quầy lấy không phải chờ lâu."),
        (4, "Chất lượng ổn", "Giá hợp lý khi áp mã giảm giá trên trang chiến dịch."),
        (3, "Tạm ổn", "Cuối tuần quầy hơi đông nên chờ khoảng 10 phút."),
        (2, "Cần cải thiện đóng gói", "Hộp ngoài hơi móp nhẹ nhưng sản phẩm bên trong nguyên vẹn."),
    ]
    random.shuffle(completed_non_rx_items)
    used_user_oi = set()
    for oi_ref, pid, uid, d_off in completed_non_rx_items[:120]:
        if (uid, oi_ref) in used_user_oi:
            continue
        used_user_oi.add((uid, oi_ref))
        rating, title, content = weighted_choice([(r, 35 if r[0] == 5 else (30 if r[0] == 4 else (10 if r[0] == 3 else 4))) for r in review_samples])
        product_reviews_rows.append((
            str(rev_id), str(pid), str(uid), str(oi_ref), str(rating),
            sql_str(title), sql_str(content), sql_str("published"),
            sql_ts(min(0, d_off + random.randint(1, 5)), random.randint(9, 21), 0),
        ))
        rev_id += 1

    # 16. Chat Conversations & Messages (96 conversations for Pharmacist SLA Dashboard)
    chat_conv_rows = []
    chat_msg_rows = []
    cm_id = 1
    chat_subjects = [
        "Tư vấn cách dùng thuốc hạ sốt", "Hỏi về tương tác thuốc huyết áp", "Cách chọn máy đo huyết áp",
        "Tư vấn bổ sung Vitamin C và Kẽm", "Hỏi hạn sử dụng và giữ thuốc kê đơn", "Tư vấn chăm sóc da dị ứng",
    ]
    for cc_id in range(1, 97):
        d_off = random.randint(-175, 0)
        hour = random.randint(8, 21)
        minute = random.randint(0, 45)
        c_uid = random.choice(active_customer_ids)
        ph_id = random.choice(pharmacist_ids)
        sla_lo, sla_hi = pharmacist_sla[ph_id]
        resp_min = random.randint(max(3, sla_lo - 4), max(8, sla_hi - 8))
        st = "closed" if d_off < -1 else random.choice(["open", "waiting", "closed"])
        start_ts = sql_ts(d_off, hour, minute)
        first_resp_ts = sql_ts_plus_minutes(d_off, hour, minute, resp_min) if st != "waiting" else "NULL"
        last_msg_ts = sql_ts_plus_minutes(d_off, hour, minute, resp_min + 12) if first_resp_ts != "NULL" else start_ts
        closed_ts = sql_ts_plus_minutes(d_off, hour, minute, resp_min + 20) if st == "closed" else "NULL"
        chat_conv_rows.append((
            str(cc_id), str(c_uid), str(ph_id), sql_str(random.choice(["chat", "question"])),
            sql_str(st), sql_str(random.choice(chat_subjects)), start_ts, first_resp_ts, last_msg_ts, closed_ts,
        ))
        chat_msg_rows.append((str(cm_id), str(cc_id), str(c_uid), sql_str("text"), sql_str("Chào dược sĩ, mình cần tư vấn thông tin sản phẩm (tin nhắn mô phỏng)."), start_ts))
        cm_id += 1
        if first_resp_ts != "NULL":
            chat_msg_rows.append((str(cm_id), str(cc_id), str(ph_id), sql_str("text"), sql_str("Chào bạn, dược sĩ đã tiếp nhận câu hỏi và hỗ trợ hướng dẫn tra cứu (mô phỏng đồ án)."), first_resp_ts))
            cm_id += 1
            chat_msg_rows.append((str(cm_id), str(cc_id), str(c_uid), sql_str("text"), sql_str("Cảm ơn dược sĩ nhiều ạ!"), last_msg_ts))
            cm_id += 1

    # 17. Medication Reminders & Reminder Logs (~40 reminders for chronic buyers)
    rem_rows = []
    rem_log_rows = []
    rl_id = 1
    random.shuffle(chronic_order_items)
    for rem_id, (oi_ref, pid, uid, d_off) in enumerate(chronic_order_items[:40], start=1):
        info = prod_info[pid]
        est = info["est_days"] or 30
        rem_rows.append((
            str(rem_id), str(uid), str(pid), str(oi_ref), sql_str("suggested"),
            sql_str(info["name"]), sql_str("Nhắc lịch tái mua định kỳ (mô phỏng)"),
            str(est), "1", str(est), sql_date(d_off), sql_date(d_off + est),
            sql_ts(min(7, d_off + est - 3), 8, 30), sql_str("active" if d_off + est >= -5 else "completed"),
        ))
        for k_log in range(random.randint(2, 4)):
            sched_off = min(0, d_off + k_log * 25)
            l_st = weighted_choice([("sent", 85), ("failed", 8), ("pending", 7)])
            rem_log_rows.append((
                str(rl_id), str(rem_id), sql_ts(sched_off, 8, 30),
                sql_ts(sched_off, 8, 31) if l_st == "sent" else "NULL",
                sql_str(random.choice(["in_app", "email"])), sql_str(l_st),
                sql_str(f"Nhắc lịch tái mua {info['name']} sắp đến hạn."),
            ))
            rl_id += 1

    # 18. Diseases & Articles (SEO Y tế)
    diseases_rows = [
        ("1", "NULL", "NULL", sql_str("Bệnh tim mạch"), sql_str("benh-tim-mach"), sql_str("Nhóm bệnh lý liên quan đến tim và mạch máu"), "TRUE", "1"),
        ("2", "NULL", "NULL", sql_str("Bệnh nội tiết – chuyển hóa"), sql_str("benh-noi-tiet-chuyen-hoa"), sql_str("Các rối loạn nội tiết và chuyển hóa mạn tính"), "TRUE", "2"),
        ("3", "NULL", "NULL", sql_str("Bệnh hô hấp"), sql_str("benh-ho-hap"), sql_str("Các bệnh lý đường hô hấp trên và dưới"), "FALSE", "3"),
        ("4", "NULL", "NULL", sql_str("Bệnh tiêu hóa"), sql_str("benh-tieu-hoa"), sql_str("Các vấn đề sức khỏe đường tiêu hóa thường gặp"), "FALSE", "4"),
        ("5", "NULL", "NULL", sql_str("Bệnh cơ xương khớp"), sql_str("benh-co-xuong-khop"), sql_str("Các bệnh lý về cơ, xương và khớp"), "TRUE", "5"),
        ("6", "NULL", "NULL", sql_str("Chăm sóc da & Dị ứng"), sql_str("cham-soc-da-di-ung"), sql_str("Các vấn đề da liễu và phản ứng dị ứng phổ biến"), "FALSE", "6"),
        ("7", "1", sql_str("I10"), sql_str("Tăng huyết áp"), sql_str("tang-huyet-ap"), sql_str("Theo dõi huyết áp tại nhà và tuân thủ đơn thuốc."), "TRUE", "1"),
        ("8", "2", sql_str("E11"), sql_str("Đái tháo đường típ 2"), sql_str("dai-thao-duong-tip-2"), sql_str("Kiểm soát đường huyết và chế độ dinh dưỡng."), "TRUE", "1"),
        ("9", "3", sql_str("J06"), sql_str("Cảm cúm & Viêm đường hô hấp trên"), sql_str("cam-cum-ho-hap"), sql_str("Nhận biết triệu chứng cảm cúm thông thường."), "FALSE", "1"),
        ("10", "4", sql_str("K29"), sql_str("Viêm dạ dày – trào ngược"), sql_str("viem-da-day-trao-nguoc"), sql_str("Lưu ý ăn uống và chăm sóc hệ tiêu hóa."), "FALSE", "1"),
        ("11", "5", sql_str("M19"), sql_str("Thoái hóa khớp"), sql_str("thoai-hoa-khop"), sql_str("Vận động hợp lý và hỗ trợ sức khỏe sụn khớp."), "TRUE", "1"),
        ("12", "6", sql_str("L20"), sql_str("Viêm da dị ứng theo mùa"), sql_str("viem-da-di-ung"), sql_str("Chăm sóc hàng rào bảo vệ da nhạy cảm."), "FALSE", "1"),
    ]

    articles_def = [
        (1, 7, 2, "disease_guide", "Hướng dẫn đo huyết áp tại nhà đúng cách cho người tăng huyết áp", "huong-dan-do-huyet-ap-tai-nha", "đo huyết áp tại nhà", "MedicalWebPage", "published", -140, 1280, [1, 52], [1]),
        (2, 8, 3, "disease_guide", "Cách theo dõi đường huyết mao mạch cho người đái tháo đường típ 2", "theo-doi-duong-huyet-tai-nha", "theo dõi đường huyết", "MedicalWebPage", "published", -130, 960, [2, 54, 55], [2]),
        (3, 9, 16, "symptom_guide", "Phân biệt cảm lạnh thông thường và cúm mùa: Khi nào cần gặp bác sĩ?", "phan-biet-cam-lanh-va-cum-mua", "phân biệt cảm lạnh và cúm", "MedicalWebPage", "published", -115, 1540, [17, 20, 51], [17]),
        (4, None, 2, "ingredient_guide", "Paracetamol 500mg: Những lưu ý quan trọng về liều dùng an toàn", "luu-y-paracetamol-500mg", "paracetamol 500mg", "Drug", "published", -105, 1890, [17, 20], [17]),
        (5, None, 17, "ingredient_guide", "Vitamin C 500mg và vai trò đối với hệ miễn dịch hằng ngày", "vitamin-c-va-he-mien-dich", "vitamin c tăng đề kháng", "Article", "published", -95, 1420, [35, 39], [31]),
        (6, 10, 3, "disease_guide", "Chế độ sinh hoạt khoa học cho người hay bị trào ngược dạ dày", "che-do-sinh-hoat-trao-nguoc-da-day", "trào ngược dạ dày", "MedicalWebPage", "published", -85, 870, [10, 25], [10]),
        (7, 11, 2, "disease_guide", "Chăm sóc khớp gối và bổ sung dưỡng chất cho người trung niên", "cham-soc-khop-goi-trung-nien", "chăm sóc khớp gối", "MedicalWebPage", "published", -75, 760, [36, 40], [32, 35]),
        (8, 12, 17, "health_tip", "Quy trình phục hồi da nhạy cảm khi thay đổi thời tiết", "phuc-hoi-da-nhay-cam", "chăm sóc da nhạy cảm", "Article", "published", -65, 1120, [32, 62, 63], [28]),
        (9, None, 16, "medication_usage", "Vì sao cần tuân thủ hạn sử dụng và nguyên tắc FEFO khi bảo quản thuốc?", "nguyen-tac-bao-quan-thuoc-fefo", "bảo quản thuốc tại nhà", "FAQPage", "published", -55, 680, [53, 60], []),
        (10, 7, 2, "health_tip", "Omega-3 và Coenzyme Q10 trong chế độ dinh dưỡng tim mạch", "omega-3-coq10-tim-mach", "omega 3 tim mạch", "Article", "published", -45, 930, [37, 48], [33, 41]),
        (11, 9, 16, "medication_usage", "Hướng dẫn vệ sinh mũi họng bằng nước muối sinh lý đúng cách", "ve-sinh-mui-hong-nuoc-muoi", "vệ sinh mũi họng", "FAQPage", "published", -35, 1310, [26, 27, 61], [19]),
        (12, 10, 3, "ingredient_guide", "Men vi sinh và chất xơ hòa tan: Khác nhau như thế nào?", "men-vi-sinh-va-chat-xo-hoa-tan", "men vi sinh chất xơ", "Article", "published", -25, 840, [34, 50], [30, 43]),
        (13, 1, 2, "health_tip", "5 thói quen buổi sáng tốt cho huyết áp và giấc ngủ", "thoi-quen-tot-cho-huyet-ap", "thói quen tốt cho huyết áp", "Article", "published", -15, 620, [52, 43], []),
        (14, 3, 16, "health_tip", "Chuẩn bị tủ thuốc gia đình cơ bản mùa giao mùa", "tu-thuoc-gia-dinh-co-ban", "tủ thuốc gia đình", "FAQPage", "published", -7, 1050, [17, 19, 51, 58, 60], [17]),
        (15, 6, None, "health_tip", "Lưu ý chọn sữa rửa mặt dịu nhẹ cho làn da dễ kích ứng", "chon-sua-rua-mat-da-nhay-cam", "sữa rửa mặt dịu nhẹ", "Article", "pending_review", -2, 0, [62], []),
        (16, 2, None, "disease_guide", "Gợi ý thực đơn chỉ số đường huyết thấp (Bản nháp)", "thuc-don-duong-huyet-thap", "thực đơn đường huyết thấp", "MedicalWebPage", "draft", -1, 0, [2, 54], []),
    ]
    articles_rows = []
    art_prod_rows = []
    art_ing_rows = []
    ap_id = 1
    ai_id = 1
    for a in articles_def:
        aid, dis_id, rev_by, atype, title, slug, kw, stype, st, d_off, views, rel_pids, rel_ings = a
        sub_ts = sql_ts(d_off - 3, 9, 0) if st != "draft" else "NULL"
        rev_ts = sql_ts(d_off - 1, 14, 0) if rev_by is not None else "NULL"
        pub_ts = sql_ts(d_off, 10, 0) if st == "published" else "NULL"
        next_rev = sql_date(d_off + 180) if st == "published" else "NULL"
        articles_rows.append((
            str(aid), sql_num(dis_id), "1", sql_num(rev_by), sql_str(atype), sql_str(title), sql_str(slug),
            sql_str(f"Tóm tắt kiến thức mô phỏng về {kw} giúp người dùng tra cứu nhanh."),
            sql_str(f"<p>Nội dung bài viết SEO y tế mô phỏng cho chủ đề <strong>{title}</strong>. Dữ liệu phục vụ đồ án môn Thương mại điện tử.</p>"),
            sql_str("Nội dung chỉ mang tính tham khảo mô phỏng cho đồ án, không thay thế chẩn đoán hoặc chỉ định điều trị của bác sĩ."),
            sql_str(f"{title} | F1 Online Pharmacy"),
            sql_str(f"Tìm hiểu về {kw}, hướng dẫn chăm sóc sức khỏe và sản phẩm liên quan tại Nhà thuốc F1."),
            sql_str(kw), sql_str(stype), str(random.randint(3, 6)), str(views),
            sql_str(st), sub_ts, rev_ts, pub_ts, next_rev,
        ))
        for disp_idx, rpid in enumerate(rel_pids):
            if rpid in prod_info:
                rel_t = "related_device" if prod_info[rpid]["product_type"] == "medical_device" else "mentioned"
                art_prod_rows.append((str(ap_id), str(aid), str(rpid), sql_str(rel_t), str(disp_idx)))
                ap_id += 1
        for i_idx, ring in enumerate(rel_ings):
            if 1 <= ring <= len(ingredients_rows):
                art_ing_rows.append((str(ai_id), str(aid), str(ring), sql_bool(i_idx == 0)))
                ai_id += 1

    # Now emit tables in strict FK dependency order!
    # purchase_receipts
    pr_rows = []
    for r_idx, r_day in enumerate(receipt_days, start=1):
        tot = receipt_totals[r_idx]
        pr_rows.append((
            str(r_idx), sql_str(f"PN-2026-{r_idx:03d}"), str(((r_idx - 1) % len(SUPPLIERS)) + 1),
            sql_ts(r_day, 9, 0), sql_str("confirmed"), sql_num(tot), "0.00", sql_num(tot),
            "4", "1", sql_ts(r_day, 10, 30),
        ))
    lines.extend(format_inserts(
        "purchase_receipts",
        ["id", "receipt_code", "supplier_id", "receipt_date", "status", "subtotal", "discount_amount", "total_amount", "created_by", "confirmed_by", "confirmed_at"],
        pr_rows,
    ))
    stats["purchase_receipts"] = len(pr_rows)

    # product_batches (with final qty_on_hand & reserved after order allocations!)
    pb_rows = []
    pri_rows = []
    for idx_b, b in enumerate(batches_meta, start=1):
        # Guarantee CHECK reserved_quantity <= quantity_on_hand
        assert 0 <= b["reserved"] <= b["qty_on_hand"], f"Batch invariant failed: {b}"
        pb_rows.append((
            str(b["id"]), str(b["product_id"]), str(b["receipt_id"]), sql_str(b["batch_number"]),
            sql_str(f"BC-{b['batch_number']}"), sql_str(f"QR-{b['batch_number']}"),
            str(b["qty_rec"]), str(b["qty_on_hand"]), str(b["reserved"]),
            sql_date(b["mfg_days"]), sql_date(b["exp_days"]), sql_num(b["unit_cost"]),
            sql_bool(b["is_blocked"]), sql_str(b["block_reason"]),
        ))
        pri_rows.append((
            str(idx_b), str(b["receipt_id"]), str(b["product_id"]), str(b["id"]),
            str(b["qty_rec"]), sql_num(b["unit_cost"]), sql_num(b["qty_rec"] * b["unit_cost"]),
        ))
    lines.extend(format_inserts(
        "product_batches",
        [
            "id", "product_id", "purchase_receipt_id", "batch_number", "barcode", "qr_code",
            "quantity_received", "quantity_on_hand", "reserved_quantity",
            "manufacture_date", "expiry_date", "unit_cost", "is_blocked", "block_reason",
        ],
        pb_rows,
    ))
    stats["product_batches"] = len(pb_rows)

    lines.extend(format_inserts(
        "purchase_receipt_items",
        ["id", "receipt_id", "product_id", "batch_id", "quantity", "unit_cost", "line_total"],
        pri_rows,
    ))
    stats["purchase_receipt_items"] = len(pri_rows)

    lines.extend(format_inserts(
        "inventory_transactions",
        ["id", "product_id", "batch_id", "user_id", "transaction_type", "quantity", "reference_type", "reference_id", "note", "created_at"],
        inv_txn_rows,
    ))
    stats["inventory_transactions"] = len(inv_txn_rows)

    lines.extend(format_inserts("carts", ["id", "user_id", "status"], carts_rows))
    stats["carts"] = len(carts_rows)
    lines.extend(format_inserts("cart_items", ["id", "cart_id", "product_id", "quantity", "unit_price_snapshot"], cart_items_rows))
    stats["cart_items"] = len(cart_items_rows)

    lines.extend(format_inserts(
        "vouchers",
        ["id", "code", "name", "description", "discount_type", "discount_value", "min_order_amount", "max_discount_amount", "usage_limit", "per_user_limit", "starts_at", "ends_at", "is_flash_sale", "status"],
        voucher_rows,
    ))
    stats["vouchers"] = len(voucher_rows)

    lines.extend(format_inserts("voucher_categories", ["id", "voucher_id", "category_id"], vcat_rows))
    stats["voucher_categories"] = len(vcat_rows)

    lines.extend(format_inserts(
        "orders",
        [
            "id", "order_code", "user_id", "created_by", "voucher_id", "order_channel",
            "utm_source", "utm_medium", "utm_campaign", "fulfillment_method", "status", "payment_status",
            "subtotal", "discount_amount", "total_amount", "paid_amount", "cancel_reason",
            "placed_at", "expires_at", "completed_at", "cancelled_at", "created_at",
        ],
        orders_rows,
    ))
    stats["orders"] = len(orders_rows)

    lines.extend(format_inserts(
        "order_items",
        ["id", "order_id", "product_id", "product_name_snapshot", "sku_snapshot", "unit_snapshot", "quantity", "unit_price", "discount_amount", "line_total", "created_at"],
        order_items_rows,
    ))
    stats["order_items"] = len(order_items_rows)

    lines.extend(format_inserts(
        "order_item_batches",
        ["id", "order_item_id", "batch_id", "quantity_allocated", "quantity_reserved", "quantity_picked", "unit_cost_snapshot"],
        order_item_batches_rows,
    ))
    stats["order_item_batches"] = len(order_item_batches_rows)

    lines.extend(format_inserts(
        "order_status_histories",
        ["id", "order_id", "old_status", "new_status", "changed_by", "note", "created_at"],
        order_histories_rows,
    ))
    stats["order_status_histories"] = len(order_histories_rows)

    lines.extend(format_inserts(
        "prescriptions",
        ["id", "user_id", "order_id", "prescription_code", "file_path", "original_filename", "mime_type", "file_size", "original_prescription_presented", "doctor_name", "clinic_name", "issued_date", "status", "uploaded_at"],
        prescriptions_rows,
    ))
    stats["prescriptions"] = len(prescriptions_rows)

    lines.extend(format_inserts(
        "prescription_items",
        ["id", "prescription_id", "product_id", "medicine_name", "dosage", "frequency", "duration_days", "quantity", "instructions"],
        prescription_items_rows,
    ))
    stats["prescription_items"] = len(prescription_items_rows)

    lines.extend(format_inserts(
        "prescription_reviews",
        ["id", "prescription_id", "pharmacist_id", "decision", "review_note", "hold_duration_hours", "reviewed_at"],
        prescription_reviews_rows,
    ))
    stats["prescription_reviews"] = len(prescription_reviews_rows)

    lines.extend(format_inserts(
        "payments",
        ["id", "order_id", "payment_code", "payment_method", "provider_transaction_id", "amount", "currency", "status", "paid_at", "verified_at", "note", "created_at"],
        payments_rows,
    ))
    stats["payments"] = len(payments_rows)

    lines.extend(format_inserts(
        "inventory_reservations",
        ["id", "order_id", "prescription_review_id", "reserved_by", "status", "reserved_at", "expires_at", "released_at", "release_reason"],
        reservations_rows,
    ))
    stats["inventory_reservations"] = len(reservations_rows)

    lines.extend(format_inserts(
        "inventory_reservation_items",
        ["id", "reservation_id", "order_item_batch_id", "batch_id", "quantity_reserved", "quantity_released", "quantity_consumed"],
        reservation_items_rows,
    ))
    stats["inventory_reservation_items"] = len(reservation_items_rows)

    lines.extend(format_inserts(
        "pickup_records",
        ["id", "order_id", "pickup_code", "processed_by", "pickup_status", "picked_up_at"],
        pickup_rows,
    ))
    stats["pickup_records"] = len(pickup_rows)

    lines.extend(format_inserts(
        "pickup_record_items",
        ["id", "pickup_record_id", "order_item_batch_id", "batch_id", "quantity_picked", "scanned_barcode", "verified_at"],
        pickup_items_rows,
    ))
    stats["pickup_record_items"] = len(pickup_items_rows)

    lines.extend(format_inserts(
        "voucher_redemptions",
        ["id", "voucher_id", "user_id", "order_id", "discount_amount", "status", "redeemed_at", "reversed_at"],
        voucher_redemptions_rows,
    ))
    stats["voucher_redemptions"] = len(voucher_redemptions_rows)

    lines.extend(format_inserts(
        "product_reviews",
        ["id", "product_id", "user_id", "order_item_id", "rating", "title", "content", "status", "created_at"],
        product_reviews_rows,
    ))
    stats["product_reviews"] = len(product_reviews_rows)

    lines.extend(format_inserts(
        "chat_conversations",
        ["id", "customer_id", "pharmacist_id", "conversation_type", "status", "subject", "started_at", "first_response_at", "last_message_at", "closed_at"],
        chat_conv_rows,
    ))
    stats["chat_conversations"] = len(chat_conv_rows)

    lines.extend(format_inserts(
        "chat_messages",
        ["id", "conversation_id", "sender_id", "message_type", "message_text", "created_at"],
        chat_msg_rows,
    ))
    stats["chat_messages"] = len(chat_msg_rows)

    lines.extend(format_inserts(
        "medication_reminders",
        ["id", "user_id", "product_id", "source_order_item_id", "reminder_type", "medication_name", "dosage_instruction", "estimated_usage_days", "frequency_per_day", "frequency_days", "start_date", "next_reorder_date", "next_reminder_at", "status"],
        rem_rows,
    ))
    stats["medication_reminders"] = len(rem_rows)

    lines.extend(format_inserts(
        "reminder_logs",
        ["id", "reminder_id", "scheduled_at", "sent_at", "channel", "status", "message"],
        rem_log_rows,
    ))
    stats["reminder_logs"] = len(rem_log_rows)

    lines.extend(format_inserts(
        "activity_logs",
        ["id", "event_type", "user_id", "session_id", "target_type", "target_id", "utm_source", "utm_campaign", "device_type", "page_url", "metadata", "ip_hash", "user_agent", "created_at"],
        activity_rows,
    ))
    stats["activity_logs"] = len(activity_rows)

    lines.extend(format_inserts(
        "audit_logs",
        ["id", "user_id", "action", "entity_type", "entity_id", "ip_address", "user_agent", "created_at"],
        audit_rows,
    ))
    stats["audit_logs"] = len(audit_rows)

    lines.extend(format_inserts(
        "diseases",
        ["id", "parent_id", "icd10_code", "name", "slug", "summary", "is_chronic", "display_order"],
        diseases_rows,
    ))
    stats["diseases"] = len(diseases_rows)

    lines.extend(format_inserts(
        "articles",
        [
            "id", "disease_id", "author_id", "reviewed_by", "article_type", "title", "slug", "excerpt",
            "content", "medical_disclaimer", "seo_title", "seo_description", "focus_keyword", "schema_type",
            "reading_time_minutes", "view_count", "status", "submitted_at", "reviewed_at", "published_at", "next_review_date",
        ],
        articles_rows,
    ))
    stats["articles"] = len(articles_rows)

    lines.extend(format_inserts("article_products", ["id", "article_id", "product_id", "relation_type", "display_order"], art_prod_rows))
    stats["article_products"] = len(art_prod_rows)

    lines.extend(format_inserts("article_ingredients", ["id", "article_id", "ingredient_id", "is_primary"], art_ing_rows))
    stats["article_ingredients"] = len(art_ing_rows)

    lines.append("\nCOMMIT;")

    SQL_OUT.parent.mkdir(parents=True, exist_ok=True)
    SQL_OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")

    # Write dataset summary for Chapter 3 of the report
    event_counts = Counter(r[1].strip("'") for r in activity_rows)
    audit_counts = Counter(r[2].strip("'") for r in audit_rows)
    aging_counts = Counter()
    for b in batches_meta:
        e = b["exp_days"]
        if e <= 0:
            aging_counts["<= 0 ngày (Đã hết hạn)"] += 1
        elif e <= 30:
            aging_counts["1–30 ngày (Cận date khẩn)"] += 1
        elif e <= 90:
            aging_counts["31–90 ngày (Cảnh báo cận date)"] += 1
        elif e <= 180:
            aging_counts["91–180 ngày (Trung bình)"] += 1
        else:
            aging_counts["> 180 ngày (An toàn)"] += 1

    md = [
        "# Thống kê Mô tả Bộ Dữ liệu Mô phỏng (F1 Online Pharmacy – TV3)",
        "",
        f"- **Script sinh dữ liệu:** `database/dataset/generate_full_seed.py` (Random seed: `{SEED}`)",
        "- **File SQL đầu ra:** `database/seeders/seed_full.sql` (tương thích 100% `database/schema.sql` v2.1 – 43 bảng)",
        f"- **Khoảng thời gian mô phỏng:** 180 ngày (~6 tháng, cố định ngày mốc `{ANCHOR_DATE}` để số liệu ổn định giữa báo cáo và buổi bảo vệ)",
        f"- **Tổng doanh thu đơn hoàn tất (`completed`):** {revenue_completed:,} VNĐ",
        "",
        "## 1. Số lượng bản ghi theo 43 bảng",
        "| STT | Bảng | Số bản ghi |",
        "|---:|---|---:|",
    ]
    for i, (tbl, cnt) in enumerate(stats.items(), start=1):
        md.append(f"| {i} | `{tbl}` | {cnt:,} |")
    md.append(f"| | **Tổng cộng** | **{sum(stats.values()):,}** |")

    md += [
        "",
        "## 2. Phân bố đơn hàng theo trạng thái (`orders`)",
        "| Trạng thái | Số đơn |",
        "|---|---:|",
    ]
    for st, cnt in orders_by_status.most_common():
        md.append(f"| `{st}` | {cnt} |")

    md += [
        "",
        "## 3. Phân bố đơn hàng theo nguồn UTM / Kênh (`orders`)",
        "| Nguồn (`utm_source` / Kênh) | Số đơn |",
        "|---|---:|",
    ]
    for src, cnt in orders_by_utm.most_common():
        md.append(f"| `{src}` | {cnt} |")

    md += [
        "",
        "## 4. Phễu sự kiện hành vi (`activity_logs`)",
        "| Loại sự kiện (`event_type`) | Số bản ghi |",
        "|---|---:|",
    ]
    for ev in ["page_view", "search", "product_view", "add_to_cart", "begin_checkout", "purchase"]:
        md.append(f"| `{ev}` | {event_counts[ev]:,} |")

    md += [
        "",
        "## 5. Phân bố Aging lô thuốc (`product_batches`)",
        "| Nhóm hạn sử dụng | Số lô |",
        "|---|---:|",
    ]
    for k, v in aging_counts.items():
        md.append(f"| {k} | {v} |")

    md += [
        "",
        "## 6. Sự kiện giám sát an toàn (`audit_logs`)",
        "| Hành động (`action`) | Số bản ghi |",
        "|---|---:|",
    ]
    for k, v in audit_counts.most_common():
        md.append(f"| `{k}` | {v} |")

    SUMMARY_OUT.write_text("\n".join(md) + "\n", encoding="utf-8")
    print(f"Generated {SQL_OUT} ({SQL_OUT.stat().st_size:,} bytes, {sum(stats.values()):,} total rows across {len(stats)} tables)")
    print(f"Generated {SUMMARY_OUT}")


if __name__ == "__main__":
    main()
