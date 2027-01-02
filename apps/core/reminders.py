from datetime import date, timedelta

from django.core.exceptions import ValidationError

from .db import api, run


@api()
def reminders(request, user):
    if request.method == "POST":
        name, days = request.POST["medication_name"].strip(), int(request.POST["days"])
        if not name or not 1 <= days <= 365:
            raise ValidationError("Tên thuốc bắt buộc, chu kỳ 1-365 ngày.")
        start = date.today()
        due = start + timedelta(days=days)
        return {"id": run("INSERT INTO medication_reminders (user_id,medication_name,estimated_usage_days,start_date,next_reorder_date,next_reminder_at) VALUES (%s,%s,%s,%s,%s,%s)", user, name[:255], days, start, due, f"{due} 08:00:00")}
    return run("SELECT id,medication_name,next_reorder_date,status FROM medication_reminders WHERE user_id=%s", user)


def send_due():
    """Tạo thông báo trong app cho lịch đến hạn rồi dời sang chu kỳ sau."""
    due = run("SELECT id,medication_name,estimated_usage_days AS days,next_reminder_at AS at FROM medication_reminders WHERE status='active' AND next_reorder_date<=%s", date.today())
    for r in due:
        run("INSERT INTO reminder_logs (reminder_id,scheduled_at,sent_at,channel,status,message) VALUES (%s,%s,CURRENT_TIMESTAMP,'in_app','sent',%s)", r["id"], r["at"], f"Đến lịch mua lại {r['medication_name']}")
        nxt = date.today() + timedelta(days=r["days"] or 30)
        run("UPDATE medication_reminders SET next_reorder_date=%s, next_reminder_at=%s WHERE id=%s", nxt, f"{nxt} 08:00:00", r["id"])
    return len(due)
