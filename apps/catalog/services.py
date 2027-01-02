from django.core.exceptions import ValidationError
from .models import Product

MEDICINE_TYPES = {Product.Type.PRESCRIPTION, Product.Type.OTC}


def publish_errors(data):
    """Lỗi theo từng field khi lưu sản phẩm. `data` là cleaned_data của form."""
    errors = {}
    product_type = data.get("product_type")
    if product_type in MEDICINE_TYPES and data.get("status") == Product.Status.ACTIVE:
        for field in ("registration_number", "active_ingredient_summary"):
            if not (data.get(field) or "").strip():
                errors[field] = "Bắt buộc với thuốc đang bán."
    if (
        product_type == Product.Type.PRESCRIPTION
        and data.get("compare_at_price") is not None
    ):
        errors["compare_at_price"] = "Thuốc kê đơn không áp dụng giá khuyến mãi."
    return errors


def can_order_online(product):
    """Thuốc kê đơn không được bán lẻ online (Luật Dược sửa đổi 2024)."""
    return (
        product.status == Product.Status.ACTIVE
        and product.deleted_at is None
        and product.product_type != Product.Type.PRESCRIPTION
    )


def can_promote(product):
    """Dùng cho voucher / flash sale."""
    return product.product_type != Product.Type.PRESCRIPTION


def ensure_orderable(products):
    """Gọi khi thêm vào giỏ và gọi lại khi đặt hàng."""
    blocked = [p.name for p in products if not can_order_online(p)]
    if blocked:
        raise ValidationError(
            "Không thể đặt online: %(names)s. Thuốc kê đơn cần mua trực tiếp tại nhà thuốc.",
            params={"names": ", ".join(blocked)},
        )


def orderable_products():
    return Product.objects.filter(
        status=Product.Status.ACTIVE, deleted_at__isnull=True
    ).exclude(product_type=Product.Type.PRESCRIPTION)
