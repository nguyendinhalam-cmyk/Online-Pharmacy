import hashlib

from django.conf import settings
from django.http import JsonResponse
from django.views.decorators.http import require_POST

from apps.accounts.services import db_user_id
from apps.core.db import run

EVENTS = {"page_view", "product_view", "search", "add_to_cart", "checkout_start", "purchase"}


@require_POST
def track(request):
    p = request.POST
    target = p.get("target_id", "")
    if p.get("event_type") not in EVENTS:
        return JsonResponse({"error": "event_type không hợp lệ"}, status=400)
    if not request.session.session_key:
        request.session.create()
    ip = hashlib.sha256((settings.SECRET_KEY + request.META.get("REMOTE_ADDR", "")).encode()).hexdigest()
    run("INSERT INTO activity_logs (event_type,user_id,session_id,target_type,target_id,page_url,ip_hash,user_agent) VALUES (%s,%s,%s,%s,%s,%s,%s,%s)",
        p["event_type"], db_user_id(request.user) if request.user.is_authenticated else None, request.session.session_key,
        p.get("target_type", "")[:100] or None, int(target) if target.isdecimal() and len(target) < 18 else None,
        p.get("page_url", "").split("?")[0][:500], ip, request.META.get("HTTP_USER_AGENT", "")[:500])
    return JsonResponse({"ok": True})
