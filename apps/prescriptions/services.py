from django.core.exceptions import ValidationError
from django.db import transaction
from .models import Prescription, PrescriptionReview

DECISIONS = {"approved": "approved", "rejected": "rejected", "request_more_info": "under_review"}
OPEN = ("submitted", "under_review")


@transaction.atomic
def review(pk, pharmacist_id, decision, note):
    if decision not in DECISIONS:
        raise ValidationError("Quyết định không hợp lệ.")
    note = note.strip()
    if decision != "approved" and not note:
        raise ValidationError("Cần ghi lý do hoặc thông tin cần bổ sung.")
    item = Prescription.objects.select_for_update().get(pk=pk)  # tránh 2 dược sĩ duyệt cùng lúc
    if item.status not in OPEN:
        raise ValidationError("Đơn này đã được xử lý.")
    item.status = DECISIONS[decision]
    item.save(update_fields=["status"])
    PrescriptionReview.objects.create(
        prescription=item, pharmacist_id=pharmacist_id, decision=decision, review_note=note or None
    )
