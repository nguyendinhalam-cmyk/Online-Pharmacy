from django.core.management.base import BaseCommand
from django.db import transaction

from apps.core.reminders import send_due


class Command(BaseCommand):
    def handle(self, *args, **options):
        with transaction.atomic():
            self.stdout.write(f"Đã nhắc {send_due()} lịch")
