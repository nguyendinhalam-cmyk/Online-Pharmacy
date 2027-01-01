from django.urls import path

from . import views

app_name = "catalog"

urlpatterns = [
    path("manage/", views.product_list, name="manage_list"),
    path("manage/add/", views.product_edit, name="manage_add"),
    path("manage/<int:pk>/edit/", views.product_edit, name="manage_edit"),
    path("manage/<int:pk>/delete/", views.product_delete, name="manage_delete"),
]
