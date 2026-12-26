from __future__ import annotations

import json
from xml.sax.saxutils import escape

from django.db import connection
from django.http import Http404, HttpResponse, JsonResponse
from django.shortcuts import render
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_GET, require_POST

from .services import (
    get_article_detail,
    get_campaign_data,
    get_published_articles,
    get_sitemap_entries,
    validate_voucher_for_items,
)


@require_GET
def robots_txt(request):
    """Technical SEO: robots.txt chặn khu vực quản trị & chỉ đường tới sitemap.xml."""
    base_url = request.build_absolute_uri("/").rstrip("/")
    lines = [
        "User-agent: *",
        "Allow: /",
        "Disallow: /django-admin/",
        "Disallow: /analytics/",
        "Disallow: /accounts/",
        "Disallow: /cart/",
        "Disallow: /checkout/",
        f"Sitemap: {base_url}/sitemap.xml",
    ]
    return HttpResponse("\n".join(lines) + "\n", content_type="text/plain; charset=utf-8")


@require_GET
def sitemap_xml(request):
    """Technical SEO: sinh sitemap.xml động từ MySQL."""
    base_url = request.build_absolute_uri("/").rstrip("/")
    entries = get_sitemap_entries(base_url)
    xml_parts = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
    ]
    for e in entries:
        xml_parts.append(
            "  <url>"
            f"<loc>{escape(e['loc'])}</loc>"
            f"<lastmod>{escape(e['lastmod'])}</lastmod>"
            f"<changefreq>{escape(e['changefreq'])}</changefreq>"
            f"<priority>{escape(e['priority'])}</priority>"
            "</url>"
        )
    xml_parts.append("</urlset>")
    return HttpResponse("\n".join(xml_parts), content_type="application/xml; charset=utf-8")


@require_GET
def article_list_view(request):
    """Trang Cẩm nang sức khỏe & Bài viết SEO Y tế."""
    article_type = (request.GET.get("type") or "").strip() or None
    q = (request.GET.get("q") or "").strip() or None
    articles = get_published_articles(article_type=article_type, search=q)

    base_url = request.build_absolute_uri("/").rstrip("/")
    breadcrumb_schema = {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "Trang chủ", "item": f"{base_url}/"},
            {"@type": "ListItem", "position": 2, "name": "Cẩm nang sức khỏe", "item": f"{base_url}/marketing/bai-viet/"},
        ],
    }

    return render(
        request,
        "marketing/article_list.html",
        {
            "articles": articles,
            "active_type": article_type or "",
            "search_query": q or "",
            "breadcrumb_json_ld": json.dumps(breadcrumb_schema, ensure_ascii=False),
        },
    )


@require_GET
def article_detail_view(request, slug: str):
    """Chi tiết bài viết SEO Y tế có Schema JSON-LD, E-E-A-T & sản phẩm liên quan."""
    article = get_article_detail(slug)
    if not article:
        raise Http404("Không tìm thấy bài viết.")

    # Increment view_count safely
    with connection.cursor() as cursor:
        cursor.execute("UPDATE articles SET view_count = view_count + 1 WHERE id = %s", [article["id"]])

    base_url = request.build_absolute_uri("/").rstrip("/")
    page_url = f"{base_url}/marketing/bai-viet/{article['slug']}/"

    schema_obj = {
        "@context": "https://schema.org",
        "@type": article.get("schema_type") or "MedicalWebPage",
        "headline": article["title"],
        "description": article.get("seo_description") or article.get("excerpt") or "",
        "url": page_url,
        "datePublished": str(article.get("published_at") or ""),
        "dateModified": str(article.get("updated_at") or ""),
        "author": {"@type": "Organization", "name": "F1 Online Pharmacy"},
        "reviewedBy": {
            "@type": "Person",
            "name": article.get("reviewer_name") or "Dược sĩ F1",
            "jobTitle": article.get("reviewer_qualification") or "Dược sĩ Đại học",
        },
    }

    breadcrumb_schema = {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "Trang chủ", "item": f"{base_url}/"},
            {"@type": "ListItem", "position": 2, "name": "Cẩm nang sức khỏe", "item": f"{base_url}/marketing/bai-viet/"},
            {"@type": "ListItem", "position": 3, "name": article["title"], "item": page_url},
        ],
    }

    return render(
        request,
        "marketing/article_detail.html",
        {
            "article": article,
            "canonical_url": article.get("canonical_url") or page_url,
            "schema_json_ld": json.dumps(schema_obj, ensure_ascii=False),
            "breadcrumb_json_ld": json.dumps(breadcrumb_schema, ensure_ascii=False),
        },
    )


@require_GET
def campaign_landing_view(request):
    """Landing Page Chiến dịch UTM + Flash Sale (đếm ngược) + Voucher Checker."""
    data = get_campaign_data()
    data["utm_source"] = (request.GET.get("utm_source") or "").strip()
    data["utm_medium"] = (request.GET.get("utm_medium") or "").strip()
    data["utm_campaign"] = (request.GET.get("utm_campaign") or "").strip()
    return render(request, "marketing/campaign_landing.html", data)


@csrf_exempt
@require_POST
def api_validate_voucher(request):
    """API kiểm tra & tính toán giảm giá Voucher / Flash Sale (chặn thuốc kê đơn)."""
    try:
        payload = json.loads(request.body.decode("utf-8") or "{}")
    except (ValueError, UnicodeDecodeError):
        return JsonResponse({"valid": False, "message": "Dữ liệu JSON không hợp lệ."}, status=400)

    code = payload.get("code", "")
    items = payload.get("items") or []
    user_id = request.user.id if getattr(request, "user", None) and request.user.is_authenticated else None

    result = validate_voucher_for_items(code=code, items=items, user_id=user_id)
    return JsonResponse(result, status=200 if result.get("valid") else 400)

