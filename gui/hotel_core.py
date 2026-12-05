"""
hotel_core.py - business logic for the Hotel Reservation System.

This mirrors hotel.asm exactly (same rooms, rates, discount, tax, limits),
so the GUI shows the same numbers as the assembly program.
"""
from dataclasses import dataclass
from typing import List, Optional

NUM_ROOMS = 10
ROOM_BASE = 101
NAME_MAX = 14          # NAME_LEN-1 in the assembly
MAX_NIGHTS = 10
DISC_NIGHTS = 7        # 7+ nights -> 10% discount
TAX_PCT = 5

TYPE_NAMES = {1: "Single", 2: "Double", 3: "Suite"}
RATES = {1: 2000, 2: 3500, 3: 6000}
ROOM_TYPES = [1, 1, 1, 1, 2, 2, 2, 2, 3, 3]   # rooms 101..110


class HotelError(Exception):
    """Raised for any invalid action; the message is shown to the user."""


@dataclass
class Room:
    number: int
    rtype: int
    occupied: bool = False
    guest: str = ""
    nights: int = 0


@dataclass
class Bill:
    guest: str
    room: int
    type_name: str
    nights: int
    rate: int
    subtotal: int
    discount: int
    tax: int
    total: int


class Hotel:
    def __init__(self):
        self.rooms: List[Room] = [
            Room(ROOM_BASE + i, t) for i, t in enumerate(ROOM_TYPES)
        ]
        self.revenue = 0
        self.checkouts = 0

    # ---- helpers -----------------------------------------------------------
    def get_room(self, number: int) -> Room:
        if not (ROOM_BASE <= number < ROOM_BASE + NUM_ROOMS):
            raise HotelError("Invalid room number (101-110).")
        return self.rooms[number - ROOM_BASE]

    @staticmethod
    def make_bill(room: Room) -> Bill:
        rate = RATES[room.rtype]
        sub = rate * room.nights
        disc = sub // 10 if room.nights >= DISC_NIGHTS else 0
        tax = (sub - disc) * TAX_PCT // 100
        return Bill(room.guest, room.number, TYPE_NAMES[room.rtype],
                    room.nights, rate, sub, disc, tax, sub - disc + tax)

    # ---- menu actions ------------------------------------------------------
    def book(self, rtype: int, name: str, nights: int) -> Bill:
        if rtype not in TYPE_NAMES:
            raise HotelError("Invalid room type.")
        name = name.strip()[:NAME_MAX]
        if not name:
            raise HotelError("Name cannot be empty.")
        if not (1 <= nights <= MAX_NIGHTS):
            raise HotelError("Nights must be between 1 and 10.")
        # first vacant room of that type (like FindVacant in the assembly)
        for r in self.rooms:
            if r.rtype == rtype and not r.occupied:
                r.occupied, r.guest, r.nights = True, name, nights
                return self.make_bill(r)
        raise HotelError("Sorry, no vacant room of that type.")

    def cancel(self, number: int) -> None:
        r = self.get_room(number)
        if not r.occupied:
            raise HotelError("That room is not currently occupied.")
        r.occupied, r.guest, r.nights = False, "", 0

    def search(self, text: str) -> List[Room]:
        text = text.strip().lower()
        if not text:
            raise HotelError("Search text cannot be empty.")
        return [r for r in self.rooms
                if r.occupied and r.guest.lower().startswith(text)]

    def checkout(self, number: int) -> Bill:
        r = self.get_room(number)
        if not r.occupied:
            raise HotelError("That room is not currently occupied.")
        bill = self.make_bill(r)
        self.revenue += bill.total
        self.checkouts += 1
        r.occupied, r.guest, r.nights = False, "", 0
        return bill

    def report(self) -> dict:
        occ = sum(r.occupied for r in self.rooms)
        return {"occupied": occ, "vacant": NUM_ROOMS - occ,
                "percent": occ * 100 // NUM_ROOMS,
                "checkouts": self.checkouts, "revenue": self.revenue}
