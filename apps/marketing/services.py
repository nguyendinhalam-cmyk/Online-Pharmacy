from __future__ import annotations

from datetime import datetime
from typing import Any

from apps.analytics.services.filters import fetch_all_dicts, fetch_one_dict


def get_sitemap_entries(base_url: str) -> list[dict[str, str]]:
    """Tổng hợp danh sách URL động từ MySQL để xuất sitemap.xml chuẩn Technical SEO."""
    base = base_url.rstrip("/")
    today_iso = datetime.now().strftime("%Y-%m-%d")
    entries = [
        {"loc": f"{base}/", "lastmod": today_iso, "changefreq": "daily", "priority": "1.0"},
        {"loc": f"{base}/marketing/chien-dich/", "lastmod": today_iso, "changefreq": "daily", "priority": "0.9"},
        {"loc": f"{base}/marketing/bai-viet/", "lastmod": today_iso, "changefreq": "daily", "priority": "0.9"},
    ]

    for c in fetch_all_dicts("SELECT slug, updated_at FROM categories WHERE is_active = TRUE ORDER BY display_order"):
        entries.append({
            "loc": f"{base}/products/?category={c['slug']}",
            "lastmod": str(c.get("updated_at") or today_iso)[:10],
            "changefreq": "weekly",
            "priority": "0.8",
        })

    for p in fetch_all_dicts("SELECT slug, updated_at FROM products WHERE status = 'active' AND deleted_at IS NULL ORDER BY id"):
        entries.append({
            "loc": f"{base}/products/{p['slug']}/",
            "lastmod": str(p.get("updated_at") or today_iso)[:10],
            "changefreq": "weekly",
            "priority": "0.8",
        })

    for a in fetch_all_dicts("SELECT slug, updated_at, published_at FROM articles WHERE status = 'published' AND deleted_at IS NULL ORDER BY published_at DESC"):
        entries.append({
            "loc": f"{base}/marketing/bai-viet/{a['slug']}/",
            "lastmod": str(a.get("updated_at") or a.get("published_at") or today_iso)[:10],
            "changefreq": "monthly",
            "priority": "0.7",
        })

    return entries


def get_published_articles(
    article_type: str | None = None,
    search: str | None = None,
) -> list[dict[str, Any]]:
    clauses = ["a.status = 'published'", "a.deleted_at IS NULL"]
    params: list[Any] = []

    if article_type and article_type in (
        "disease_guide", "ingredient_guide", "symptom_guide", "medication_usage", "health_tip"
    ):
        clauses.append("a.article_type = %s")
        params.append(article_type)

    if search:
        like = f"%{search.strip()}%"
        clauses.append("(a.title LIKE %s OR a.excerpt LIKE %s OR a.focus_keyword LIKE %s)")
        params.extend([like, like, like])

    return fetch_all_dicts(
        f"""
        SELECT
            a.id, a.title, a.slug, a.article_type, a.excerpt, a.focus_keyword,
            a.reading_time_minutes, a.view_count, a.published_at, a.schema_type,
            d.name AS disease_name, d.slug AS disease_slug,
            u.full_name AS reviewer_name
        FROM articles a
        LEFT JOIN diseases d ON d.id = a.disease_id
        LEFT JOIN users u ON u.id = a.reviewed_by
        WHERE {' AND '.join(clauses)}
        ORDER BY a.published_at DESC
        """,
        params,
    )


def get_article_detail(slug: str) -> dict[str, Any] | None:
    article = fetch_one_dict(
        """
        SELECT
            a.id, a.title, a.slug, a.article_type, a.excerpt, a.content,
            a.medical_disclaimer, a.seo_title, a.seo_description, a.canonical_url,
            a.focus_keyword, a.schema_type, a.reading_time_minutes, a.view_count,
            a.published_at, a.updated_at,
            d.name AS disease_name, d.icd10_code,
            au.full_name AS author_name,
            rv.full_name AS reviewer_name,
            pp.qualification AS reviewer_qualification,
            pp.license_number AS reviewer_license
        FROM articles a
        LEFT JOIN diseases d ON d.id = a.disease_id
        LEFT JOIN users au ON au.id = a.author_id
        LEFT JOIN users rv ON rv.id = a.reviewed_by
        LEFT JOIN pharmacist_profiles pp ON pp.user_id = a.reviewed_by
        WHERE a.slug = %s AND a.status = 'published' AND a.deleted_at IS NULL
        LIMIT 1
        """,
        [slug],
    )
    if not article:
        return None

    related_products = fetch_all_dicts(
        """
        SELECT
            p.id, p.name, p.slug, p.sku, p.price, p.compare_at_price,
            p.is_prescription, p.unit, ap.relation_type
        FROM article_products ap
        JOIN products p ON p.id = ap.product_id
        WHERE ap.article_id = %s AND p.status = 'active'
        ORDER BY ap.display_order, p.id
        """,
        [article["id"]],
    )

    related_ingredients = fetch_all_dicts(
        """
        SELECT i.id, i.name, i.slug, ai.is_primary
        FROM article_ingredients ai
        JOIN ingredients i ON i.id = ai.ingredient_id
        WHERE ai.article_id = %s
        ORDER BY ai.is_primary DESC, i.name
        """,
        [article["id"]],
    )

    article["related_products"] = related_products
    article["related_ingredients"] = related_ingredients
    return article


def get_campaign_data() -> dict[str, Any]:
    """Dữ liệu cho Landing Page chiến dịch UTM: Flash Sale, Voucher & Sản phẩm ưu đãi."""
    vouchers = fetch_all_dicts(
        """
        SELECT
            v.id, v.code, v.name, v.description, v.discount_type, v.discount_value,
            v.min_order_amount, v.max_discount_amount, v.usage_limit, v.per_user_limit,
            v.starts_at, v.ends_at, v.is_flash_sale, v.status,
            COUNT(DISTINCT CASE WHEN vr.status = 'applied' THEN vr.id END) AS used_count,
            GROUP_CONCAT(DISTINCT c.name ORDER BY c.id SEPARATOR ', ') AS category_names
        FROM vouchers v
        LEFT JOIN voucher_redemptions vr ON vr.voucher_id = v.id
        LEFT JOIN voucher_categories vc ON vc.voucher_id = v.id
        LEFT JOIN categories c ON c.id = vc.category_id
        WHERE v.status = 'active' AND v.ends_at >= NOW()
        GROUP BY v.id
        ORDER BY v.is_flash_sale DESC, v.ends_at ASC
        """
    )

    flash_sales = [v for v in vouchers if v.get("is_flash_sale")]
    regular_vouchers = [v for v in vouchers if not v.get("is_flash_sale")]

    # Featured eligible products (Supplements & Healthcare/Medical Devices ONLY — Decree 81/2018 bans drug promos)
    featured_products = fetch_all_dicts(
        """
        SELECT
            p.id, p.name, p.slug, p.sku, p.price, p.compare_at_price,
            p.unit, p.is_prescription, p.product_type, c.name AS category_name
        FROM products p
        JOIN categories c ON c.id = p.category_id
        WHERE p.status = 'active'
          AND p.product_type IN ('supplement', 'healthcare', 'medical_device')
        ORDER BY (p.compare_at_price IS NOT NULL) DESC, p.price DESC
        LIMIT 8
        """
    )

    # Sample products for tester: include prescription, OTC (both blocked) and eligible supplements/devices
    sample_products_for_tester = fetch_all_dicts(
        """
        SELECT p.id, p.name, p.price, p.is_prescription, p.product_type, c.name AS category_name
        FROM products p
        JOIN categories c ON c.id = p.category_id
        WHERE p.status = 'active'
          AND p.id IN (1, 2, 17, 18, 35, 36, 37, 40, 51, 52, 54, 62)
        ORDER BY FIELD(p.product_type, 'prescription', 'otc', 'supplement', 'healthcare', 'medical_device'), p.id ASC
        """
    )

    return {
        "flash_sales": flash_sales,
        "regular_vouchers": regular_vouchers,
        "featured_products": featured_products,
        "tester_products": sample_products_for_tester,
    }


def validate_voucher_for_items(
    code: str,
    items: list[dict[str, Any]],
    user_id: int | None = None,
) -> dict[str, Any]:
    """
    Kiểm tra & tính giảm giá Voucher / Flash Sale tuân thủ Điều 100 Luật Thương mại & Nghị định 81/2018:
    - KHÔNG áp dụng khuyến mãi cho thuốc chữa bệnh (gồm cả thuốc kê đơn 'prescription' và thuốc không kê đơn 'otc').
    - Chỉ áp dụng cho Thực phẩm chức năng ('supplement') và Chăm sóc sức khỏe / Thiết bị y tế ('healthcare', 'medical_device').
    - Kiểm tra thời gian hiệu lực, lượt dùng tổng, lượt dùng/khách, danh mục & giá trị đơn tối thiểu.
    """
    clean_code = (code or "").strip().upper()
    if not clean_code:
        return {"valid": False, "message": "Vui lòng nhập mã Voucher / Flash Sale."}

    voucher = fetch_one_dict(
        """
        SELECT * FROM vouchers
        WHERE code = %s
        LIMIT 1
        """,
        [clean_code],
    )
    if not voucher:
        return {"valid": False, "message": f"Không tìm thấy mã '{clean_code}'."}

    if voucher["status"] != "active":
        return {"valid": False, "message": f"Mã '{clean_code}' hiện không hoạt động (trạng thái: {voucher['status']})."}

    now_check = fetch_one_dict(
        "SELECT (NOW() BETWEEN starts_at AND ends_at) AS in_window FROM vouchers WHERE id = %s",
        [voucher["id"]],
    )
    if not now_check.get("in_window"):
        return {"valid": False, "message": f"Mã '{clean_code}' chưa đến thời gian hoặc đã hết hạn áp dụng."}

    # Check total usage limit
    if voucher.get("usage_limit"):
        used_total = fetch_one_dict(
            "SELECT COUNT(*) AS cnt FROM voucher_redemptions WHERE voucher_id = %s AND status = 'applied'",
            [voucher["id"]],
        )
        if int(used_total.get("cnt") or 0) >= int(voucher["usage_limit"]):
            return {"valid": False, "message": f"Mã '{clean_code}' đã hết lượt sử dụng."}

    # Check per-user limit
    if user_id and voucher.get("per_user_limit"):
        used_user = fetch_one_dict(
            "SELECT COUNT(*) AS cnt FROM voucher_redemptions WHERE voucher_id = %s AND user_id = %s AND status = 'applied'",
            [voucher["id"], user_id],
        )
        if int(used_user.get("cnt") or 0) >= int(voucher["per_user_limit"]):
            return {"valid": False, "message": f"Bạn đã dùng hết lượt cho phép của mã '{clean_code}'."}

    if not items:
        return {"valid": False, "message": "Giỏ hàng đang trống."}

    # Allowed categories for this voucher
    cat_rows = fetch_all_dicts("SELECT category_id FROM voucher_categories WHERE voucher_id = %s", [voucher["id"]])
    allowed_cats = {int(r["category_id"]) for r in cat_rows}

    # Look up products from DB to trust server-side price & is_prescription
    product_ids = [int(it["product_id"]) for it in items if str(it.get("product_id", "")).isdigit()]
    if not product_ids:
        return {"valid": False, "message": "Danh sách sản phẩm không hợp lệ."}

    placeholders = ", ".join(["%s"] * len(product_ids))
    prod_rows = fetch_all_dicts(
        f"SELECT id, name, category_id, price, is_prescription, product_type FROM products WHERE id IN ({placeholders})",
        product_ids,
    )
    prod_map = {int(p["id"]): p for p in prod_rows}

    total_subtotal = 0.0
    eligible_subtotal = 0.0
    excluded_drug_names: list[str] = []

    for it in items:
        pid = int(it.get("product_id") or 0)
        qty = max(1, int(it.get("quantity") or 1))
        prod = prod_map.get(pid)
        if not prod:
            continue
        line_val = float(prod["price"]) * qty
        total_subtotal += line_val

        # Legal rule (Commercial Law Art. 100 / Decree 81/2018): NEVER apply promotions to human medicines (Rx or OTC)
        if prod["is_prescription"] or prod["product_type"] in ("prescription", "otc"):
            excluded_drug_names.append(prod["name"])
            continue

        if not allowed_cats or int(prod["category_id"]) in allowed_cats:
            eligible_subtotal += line_val

    if eligible_subtotal <= 0:
        if excluded_drug_names:
            return {
                "valid": False,
                "message": (
                    f"Không thể áp mã khuyến mãi cho thuốc chữa bệnh ({', '.join(excluded_drug_names)}) "
                    "— gồm cả thuốc kê đơn và không kê đơn — theo quy định pháp luật về khuyến mại."
                ),
                "excluded_drug_items": excluded_drug_names,
            }
        return {
            "valid": False,
            "message": f"Giỏ hàng không có sản phẩm thuộc danh mục áp dụng (TPCN / Thiết bị y tế) của mã '{clean_code}'.",
        }

    min_order = float(voucher.get("min_order_amount") or 0)
    if eligible_subtotal < min_order:
        return {
            "valid": False,
            "message": f"Giá trị sản phẩm đủ điều kiện ({eligible_subtotal:,.0f} đ) chưa đạt mức tối thiểu {min_order:,.0f} đ.",
            "eligible_subtotal": round(eligible_subtotal, 2),
        }

    if voucher["discount_type"] == "percentage":
        discount = eligible_subtotal * float(voucher["discount_value"]) / 100.0
        max_disc = voucher.get("max_discount_amount")
        if max_disc is not None:
            discount = min(discount, float(max_disc))
    else:
        discount = min(float(voucher["discount_value"]), eligible_subtotal)

    discount = round(discount, 2)
    final_total = round(max(0.0, total_subtotal - discount), 2)

    msg = f"Áp dụng thành công mã '{clean_code}' (-{discount:,.0f} đ)."
    if excluded_drug_names:
        msg += f" Lưu ý: Đã tự động loại trừ thuốc chữa bệnh ({', '.join(excluded_drug_names)})."

    return {
        "valid": True,
        "code": clean_code,
        "is_flash_sale": bool(voucher.get("is_flash_sale")),
        "total_subtotal": round(total_subtotal, 2),
        "eligible_subtotal": round(eligible_subtotal, 2),
        "discount_amount": discount,
        "final_total": final_total,
        "excluded_drug_items": excluded_drug_names,
        "message": msg,
    }
