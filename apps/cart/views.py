from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.core.exceptions import ValidationError
from django.shortcuts import get_object_or_404, redirect, render
from django.views.decorators.http import require_POST

from apps.accounts.services import db_user_id
from apps.catalog.models import Product

from .services import active_cart, set_quantity


@login_required(login_url="/django-admin/login/")
def detail(request):
    items = active_cart(db_user_id(request.user)).items.select_related("product")
    total = sum(i.product.price * i.quantity for i in items)
    return render(request, "cart/detail.html", {"items": items, "total": total})


@require_POST
@login_required(login_url="/django-admin/login/")
def update(request):
    """POST product_id, quantity (số lượng mới; 0 = xóa)."""
    try:
        product = get_object_or_404(Product, pk=int(request.POST.get("product_id", "")))
        quantity = int(request.POST.get("quantity", ""))
        set_quantity(active_cart(db_user_id(request.user)), product, quantity)
    except ValueError:
        messages.error(request, "Dữ liệu không hợp lệ.")
    except ValidationError as e:
        messages.error(request, e.messages[0])
    return redirect("cart:detail")
