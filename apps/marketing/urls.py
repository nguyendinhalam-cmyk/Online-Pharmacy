from django.urls import path

from . import views

app_name = "marketing"

urlpatterns = [
    path("bai-viet/", views.article_list_view, name="article_list"),
    path("bai-viet/<slug:slug>/", views.article_detail_view, name="article_detail"),
    path("chien-dich/", views.campaign_landing_view, name="campaign_landing"),
    path("api/vouchers/validate/", views.api_validate_voucher, name="api_validate_voucher"),
]

