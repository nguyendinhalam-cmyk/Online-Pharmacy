from functools import wraps

from django.core.exceptions import ValidationError
from django.db import connection, transaction
from django.http import JsonResponse

from apps.accounts.services import db_user_id

LOCK = " FOR UPDATE" if connection.features.has_select_for_update else ""


def run(sql, *params):
    with connection.cursor() as c:
        c.execute(sql, params)
        if c.description:
            names = [d[0] for d in c.description]
            return [dict(zip(names, r)) for r in c.fetchall()]
        return c.lastrowid


def one(sql, *params):
    found = run(sql, *params)
    if not found:
        raise ValidationError("Không tìm thấy dữ liệu.")
    return found[0]


def api(*roles):
    """Bắt đăng nhập, kiểm tra vai trò; GET/POST trả JSON, POST chạy trong transaction."""
    def decorate(view):
        @wraps(view)
        def wrapped(request, *args, **kwargs):
            user = request.user
            if not user.is_authenticated:
                return JsonResponse({"error": "Chưa đăng nhập"}, status=401)
            if roles and not user.is_superuser and user.role not in roles:
                return JsonResponse({"error": "Không đủ quyền"}, status=403)
            try:
                with transaction.atomic():
                    return JsonResponse({"data": view(request, db_user_id(user), *args, **kwargs)})
            except ValidationError as e:
                return JsonResponse({"error": e.messages[0]}, status=400)
            except (KeyError, ValueError):
                return JsonResponse({"error": "Thiếu hoặc sai dữ liệu"}, status=400)
        return wrapped
    return decorate


class AuditMiddleware:
    """Ghi mọi POST đã đăng nhập. Không ghi nội dung form để tránh lộ dữ liệu."""

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        response = self.get_response(request)
        match = request.resolver_match
        if request.method == "POST" and request.user.is_authenticated and response.status_code < 400 and match:
            run("INSERT INTO audit_logs (user_id, action, entity_type, entity_id, ip_address, user_agent) VALUES (%s,%s,%s,%s,%s,%s)",
                db_user_id(request.user), (match.view_name or request.path)[:100], (match.app_name or "web")[:100],
                match.kwargs.get("pk") or match.kwargs.get("order_id"), request.META.get("REMOTE_ADDR"),
                request.META.get("HTTP_USER_AGENT", "")[:500])
        return response
