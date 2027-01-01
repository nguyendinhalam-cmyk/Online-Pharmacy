from django.contrib import messages
from django.core.paginator import Paginator
from django.db.models import Q
from django.shortcuts import get_object_or_404, redirect, render
from django.utils import timezone

from apps.accounts.decorators import role_required

from .forms import ProductForm
from .models import Product

manager_only = role_required(["ADMIN"])


def _alive():
    return Product.objects.filter(deleted_at__isnull=True)


@manager_only
def product_list(request):
    q = request.GET.get("q", "").strip()
    product_type = request.GET.get("type", "")
    products = _alive().select_related("category")
    if q:
        products = products.filter(Q(name__icontains=q) | Q(sku__icontains=q) | Q(barcode=q))
    if product_type:
        products = products.filter(product_type=product_type)
    page = Paginator(products, 20).get_page(request.GET.get("page"))
    return render(request, "admin/products/list.html", {
        "page": page, "q": q, "type": product_type, "types": Product.Type.choices,
    })


@manager_only
def product_edit(request, pk=None):
    product = get_object_or_404(_alive(), pk=pk) if pk else None
    form = ProductForm(request.POST or None, instance=product)
    if request.method == "POST" and form.is_valid():
        form.save()
        messages.success(request, "Đã lưu sản phẩm.")
        return redirect("catalog:manage_list")
    return render(request, "admin/products/form.html", {"form": form, "product": product})


@manager_only
def product_delete(request, pk):
    product = get_object_or_404(_alive(), pk=pk)
    if request.method == "POST":
        product.deleted_at = timezone.now()
        product.status = Product.Status.ARCHIVED
        product.save(update_fields=["deleted_at", "status", "updated_at"])
        messages.success(request, "Đã xóa sản phẩm.")
        return redirect("catalog:manage_list")
    return render(request, "admin/products/confirm_delete.html", {"product": product})
