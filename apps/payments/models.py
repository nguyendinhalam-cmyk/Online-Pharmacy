from django.db import models

from apps.orders.models import Order


class Payment(models.Model):
    order = models.ForeignKey(Order, models.PROTECT, related_name="payments")
    payment_code = models.CharField(max_length=100, unique=True)
    payment_method = models.CharField(max_length=20, default="vnpay")
    provider_transaction_id = models.CharField(max_length=150, null=True, unique=True)
    amount = models.DecimalField(max_digits=15, decimal_places=2)
    status = models.CharField(max_length=20, default="pending")
    response_payload = models.TextField(null=True)
    paid_at = models.DateTimeField(null=True)
    verified_at = models.DateTimeField(null=True)
    note = models.CharField(max_length=500, null=True)

    class Meta:
        db_table = "payments"
        managed = False
