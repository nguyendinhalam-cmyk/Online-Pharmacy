from django.core.exceptions import ValidationError

from apps.catalog.inventory import reserve, settle
from apps.core.db import LOCK, api, one, run

NEXT = {"pending": ("approved", "cancelled"), "approved": ("ready_for_pickup", "cancelled"), "ready_for_pickup": ("completed", "cancelled")}


@api("ADMIN", "STAFF", "PHARMACIST")
def change_status(request, user, pk):
    order = one("SELECT status,payment_status FROM orders WHERE id=%s" + LOCK, pk)
    new = request.POST["status"]
    if new not in NEXT.get(order["status"], ()):
        raise ValidationError("Không thể chuyển sang trạng thái này.")
    if new == "approved":
        reserve(pk, user)
    elif new in ("completed", "cancelled"):
        settle(pk, user, new == "completed")
    run("UPDATE orders SET status=%s WHERE id=%s", new, pk)
    run("INSERT INTO order_status_histories (order_id,old_status,new_status,changed_by,note) VALUES (%s,%s,%s,%s,%s)", pk, order["status"], new, user, request.POST.get("note", "")[:500])
    refund = new == "cancelled" and order["payment_status"] == "paid"
    return {"status": new, "need_refund": refund}
