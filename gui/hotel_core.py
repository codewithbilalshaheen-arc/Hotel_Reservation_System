import hashlib
import json
import os
from dataclasses import dataclass
from datetime import date, timedelta
from typing import List, Optional

NUM_ROOMS = 20
ROOM_BASE = 101
NAME_MAX = 24
MAX_NIGHTS = 10
DISC_NIGHTS = 7
TAX_PCT = 5
MAX_RES = 40
PASS_MAX = 12
CAL_DAYS = 30

TYPE_NAMES = {1: "Single", 2: "Double", 3: "Suite"}
RATES = {1: 2000, 2: 3500, 3: 6000}
ROOM_TYPES = [1] * 8 + [2] * 8 + [3] * 4
DEFAULT_PASSWORD = "admin"


class HotelError(Exception):
    pass


@dataclass
class Reservation:
    room: int
    guest: str
    check_in: date
    nights: int

    @property
    def check_out(self) -> date:
        return self.check_in + timedelta(days=self.nights)


@dataclass
class Bill:
    guest: str
    room: int
    type_name: str
    check_in: date
    check_out: date
    nights: int
    rate: int
    subtotal: int
    discount: int
    tax: int
    total: int


def hash_password(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def parse_date(text: str, today: date) -> date:
    text = text.strip()
    if not text:
        return today
    parts = [p for p in "".join(c if c.isdigit() else " " for c in text).split()]
    if len(parts) != 3:
        raise HotelError("Invalid date. Use DD/MM/YYYY (2000-2099).")
    day, month, year = (int(p) for p in parts)
    if year < 100:
        year += 2000
    if not 2000 <= year <= 2099:
        raise HotelError("Invalid date. Use DD/MM/YYYY (2000-2099).")
    try:
        return date(year, month, day)
    except ValueError:
        raise HotelError("Invalid date. Use DD/MM/YYYY (2000-2099).")


class Hotel:
    def __init__(self, today=None, path: Optional[str] = None):
        self.today_fn = today or date.today
        self.path = path
        self.reservations: List[Reservation] = []
        self.revenue = 0
        self.checkouts = 0
        self.password_hash = hash_password(DEFAULT_PASSWORD)
        self.load_status = "new"
        if path:
            self.load()

    @property
    def today(self) -> date:
        return self.today_fn()

    def room_type(self, number: int) -> int:
        self.check_room(number)
        return ROOM_TYPES[number - ROOM_BASE]

    @staticmethod
    def check_room(number: int) -> None:
        if not (ROOM_BASE <= number < ROOM_BASE + NUM_ROOMS):
            raise HotelError("Invalid room number (101 to 120).")

    def make_bill(self, res: Reservation) -> Bill:
        rtype = self.room_type(res.room)
        rate = RATES[rtype]
        sub = rate * res.nights
        disc = sub // 10 if res.nights >= DISC_NIGHTS else 0
        tax = (sub - disc) * TAX_PCT // 100
        return Bill(res.guest, res.room, TYPE_NAMES[rtype], res.check_in, res.check_out,
                    res.nights, rate, sub, disc, tax, sub - disc + tax)

    def is_free(self, room: int, check_in: date, nights: int) -> bool:
        check_out = check_in + timedelta(days=nights)
        for r in self.reservations:
            if r.room == room and check_in < r.check_out and r.check_in < check_out:
                return False
        return True

    def free_rooms(self, rtype: int, check_in: date, nights: int) -> List[int]:
        return [ROOM_BASE + i for i, t in enumerate(ROOM_TYPES)
                if t == rtype and self.is_free(ROOM_BASE + i, check_in, nights)]

    def book(self, rtype: int, name: str, check_in: date, nights: int,
             room: Optional[int] = None) -> Bill:
        if rtype not in TYPE_NAMES:
            raise HotelError("Invalid room type. Choose 1, 2 or 3.")
        name = name.strip().replace("$", "-")[:NAME_MAX]
        if not name:
            raise HotelError("Name cannot be empty.")
        if check_in < self.today:
            raise HotelError("Check-in date cannot be in the past.")
        if not (1 <= nights <= MAX_NIGHTS):
            raise HotelError("Nights must be between 1 and 10.")
        free = self.free_rooms(rtype, check_in, nights)
        if not free:
            raise HotelError("No room of that type is free on those dates.")
        if room is None:
            room = free[0]
        else:
            self.check_room(room)
            if ROOM_TYPES[room - ROOM_BASE] != rtype:
                raise HotelError("That room is not of the chosen type.")
            if room not in free:
                raise HotelError("That room is already booked on those dates.")
        if len(self.reservations) >= MAX_RES:
            raise HotelError("Reservation list is full (40 bookings).")
        res = Reservation(room, name[0].upper() + name[1:], check_in, nights)
        self.reservations.append(res)
        self.save()
        return self.make_bill(res)

    def reservations_of(self, room: int) -> List[Reservation]:
        self.check_room(room)
        return sorted((r for r in self.reservations if r.room == room), key=lambda r: r.check_in)

    def room_state(self, room: int):
        rs = self.reservations_of(room)
        if not rs:
            return "vacant", None
        first = rs[0]
        return ("occupied" if first.check_in <= self.today else "reserved"), first

    def cancel(self, res: Reservation) -> None:
        if res not in self.reservations:
            raise HotelError("That reservation no longer exists.")
        self.reservations.remove(res)
        self.save()

    def checkout(self, room: int) -> Bill:
        state, res = self.room_state(room)
        if state != "occupied":
            raise HotelError("No guest is staying in that room now.")
        bill = self.make_bill(res)
        self.revenue += bill.total
        self.checkouts += 1
        self.reservations.remove(res)
        self.save()
        return bill

    def search(self, text: str) -> List[Reservation]:
        text = text.strip().lower()
        if not text:
            raise HotelError("Search text cannot be empty.")
        return [r for r in self.reservations if r.guest.lower().startswith(text)]

    def report(self) -> dict:
        states = [self.room_state(ROOM_BASE + i)[0] for i in range(NUM_ROOMS)]
        occ = states.count("occupied")
        return {"occupied": occ, "vacant": NUM_ROOMS - occ,
                "reserved": states.count("reserved"),
                "percent": occ * 100 // NUM_ROOMS,
                "checkouts": self.checkouts, "revenue": self.revenue}

    def calendar(self, start: date, days: int = CAL_DAYS):
        grid = {}
        for i in range(NUM_ROOMS):
            room = ROOM_BASE + i
            row = []
            for d in range(days):
                day = start + timedelta(days=d)
                row.append(any(r.room == room and r.check_in <= day < r.check_out
                               for r in self.reservations))
            grid[room] = row
        return grid

    def check_password(self, text: str) -> bool:
        return hash_password(text) == self.password_hash

    def change_password(self, old: str, new: str, again: str) -> None:
        if not self.check_password(old):
            raise HotelError("Wrong password.")
        if not new:
            raise HotelError("New password cannot be empty.")
        if len(new) > PASS_MAX:
            raise HotelError("Password is limited to 12 characters.")
        if new != again:
            raise HotelError("Passwords do not match.")
        self.password_hash = hash_password(new)
        self.save()

    def daily_report(self) -> str:
        today = self.today
        rep = self.report()
        lines = ["HOTEL RESERVATION SYSTEM - DAILY REPORT",
                 "Date                : " + today.strftime("%d/%m/%Y"),
                 "-" * 60,
                 "Occupied rooms      : %d of %d" % (rep["occupied"], NUM_ROOMS),
                 "Vacant rooms        : %d" % rep["vacant"],
                 "Rooms reserved later: %d" % rep["reserved"],
                 "Occupancy rate      : %d %%" % rep["percent"],
                 "Check-outs done     : %d" % rep["checkouts"],
                 "Revenue collected   : Rs %d" % rep["revenue"],
                 ""]
        sections = [
            ("ARRIVALS TODAY", lambda r: r.check_in == today),
            ("DEPARTURES DUE TODAY", lambda r: r.check_out == today),
            ("IN-HOUSE GUESTS", lambda r: r.check_in <= today),
            ("UPCOMING RESERVATIONS", lambda r: r.check_in > today),
        ]
        for title, pred in sections:
            lines.append(title)
            hits = [r for r in self.reservations if pred(r)]
            for r in hits:
                b = self.make_bill(r)
                lines.append("Room %d  %-24s %-6s %s - %s  Rs %d" % (
                    r.room, r.guest, b.type_name, r.check_in.strftime("%d/%m/%Y"),
                    r.check_out.strftime("%d/%m/%Y"), b.total))
            if not hits:
                lines.append("  (none)")
            lines.append("")
        return "\r\n".join(lines) + "\r\n"

    def write_daily_report(self, folder: str) -> str:
        name = "RP" + self.today.strftime("%y%m%d") + ".TXT"
        full = os.path.join(folder, name)
        with open(full, "w", newline="") as fh:
            fh.write(self.daily_report())
        return full

    def save(self) -> None:
        if not self.path:
            return
        data = {
            "password_hash": self.password_hash,
            "revenue": self.revenue,
            "checkouts": self.checkouts,
            "reservations": [{"room": r.room, "guest": r.guest,
                              "check_in": r.check_in.isoformat(), "nights": r.nights}
                             for r in self.reservations],
        }
        tmp = self.path + ".tmp"
        with open(tmp, "w") as fh:
            json.dump(data, fh, indent=1)
        os.replace(tmp, self.path)

    def load(self) -> None:
        if not os.path.exists(self.path):
            self.load_status = "new"
            return
        try:
            with open(self.path) as fh:
                data = json.load(fh)
            reservations = [Reservation(int(x["room"]), str(x["guest"]),
                                        date.fromisoformat(x["check_in"]), int(x["nights"]))
                            for x in data["reservations"]]
            self.password_hash = str(data["password_hash"])
            self.revenue = int(data["revenue"])
            self.checkouts = int(data["checkouts"])
            self.reservations = reservations
            self.load_status = "loaded"
        except (ValueError, KeyError, TypeError, OSError):
            self.load_status = "damaged"
