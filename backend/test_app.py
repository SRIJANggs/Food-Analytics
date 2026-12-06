"""Lightweight API tests. Run with: python -m unittest -v test_app.py

These tests mock database access, so they do not modify the real food_delivery database.
"""
import unittest
from unittest.mock import patch
import app as api


class ApiTests(unittest.TestCase):
    def setUp(self):
        self.client = api.app.test_client()

    @patch("app.fetch_all", return_value=[{"ok": 1}])
    def test_health_returns_connected(self, _fetch):
        response = self.client.get("/api/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json()["database"], "connected")

    def test_orders_rejects_invalid_status_filter(self):
        response = self.client.get("/api/orders?status=Shipped")
        self.assertEqual(response.status_code, 400)
        self.assertIn("Invalid", response.get_json()["error"])

    def test_status_update_rejects_invalid_status_without_database(self):
        response = self.client.patch("/api/orders/1/status", json={"status": "Shipped"})
        self.assertEqual(response.status_code, 400)

    @patch("app.fetch_all", return_value=[])
    def test_orders_returns_json_list(self, _fetch):
        response = self.client.get("/api/orders")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json(), [])

    @patch("app.fetch_all", return_value=[{"month": "2026-01", "revenue": 100.0}])
    def test_monthly_revenue_returns_rows(self, _fetch):
        response = self.client.get("/api/analytics/monthly-revenue")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json()[0]["month"], "2026-01")

    def test_safe_converts_timedelta(self):
        from datetime import timedelta
        self.assertEqual(api.safe(timedelta(hours=1, minutes=2)), "1:02:00")


if __name__ == "__main__":
    unittest.main(verbosity=2)
