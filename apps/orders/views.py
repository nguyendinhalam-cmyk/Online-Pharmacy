from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.core.exceptions import ValidationError
from django.shortcuts import redirect, render

from apps.accounts.services import db_user_id

from .models import Order
from .services import place_order


@login_required(login_url="/django-admin/login/")
def order_list(request):
    user_id = db_user_id(request.user)
    if request.method == "POST":
        try:
            order = place_order(user_id, request.POST.get("note", ""))
        except ValidationError as e:
            messages.error(request, e.messages[0])
            return redirect("cart:detail")
        messages.success(request, f"Đặt hàng thành công: {order.order_code}")
        return redirect("orders:list")
    orders = Order.objects.filter(user_id=user_id).prefetch_related("items")
    return render(request, "orders/list.html", {"orders": orders})
