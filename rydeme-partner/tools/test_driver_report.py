import unittest
from driver_report import report


class Report(unittest.TestCase):
    def test_revisions(self):
        mirror = {"drivers": {"version": 2, "Lucia": dict(id=1, name="Lucia", revision=0),
                              "Jason": dict(id=2, name="Jason", revision=1)}}
        trip = dict(id=1, status="Completed", tip=4, late=5, damage=1, fuel=3)
        partner = dict(rdyeme_profiles_v1=dict(created=True, rev2=1), pro_history_count=dict(n=1),
                       pro_trip_1=trip, p2_1_pro_history_count=dict(n=1), p2_0_pro_trip_1=trip,
                       p2_1_pro_trip_1=dict(id=1, status="Driver cancelled"))
        rows = report(mirror, partner)
        self.assertEqual(rows["Lucia"]["storedReceipts"], dict(completed=1, tipsDollars=4, penaltiesDollars=9))
        self.assertEqual(rows["Jason"]["storedReceipts"]["completed"], 0)
        self.assertNotIn("storedReceipts", mirror["drivers"]["Lucia"])
        trip["tip"] = -1
        with self.assertRaises(ValueError):
            report(mirror, partner)
        mirror["drivers"]["version"] = 1
        with self.assertRaises(ValueError):
            report(mirror, partner)


if __name__ == "__main__":
    unittest.main()
