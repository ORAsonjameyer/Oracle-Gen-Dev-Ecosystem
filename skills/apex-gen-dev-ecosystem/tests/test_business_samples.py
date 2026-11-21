"""Safety checks for provisioning the historical business examples."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'db/seed'))
from db_seed_business import business_sql


class BusinessSamplesTest(unittest.TestCase):
    def test_existing_rows_are_not_updated_or_deleted(self):
        sql = business_sql().upper()
        self.assertNotIn('WHEN MATCHED THEN UPDATE', sql)
        self.assertNotIn('DELETE FROM', sql)
        self.assertIn('IF EXISTING_ROWS = 0 THEN', sql)
        self.assertIn('EXISTING BUSINESS DATA DETECTED', sql)

    def test_original_order_totals_are_inserted(self):
        sql = business_sql()
        self.assertIn("'DELIVERED' status, 149 total_amount", sql)
        self.assertIn("'CONFIRMED', 249", sql)
        self.assertIn("'NEW', 99", sql)


if __name__ == '__main__':
    unittest.main()
