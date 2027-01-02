from django.db import models

from apps.catalog.models import Product


class Order(models.Model):
    order_code = models.CharField(max_length=80, unique=True)
    user_id = models.BigIntegerField(null=True)
    status = models.CharField(max_length=30, default="pending")
    payment_status = models.CharField(max_length=30, default="unpaid")
    subtotal = models.DecimalField(max_digits=15, decimal_places=2)
    total_amount = models.DecimalField(max_digits=15, decimal_places=2)
    paid_amount = models.DecimalField(max_digits=15, decimal_places=2, default=0)
    customer_note = models.TextField(null=True)
    placed_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "orders"
        managed = False
        ordering = ["-id"]


class OrderItem(models.Model):
    order = models.ForeignKey(Order, models.CASCADE, related_name="items")
    product = models.ForeignKey(Product, models.PROTECT)
    product_name_snapshot = models.CharField(max_length=255)
    sku_snapshot = models.CharField(max_length=80)
    unit_snapshot = models.CharField(max_length=50)
    quantity = models.PositiveIntegerField()
    unit_price = models.DecimalField(max_digits=15, decimal_places=2)
    line_total = models.DecimalField(max_digits=15, decimal_places=2)

    class Meta:
        db_table = "order_items"
        managed = False
