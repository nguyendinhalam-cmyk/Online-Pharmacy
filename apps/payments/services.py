import json
import os
import uuid

from django.db import transaction
from django.utils import timezone

from apps.orders.models import Order

from .models import Payment
from .vnpay import verify


def create_payment(order):
    return Payment.objects.create(order=order, payment_code=uuid.uuid4().hex.upper(), amount=order.total_amount)

@transaction.atomic
def apply_result(data):
    """Dùng cho IPN (và Return URL khi chạy local). Trả về mã RspCode của VNPay."""
    if not verify(data, os.getenv("VNPAY_HASH_SECRET", "")):
        return "97"
    payment = Payment.objects.select_for_update().filter(payment_code=data.get("vnp_TxnRef")).first()
    if not payment:
        return "01"
    if data.get("vnp_Amount") != str(int(payment.amount * 100)):
        return "04"
    if payment.status != "pending":
        return "02"  # đã xử lý, không cập nhật lần hai
    order = Order.objects.select_for_update().get(pk=payment.order_id)
    ok = data.get("vnp_ResponseCode") == "00" and data.get("vnp_TransactionStatus") == "00"
    now = timezone.now()
    payment.status = "successful" if ok else "failed"
    payment.verified_at = now
    payment.response_payload = json.dumps({k: v for k, v in data.items() if k != "vnp_SecureHash"})
    if ok:
        payment.paid_at = now
        payment.provider_transaction_id = data.get("vnp_TransactionNo")
        if order.payment_status == "paid" or order.status in ("cancelled", "expired"):
            payment.note = "Cần hoàn tiền: đơn đã thanh toán, đã hủy hoặc hết hạn"
        else:
            order.payment_status = "paid"
            order.paid_amount = payment.amount
            order.save(update_fields=["payment_status", "paid_amount"])
    payment.save()
    return "00"
