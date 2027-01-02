from django.conf import settings
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.http import JsonResponse
from django.shortcuts import get_object_or_404, redirect, render
from django.urls import reverse
from django.views.decorators.http import require_GET, require_POST

from apps.accounts.services import db_user_id
from apps.orders.models import Order

from .models import Payment
from .services import apply_result, create_payment
from .vnpay import build_url


@require_POST
@login_required(login_url="/django-admin/login/")
def pay(request, order_id):
    order = get_object_or_404(Order, pk=order_id, user_id=db_user_id(request.user))
    if order.payment_status == "paid" or order.status != "pending" or order.total_amount <= 0:
        messages.error(request, "Đơn hàng này không thể thanh toán.")
        return redirect("orders:list")
    payment = create_payment(order)
    return_url = request.build_absolute_uri(reverse("payments:vnpay_return"))
    ip = request.META.get("REMOTE_ADDR", "127.0.0.1")
    return redirect(build_url(payment.payment_code, payment.amount, ip, return_url))

@require_GET
def vnpay_return(request):
    data = request.GET.dict()
    if settings.DEBUG:
        code = apply_result(data)
    else:
        code = None
    payment = Payment.objects.filter(payment_code=data.get("vnp_TxnRef")).first()
    status = "invalid" if code in ("97", "01", "04") or not payment else payment.status
    return render(request, "payments/result.html", {"status": status})

@require_GET
def vnpay_ipn(request):
    try:
        code = apply_result(request.GET.dict())
    except Exception:
        import logging
        logging.getLogger(__name__).exception("VNPay IPN lỗi")
        code = "99"
    text = {"00": "Confirm Success", "01": "Order not found", "02": "Order already confirmed",
            "04": "Invalid amount", "97": "Invalid signature", "99": "Unknown error"}
    return JsonResponse({"RspCode": code, "Message": text[code]})
