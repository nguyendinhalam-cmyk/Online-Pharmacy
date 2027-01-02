from django.test import SimpleTestCase

from .vnpay import sign, verify


class SignatureTests(SimpleTestCase):
    def test_valid_and_tampered(self):
        params = {"vnp_TxnRef": "A1", "vnp_Amount": "1000000"}
        data = {**params, "vnp_SecureHash": sign(params, "secret")}
        self.assertTrue(verify(data, "secret"))
        self.assertFalse(verify({**data, "vnp_Amount": "100"}, "secret"))
