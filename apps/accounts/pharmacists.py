from django.core.exceptions import ValidationError

from apps.accounts.models import User
from apps.accounts.services import db_user_id
from apps.core.db import api, run


@api("ADMIN")
def manage(request, admin):
    """POST: username, license_number, status (verified/suspended/...)."""
    if request.method == "POST":
        p = request.POST
        account = User.objects.filter(username=p["username"], role="PHARMACIST").first()
        if not account or not p["license_number"].strip() or p["status"] not in ("pending", "verified", "rejected", "suspended"):
            raise ValidationError("Tài khoản dược sĩ, số chứng chỉ hoặc trạng thái không hợp lệ.")
        uid = db_user_id(account)
        if not run("SELECT id FROM pharmacist_profiles WHERE user_id=%s", uid):
            run("INSERT INTO pharmacist_profiles (user_id,license_number) VALUES (%s,%s)", uid, p["license_number"])
        run("UPDATE pharmacist_profiles SET license_number=%s, verification_status=%s, verified_by=%s, verified_at=CURRENT_TIMESTAMP WHERE user_id=%s", p["license_number"], p["status"], admin, uid)
    return run("SELECT user_id,license_number,verification_status,availability_status FROM pharmacist_profiles")


@api("PHARMACIST")
def availability(request, user):
    state = request.POST["status"]
    if state not in ("online", "busy", "offline"):
        raise ValidationError("Trạng thái không hợp lệ.")
    run("UPDATE pharmacist_profiles SET availability_status=%s WHERE user_id=%s", state, user)
    return state
