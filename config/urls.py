from django.contrib import admin
from django.urls import include, path

from apps.marketing import views as marketing_views

urlpatterns = [
    path("django-admin/", admin.site.urls),
    path("robots.txt", marketing_views.robots_txt, name="robots_txt"),
    path("sitemap.xml", marketing_views.sitemap_xml, name="sitemap_xml"),
    path("", include("apps.core.urls")),
    path("accounts/", include("apps.accounts.urls")),
    path("products/", include("apps.catalog.urls")),
    path("cart/", include("apps.cart.urls")),
    path("orders/", include("apps.orders.urls")),
    path("prescriptions/", include("apps.prescriptions.urls")),
    path("marketing/", include("apps.marketing.urls")),
    path("analytics/", include("apps.analytics.urls")),
]

