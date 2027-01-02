from django.db import models

class Prescription(models.Model):
    user_id = models.BigIntegerField()
    prescription_code = models.CharField(max_length=80, unique=True)
    file_path = models.CharField(max_length=500)
    original_filename = models.CharField(max_length=255, null=True)
    mime_type = models.CharField(max_length=100)
    file_size = models.BigIntegerField(null=True)
    status = models.CharField(max_length=20, default="submitted")
    customer_note = models.TextField(null=True, blank=True)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "prescriptions"
        managed = False
        ordering = ["-id"]

class PrescriptionReview(models.Model):
    prescription = models.ForeignKey(Prescription, models.CASCADE)
    pharmacist_id = models.BigIntegerField()
    decision = models.CharField(max_length=20)
    review_note = models.TextField(null=True)
    reviewed_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "prescription_reviews"
        managed = False
