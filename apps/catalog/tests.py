from django.core.exceptions import ValidationError
from django.test import SimpleTestCase

from .models import Product
from .services import ensure_orderable, publish_errors


class ProductTypeRuleTests(SimpleTestCase):
    def test_prescription_is_blocked_online(self):
        with self.assertRaises(ValidationError):
            ensure_orderable([Product(name="Rx", product_type="prescription", status="active")])

    def test_active_otc_is_orderable(self):
        ensure_orderable([Product(name="OTC", product_type="otc", status="active")])

    def test_draft_is_blocked(self):
        with self.assertRaises(ValidationError):
            ensure_orderable([Product(name="Nháp", product_type="otc", status="draft")])

    def test_active_medicine_needs_registration(self):
        errors = publish_errors({"product_type": "otc", "status": "active"})
        self.assertIn("registration_number", errors)
        self.assertIn("active_ingredient_summary", errors)

    def test_prescription_has_no_sale_price(self):
        errors = publish_errors({"product_type": "prescription", "compare_at_price": 10})
        self.assertIn("compare_at_price", errors)
