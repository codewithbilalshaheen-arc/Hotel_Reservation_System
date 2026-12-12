import os
import sys
import tempfile
import unittest
from datetime import date

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "gui"))
from hotel_core import Hotel, HotelError, parse_date, NUM_ROOMS

TODAY = date(2026, 12, 10)


def make(path=None):
    return Hotel(today=lambda: TODAY, path=path)


class CoreTests(unittest.TestCase):
    def test_bill_matches_assembly(self):
        h = make()
        b = h.book(3, "sara khan", TODAY, 8)
        self.assertEqual((b.room, b.subtotal, b.discount, b.tax, b.total), (117, 48000, 4800, 2160, 45360))
        b = h.book(2, "Bilal", TODAY, 10)
        self.assertEqual((b.room, b.total), (109, 33075))
        b = h.book(1, "Ali", TODAY, 3)
        self.assertEqual((b.room, b.total), (101, 6300))
        self.assertEqual(b.guest, "Ali")

    def test_name_rules(self):
        h = make()
        b = h.book(1, "abcdefghijklmnopqrstuvwxyz", TODAY, 1)
        self.assertEqual(b.guest, "Abcdefghijklmnopqrstuvwx")
        self.assertEqual(h.book(1, "A$B", TODAY, 1).guest, "A-B")
        with self.assertRaises(HotelError):
            h.book(1, "  ", TODAY, 1)

    def test_overlap_and_back_to_back(self):
        h = make()
        h.book(1, "Ali", TODAY, 3)
        with self.assertRaises(HotelError):
            h.book(1, "Bob", TODAY, 2, room=101)
        b = h.book(1, "Bob", date(2026, 12, 13), 2, room=101)
        self.assertEqual(b.check_out, date(2026, 12, 15))
        self.assertEqual(h.book(1, "Cy", TODAY, 2).room, 102)

    def test_room_choice_errors(self):
        h = make()
        with self.assertRaises(HotelError):
            h.book(1, "Omar", TODAY, 2, room=110)
        with self.assertRaises(HotelError):
            h.book(1, "Omar", TODAY, 2, room=999)
        self.assertEqual(h.book(2, "Omar", TODAY, 2, room=112).room, 112)

    def test_dates(self):
        h = make()
        with self.assertRaises(HotelError):
            h.book(1, "Ali", date(2026, 12, 9), 1)
        for bad in ("31/02/2027", "abc", "29/02/2027", "1/1/1999", "5/13/2027"):
            with self.assertRaises(HotelError):
                parse_date(bad, TODAY)
        self.assertEqual(parse_date("", TODAY), TODAY)
        self.assertEqual(parse_date("29/02/2028", TODAY), date(2028, 2, 29))
        self.assertEqual(parse_date("5/1/27", TODAY), date(2027, 1, 5))
        self.assertEqual(parse_date("10-12-2026", TODAY), TODAY)

    def test_capacity(self):
        h = make()
        for i in range(8):
            h.book(1, "G%d" % i, TODAY, 2)
        with self.assertRaises(HotelError):
            h.book(1, "X", TODAY, 2)
        self.assertEqual(h.book(1, "Later", date(2026, 12, 12), 1).room, 101)

    def test_states_checkout_cancel(self):
        h = make()
        h.book(1, "Ali", TODAY, 3)
        h.book(2, "Sara", date(2026, 12, 20), 2)
        self.assertEqual(h.room_state(101)[0], "occupied")
        self.assertEqual(h.room_state(109)[0], "reserved")
        self.assertEqual(h.report()["occupied"], 1)
        with self.assertRaises(HotelError):
            h.checkout(109)
        bill = h.checkout(101)
        self.assertEqual(bill.total, 6300)
        self.assertEqual((h.revenue, h.checkouts), (6300, 1))
        h.cancel(h.reservations_of(109)[0])
        self.assertEqual(h.reservations, [])

    def test_search(self):
        h = make()
        h.book(1, "Ahmed", TODAY, 2)
        h.book(1, "Ayesha", TODAY, 1)
        self.assertEqual([r.guest for r in h.search("aH")], ["Ahmed"])
        with self.assertRaises(HotelError):
            h.search("")

    def test_full_reservation_list(self):
        h = make()
        n = 0
        for room in range(101, 109):
            for day in range(1, 7):
                if n < 40:
                    h.book(1, "T%d" % n, date(2027, 1, day * 2), 1, room=room)
                    n += 1
        with self.assertRaises(HotelError):
            h.book(1, "Extra", date(2027, 2, 1), 1)

    def test_calendar(self):
        h = make()
        h.book(1, "Ali", TODAY, 3)
        grid = h.calendar(TODAY)
        self.assertEqual(grid[101][:5], [True, True, True, False, False])
        self.assertEqual(len(grid), NUM_ROOMS)

    def test_persistence_and_password(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "hotel.json")
            h = make(p)
            h.book(1, "Ali", TODAY, 3)
            h.checkout(101)
            h.book(3, "Sara", date(2026, 12, 20), 4)
            h.change_password("admin", "secret", "secret")
            h2 = make(p)
            self.assertEqual(h2.load_status, "loaded")
            self.assertEqual((h2.revenue, h2.checkouts), (6300, 1))
            self.assertEqual(h2.reservations[0].guest, "Sara")
            self.assertTrue(h2.check_password("secret"))
            self.assertFalse(h2.check_password("admin"))
            with open(p, "w") as fh:
                fh.write("{broken")
            self.assertEqual(make(p).load_status, "damaged")

    def test_password_rules(self):
        h = make()
        for args in [("bad", "a", "a"), ("admin", "", ""), ("admin", "a", "b"), ("admin", "x" * 13, "x" * 13)]:
            with self.assertRaises(HotelError):
                h.change_password(*args)

    def test_daily_report(self):
        h = make()
        h.book(1, "Ali", TODAY, 3)
        h.book(2, "Sara", date(2026, 12, 12), 5)
        txt = h.daily_report()
        self.assertIn("Occupied rooms      : 1 of 20", txt)
        self.assertIn("Rooms reserved later: 1", txt)
        self.assertIn("ARRIVALS TODAY\r\nRoom 101  Ali", txt)
        self.assertIn("DEPARTURES DUE TODAY\r\n  (none)", txt)
        with tempfile.TemporaryDirectory() as d:
            path = h.write_daily_report(d)
            self.assertTrue(path.endswith("RP261210.TXT"))
            self.assertTrue(os.path.exists(path))


if __name__ == "__main__":
    unittest.main()
