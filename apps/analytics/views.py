from __future__ import annotations

import hashlib
import json
import time

from django.conf import settings
from django.db import connection
from django.http import HttpResponseForbidden, JsonResponse
from django.shortcuts import redirect, render
from django.urls import NoReverseMatch, reverse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_GET, require_POST

from .services import (
    AnalyticsFilter,
    InventoryAnalyticsService,
    MarketingFunnelService,
    PharmacistSlaService,
    RevenueAnalyticsService,
    SecurityMonitorService,
)
from .services.filters import fetch_all_dicts

VALID_EVENTS = {"page_view", "product_view", "search", "add_to_cart", "begin_checkout", "purchase"}
VALID_DEVICES = {"desktop", "mobile", "tablet", "other"}


def _has_analytics_access(user) -> bool:
    """Chỉ cho phép quản trị viên (is_staff/is_superuser hoặc role admin) xem Dashboard chứa email/IP."""
    if not user or not user.is_authenticated:
        return False
    if getattr(user, "is_superuser", False) or getattr(user, "is_staff", False):
        return True
    role = getattr(user, "role", None)
    role_code = getattr(role, "code", None) or getattr(user, "role_code", None)
    return str(role_code or "").lower() == "admin"


def _get_login_url() -> str:
    """Ưu tiên trang đăng nhập riêng của hệ thống (settings.LOGIN_URL = accounts:login)."""
    login_setting = getattr(settings, "LOGIN_URL", "/accounts/login/")
    try:
        return reverse(login_setting)
    except NoReverseMatch:
        return str(login_setting)


@require_GET
def dashboard_view(request):
    """Trang Interactive Analytics Dashboard (Admin / BI) — chặn truy cập ẩn danh & non-admin."""
    if not request.user.is_authenticated:
        return redirect(f"{_get_login_url()}?next={request.path}")
    if not _has_analytics_access(request.user):
        return HttpResponseForbidden("403 Forbidden: Chỉ quản trị viên mới được phép truy cập Analytics Dashboard.")
    f = AnalyticsFilter.from_request(request.GET)
    try:
        categories = fetch_all_dicts("SELECT id, name FROM categories WHERE is_active = TRUE ORDER BY display_order, id")
        utm_rows = fetch_all_dicts(
            "SELECT DISTINCT utm_source FROM orders WHERE utm_source IS NOT NULL "
            "UNION SELECT DISTINCT utm_source FROM activity_logs WHERE utm_source IS NOT NULL "
            "ORDER BY utm_source"
        )
        utm_sources = [r["utm_source"] for r in utm_rows if r.get("utm_source")]
    except Exception:
        categories = []
        utm_sources = ["google", "facebook", "tiktok", "email"]

    context = {
        "default_from": f.from_date.isoformat(),
        "default_to": f.to_date.isoformat(),
        "categories": categories,
        "utm_sources": utm_sources,
    }
    return render(request, "analytics/dashboard.html", context)


@require_GET
def api_overview(request):
    """API JSON tổng hợp toàn bộ 5 Analytics Services theo bộ lọc chung (yêu cầu quyền Admin)."""
    if not _has_analytics_access(request.user):
        return JsonResponse({"error": "Forbidden: Admin access required."}, status=403)
    t0 = time.perf_counter()
    f = AnalyticsFilter.from_request(request.GET)

    data = {
        "filters": f.to_dict(),
        "revenue": RevenueAnalyticsService().get_summary(f),
        "inventory": InventoryAnalyticsService().get_summary(f),
        "pharmacist_sla": PharmacistSlaService().get_summary(f),
        "marketing": MarketingFunnelService().get_summary(f),
        "security": SecurityMonitorService().get_summary(f),
    }
    data["meta"] = {
        "query_time_ms": round((time.perf_counter() - t0) * 1000, 1),
    }
    return JsonResponse(data)


@require_GET
def api_drilldown(request):
    """API Drill-down chi tiết khi click vào biểu đồ (yêu cầu quyền Admin)."""
    if not _has_analytics_access(request.user):
        return JsonResponse({"error": "Forbidden: Admin access required."}, status=403)
    f = AnalyticsFilter.from_request(request.GET)
    drill_type = (request.GET.get("type") or "").strip().lower()

    if drill_type == "orders":
        period = (request.GET.get("period") or "").strip() or None
        status = (request.GET.get("status") or "").strip() or None
        rows = RevenueAnalyticsService().drilldown_orders(f, period=period, status=status)
        return JsonResponse({"type": "orders", "rows": rows})

    if drill_type == "batches":
        bucket_key = (request.GET.get("bucket_key") or "").strip() or None
        rows = InventoryAnalyticsService().drilldown_batches(f, bucket_key=bucket_key)
        return JsonResponse({"type": "batches", "rows": rows})

    if drill_type == "pharmacist":
        try:
            pid = int(request.GET.get("pharmacist_id") or 0)
        except ValueError:
            pid = 0
        if pid <= 0:
            return JsonResponse({"error": "Invalid pharmacist_id"}, status=400)
        rows = PharmacistSlaService().drilldown_pharmacist(f, pharmacist_id=pid)
        return JsonResponse({"type": "pharmacist", "rows": rows})

    return JsonResponse({"error": "Unsupported drilldown type"}, status=400)


@csrf_exempt
@require_POST
def api_track_event(request):
    """API ghi nhận sự kiện hành vi người dùng thực tế vào bảng activity_logs."""
    try:
        payload = json.loads(request.body.decode("utf-8") or "{}")
    except (ValueError, UnicodeDecodeError):
        return JsonResponse({"error": "Invalid JSON payload"}, status=400)

    event_type = str(payload.get("event_type") or "").strip().lower()
    if event_type not in VALID_EVENTS:
        return JsonResponse({"error": f"Unsupported event_type. Allowed: {sorted(VALID_EVENTS)}"}, status=400)

    session_id = str(payload.get("session_id") or "")[:150] or None
    target_type = str(payload.get("target_type") or "")[:100] or None
    raw_tid = payload.get("target_id")
    target_id = int(raw_tid) if isinstance(raw_tid, int) and raw_tid > 0 else None

    utm_source = (str(payload.get("utm_source") or "").strip().lower()[:100]) or None
    utm_campaign = (str(payload.get("utm_campaign") or "").strip()[:150]) or None
    device_type = str(payload.get("device_type") or "other").strip().lower()
    if device_type not in VALID_DEVICES:
        device_type = "other"
    page_url = (str(payload.get("page_url") or "")[:500]) or None

    metadata = payload.get("metadata")
    metadata_json = json.dumps(metadata, ensure_ascii=False) if isinstance(metadata, dict) else "{}"

    user_id = request.user.id if getattr(request, "user", None) and request.user.is_authenticated else None
    client_ip = (request.META.get("HTTP_X_FORWARDED_FOR") or request.META.get("REMOTE_ADDR") or "").split(",")[0].strip()
    ip_hash = hashlib.sha256(client_ip.encode("utf-8")).hexdigest()[:64] if client_ip else None
    user_agent = (request.META.get("HTTP_USER_AGENT") or "")[:500] or None

    with connection.cursor() as cursor:
        cursor.execute(
            """
            INSERT INTO activity_logs
                (event_type, user_id, session_id, target_type, target_id,
                 utm_source, utm_campaign, device_type, page_url, metadata, ip_hash, user_agent)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
            """,
            [
                event_type, user_id, session_id, target_type, target_id,
                utm_source, utm_campaign, device_type, page_url, metadata_json, ip_hash, user_agent,
            ],
        )

    return JsonResponse({"status": "ok", "event_type": event_type}, status=201)
