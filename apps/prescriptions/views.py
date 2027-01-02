import uuid
from pathlib import Path

from django.conf import settings
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.core.exceptions import PermissionDenied, ValidationError
from django.http import FileResponse
from django.shortcuts import get_object_or_404, redirect, render

from apps.accounts.decorators import role_required
from apps.accounts.services import db_user_id

from .forms import UploadForm
from .models import Prescription
from .services import OPEN, review


PRIVATE_DIR = Path(settings.BASE_DIR) / "private_uploads"


@login_required(login_url="/django-admin/login/")
def upload(request):
    user_id = db_user_id(request.user)
    form = UploadForm(request.POST or None, request.FILES or None)
    if request.method == "POST" and form.is_valid():
        f = form.cleaned_data["file"]
        name = f"{uuid.uuid4().hex}.{f.ext}"
        PRIVATE_DIR.mkdir(exist_ok=True)
        with open(PRIVATE_DIR / name, "wb") as out:
            for chunk in f.chunks():
                out.write(chunk)
        Prescription.objects.create(
            user_id=user_id, prescription_code=f"RX-{uuid.uuid4().hex[:12].upper()}",
            file_path=name, original_filename=f.name[-255:], mime_type=f.mime,
            file_size=f.size, customer_note=form.cleaned_data["customer_note"] or None,
        )
        messages.success(request, "Đã gửi đơn thuốc.")
        return redirect("prescriptions:upload")
    mine = Prescription.objects.filter(user_id=user_id)
    return render(request, "prescriptions/upload.html", {"form": form, "prescriptions": mine})


@login_required(login_url="/django-admin/login/")
def download(request, pk):
    item = get_object_or_404(Prescription, pk=pk)
    is_reviewer = request.user.is_superuser or request.user.role == "PHARMACIST"
    if not is_reviewer and item.user_id != db_user_id(request.user):
        raise PermissionDenied
    response = FileResponse(
        open(PRIVATE_DIR / item.file_path, "rb"), content_type=item.mime_type,
        as_attachment=item.mime_type == "application/pdf",
    )
    response["X-Content-Type-Options"] = "nosniff"
    response["Cache-Control"] = "private, no-store"
    return response


@role_required(["PHARMACIST"])
def review_list(request):
    if request.method == "POST":
        item = get_object_or_404(Prescription, pk=request.POST.get("id") or 0)
        try:
            review(item.pk, db_user_id(request.user), request.POST.get("decision"), request.POST.get("note", ""))
            messages.success(request, "Đã cập nhật đơn thuốc.")
        except ValidationError as e:
            messages.error(request, e.messages[0])
        return redirect("prescriptions:review")
    waiting = Prescription.objects.filter(status__in=OPEN).order_by("id")
    return render(request, "prescriptions/review.html", {"prescriptions": waiting})
