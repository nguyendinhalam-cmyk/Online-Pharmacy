import uuid

from django.core.exceptions import ValidationError
from django.db import transaction

from apps.cart.models import Cart
from apps.catalog.services import ensure_orderable

from .models import Order, OrderItem


@transaction.atomic
def place_order(user_id, note=""):
    cart = Cart.objects.select_for_update().filter(user_id=user_id, status="active").first()
    items = list(cart.items.select_related("product")) if cart else []
    if not items:
        raise ValidationError("Giỏ hàng đang trống.")
    ensure_orderable([i.product for i in items])  # kiểm tra lại lúc đặt
    total = sum(i.product.price * i.quantity for i in items)  # giá lấy từ DB, không tin client
    order = Order.objects.create(
        order_code=f"DH-{uuid.uuid4().hex[:12].upper()}", user_id=user_id,
        subtotal=total, total_amount=total, customer_note=note.strip() or None,
    )
    OrderItem.objects.bulk_create([
        OrderItem(
            order=order, product=i.product, product_name_snapshot=i.product.name,
            sku_snapshot=i.product.sku, unit_snapshot=i.product.unit, quantity=i.quantity,
            unit_price=i.product.price, line_total=i.product.price * i.quantity,
        )
        for i in items
    ])
    cart.status = "converted"
    cart.save(update_fields=["status"])
    return order
