from django.core.exceptions import ValidationError

from apps.catalog.services import ensure_orderable

from .models import Cart, CartItem


def active_cart(user_id):
    cart = Cart.objects.filter(user_id=user_id, status="active").first()
    return cart or Cart.objects.create(user_id=user_id)


def set_quantity(cart, product, quantity):
    """quantity = 0 nghĩa là bỏ khỏi giỏ."""
    if quantity == 0:
        CartItem.objects.filter(cart=cart, product=product).delete()
        return
    if not 1 <= quantity <= 99:
        raise ValidationError("Số lượng từ 1 đến 99.")
    ensure_orderable([product])
    CartItem.objects.update_or_create(
        cart=cart, product=product,
        defaults={"quantity": quantity, "unit_price_snapshot": product.price},
    )
