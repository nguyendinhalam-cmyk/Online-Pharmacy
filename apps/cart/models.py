from django.db import models

from apps.catalog.models import Product


class Cart(models.Model):
    user_id = models.BigIntegerField()
    status = models.CharField(max_length=10, default="active")

    class Meta:
        db_table = "carts"
        managed = False


class CartItem(models.Model):
    cart = models.ForeignKey(Cart, models.CASCADE, related_name="items")
    product = models.ForeignKey(Product, models.CASCADE)
    quantity = models.PositiveIntegerField(default=1)
    unit_price_snapshot = models.DecimalField(max_digits=15, decimal_places=2)

    class Meta:
        db_table = "cart_items"
        managed = False
