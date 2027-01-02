from django.urls import path
from . import views

app_name = "prescriptions"

urlpatterns = [
    path("", views.upload, name="upload"),
    path("<int:pk>/file/", views.download, name="download"),
    path("review/", views.review_list, name="review"),
]
