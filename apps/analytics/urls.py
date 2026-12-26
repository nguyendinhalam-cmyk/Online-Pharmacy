from django.urls import path

from . import views

app_name = "analytics"

urlpatterns = [
    path("", views.dashboard_view, name="dashboard"),
    path("api/overview/", views.api_overview, name="api_overview"),
    path("api/drilldown/", views.api_drilldown, name="api_drilldown"),
    path("api/track/", views.api_track_event, name="api_track"),
]
