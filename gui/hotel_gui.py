"""
hotel_gui.py - Tkinter GUI for the Hotel Reservation System.
Run:  python gui/hotel_gui.py
Uses only the Python standard library (tkinter ships with Python).
"""
import os
import shutil
import subprocess
import tkinter as tk
from tkinter import ttk, messagebox

from hotel_core import (Hotel, HotelError, RATES, TYPE_NAMES, NAME_MAX,
                        MAX_NIGHTS, NUM_ROOMS, ROOM_BASE)

BG = "#f4f6fa"
NAVY = "#1f3a5f"
GREEN = "#2e8b57"
RED = "#c0392b"


class HotelApp(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("Hotel Reservation System - Air University")
        self.geometry("860x600")
        self.minsize(820, 560)
        self.configure(bg=BG)
        self.hotel = Hotel()
        self._style()
        self._header()

        self.tabs = ttk.Notebook(self)
        self.tabs.pack(fill="both", expand=True, padx=12, pady=(0, 6))
        self._build_book()
        self._build_rooms()
        self._build_manage()
        self._build_search()
        self._build_report()
        self.tabs.bind("<<NotebookTabChanged>>", lambda e: self.refresh_all())

        self.status = tk.StringVar(value="Ready.")
        tk.Label(self, textvariable=self.status, anchor="w", bg=BG, fg="#444",
                 font=("Segoe UI", 10)).pack(fill="x", padx=14, pady=(0, 8))
        self.refresh_all()

    # ---------------------------------------------------------------- styling
    def _style(self):
        s = ttk.Style(self)
        try:
            s.theme_use("clam")
        except tk.TclError:
            pass
        s.configure("TNotebook", background=BG)
        s.configure("TNotebook.Tab", padding=(16, 8), font=("Segoe UI", 10, "bold"))
        s.configure("TFrame", background=BG)
        s.configure("TLabel", background=BG, font=("Segoe UI", 10))
        s.configure("TButton", font=("Segoe UI", 10, "bold"), padding=6)
        s.configure("Treeview", rowheight=26, font=("Segoe UI", 10))
        s.configure("Treeview.Heading", font=("Segoe UI", 10, "bold"))

    def _header(self):
        bar = tk.Frame(self, bg=NAVY)
        bar.pack(fill="x", pady=(0, 10))
        tk.Label(bar, text="HOTEL RESERVATION SYSTEM", bg=NAVY, fg="white",
                 font=("Segoe UI", 16, "bold")).pack(side="left", padx=16, pady=12)
        ttk.Button(bar, text="Run original DOS version",
                   command=self.run_dos_version).pack(side="right", padx=16)

    # ---------------------------------------------------------------- helpers
    def say(self, msg):
        self.status.set(msg)

    def error(self, e):
        self.say("Error: " + str(e))
        messagebox.showerror("Error", str(e))

    @staticmethod
    def bill_text(b):
        lines = [
            "------------------ BILL ------------------",
            f"Guest      : {b.guest}",
            f"Room       : {b.room} ({b.type_name})",
            f"Nights     : {b.nights}",
            f"Rate/night : Rs {b.rate}",
            f"Subtotal   : Rs {b.subtotal}",
            f"Discount   : Rs {b.discount}" + ("  (10% for 7+ nights)" if b.discount else ""),
            f"Tax (5%)   : Rs {b.tax}",
            "------------------------------------------",
            f"TOTAL DUE  : Rs {b.total}",
        ]
        return "\n".join(lines)

    def _room_number(self, var):
        try:
            return int(var.get())
        except ValueError:
            raise HotelError("Enter a valid room number (101-110).")

    def occupied_numbers(self):
        return [str(r.number) for r in self.hotel.rooms if r.occupied]

    # ------------------------------------------------------------------ BOOK
    def _build_book(self):
        f = ttk.Frame(self.tabs, padding=18)
        self.tabs.add(f, text="Book a room")
        self.type_var = tk.IntVar(value=1)
        ttk.Label(f, text="Room type", font=("Segoe UI", 11, "bold")).grid(
            row=0, column=0, sticky="w")
        for i, t in enumerate((1, 2, 3)):
            ttk.Radiobutton(f, text=f"{TYPE_NAMES[t]} - Rs {RATES[t]} / night",
                            variable=self.type_var, value=t).grid(
                row=1 + i, column=0, sticky="w", pady=2)
        ttk.Label(f, text=f"Guest name (max {NAME_MAX} chars)").grid(
            row=4, column=0, sticky="w", pady=(14, 0))
        self.name_var = tk.StringVar()
        ttk.Entry(f, textvariable=self.name_var, width=30).grid(
            row=5, column=0, sticky="w")
        ttk.Label(f, text=f"Nights (1-{MAX_NIGHTS})").grid(
            row=6, column=0, sticky="w", pady=(14, 0))
        self.nights_var = tk.IntVar(value=1)
        ttk.Spinbox(f, from_=1, to=MAX_NIGHTS, textvariable=self.nights_var,
                    width=6).grid(row=7, column=0, sticky="w")
        ttk.Button(f, text="Confirm booking", command=self.do_book).grid(
            row=8, column=0, sticky="w", pady=18)
        self.book_out = tk.Text(f, width=46, height=14, font=("Consolas", 10),
                                state="disabled", bg="white")
        self.book_out.grid(row=0, column=1, rowspan=9, padx=24, sticky="n")

    def _show(self, widget, text):
        widget.config(state="normal")
        widget.delete("1.0", "end")
        widget.insert("1.0", text)
        widget.config(state="disabled")

    def do_book(self):
        try:
            nights = int(self.nights_var.get())
        except (tk.TclError, ValueError):
            return self.error(HotelError("Nights must be a number."))
        try:
            bill = self.hotel.book(self.type_var.get(), self.name_var.get(), nights)
        except HotelError as e:
            return self.error(e)
        self._show(self.book_out, "Reservation CONFIRMED!\n\n" + self.bill_text(bill))
        self.say(f"Room {bill.room} booked for {bill.guest}.")
        self.name_var.set("")
        self.refresh_all()

    # ----------------------------------------------------------------- ROOMS
    def _build_rooms(self):
        f = ttk.Frame(self.tabs, padding=12)
        self.tabs.add(f, text="View rooms")
        cols = ("room", "type", "rate", "status", "nights", "guest")
        self.tree = ttk.Treeview(f, columns=cols, show="headings", height=11)
        for c, w in zip(cols, (70, 90, 80, 110, 80, 220)):
            self.tree.heading(c, text=c.capitalize())
            self.tree.column(c, width=w, anchor="center" if c != "guest" else "w")
        self.tree.tag_configure("occ", background="#fde8e6")
        self.tree.tag_configure("vac", background="#e6f4ea")
        self.tree.pack(fill="both", expand=True)

    def refresh_rooms(self):
        self.tree.delete(*self.tree.get_children())
        for r in self.hotel.rooms:
            self.tree.insert("", "end", tags=("occ" if r.occupied else "vac",),
                             values=(r.number, TYPE_NAMES[r.rtype], RATES[r.rtype],
                                     "OCCUPIED" if r.occupied else "VACANT",
                                     r.nights if r.occupied else "-",
                                     r.guest if r.occupied else "-"))

    # ---------------------------------------------------------------- MANAGE
    def _build_manage(self):
        f = ttk.Frame(self.tabs, padding=18)
        self.tabs.add(f, text="Cancel / Check-out")
        ttk.Label(f, text="Occupied room", font=("Segoe UI", 11, "bold")).grid(
            row=0, column=0, sticky="w")
        self.room_var = tk.StringVar()
        self.room_box = ttk.Combobox(f, textvariable=self.room_var, width=10)
        self.room_box.grid(row=1, column=0, sticky="w", pady=4)
        bt = ttk.Frame(f)
        bt.grid(row=2, column=0, sticky="w", pady=12)
        ttk.Button(bt, text="Cancel reservation", command=self.do_cancel).pack(
            side="left", padx=(0, 8))
        ttk.Button(bt, text="Check-out & bill", command=self.do_checkout).pack(side="left")
        self.manage_out = tk.Text(f, width=46, height=14, font=("Consolas", 10),
                                  state="disabled", bg="white")
        self.manage_out.grid(row=0, column=1, rowspan=4, padx=24, sticky="n")

    def do_cancel(self):
        try:
            n = self._room_number(self.room_var)
            if not self.hotel.get_room(n).occupied:
                raise HotelError("That room is not currently occupied.")
            if not messagebox.askyesno("Confirm", f"Cancel the reservation for room {n}?"):
                return
            self.hotel.cancel(n)
        except HotelError as e:
            return self.error(e)
        self._show(self.manage_out, f"Reservation cancelled.\nRoom {n} is vacant again.")
        self.say(f"Room {n} cancelled.")
        self.room_var.set("")
        self.refresh_all()

    def do_checkout(self):
        try:
            bill = self.hotel.checkout(self._room_number(self.room_var))
        except HotelError as e:
            return self.error(e)
        self._show(self.manage_out, self.bill_text(bill) +
                   "\n\nCheck-out complete. Payment received.\nRoom is vacant.")
        self.say(f"Room {bill.room} checked out. Rs {bill.total} received.")
        self.room_var.set("")
        self.refresh_all()

    # ---------------------------------------------------------------- SEARCH
    def _build_search(self):
        f = ttk.Frame(self.tabs, padding=18)
        self.tabs.add(f, text="Search guest")
        ttk.Label(f, text="Name or first letters (not case-sensitive)").pack(anchor="w")
        row = ttk.Frame(f)
        row.pack(anchor="w", pady=8)
        self.search_var = tk.StringVar()
        e = ttk.Entry(row, textvariable=self.search_var, width=28)
        e.pack(side="left", padx=(0, 8))
        e.bind("<Return>", lambda ev: self.do_search())
        ttk.Button(row, text="Search", command=self.do_search).pack(side="left")
        self.search_out = tk.Text(f, width=60, height=12, font=("Consolas", 10),
                                  state="disabled", bg="white")
        self.search_out.pack(anchor="w", pady=8)

    def do_search(self):
        try:
            hits = self.hotel.search(self.search_var.get())
        except HotelError as e:
            return self.error(e)
        if hits:
            txt = "\n".join(f"Match found -> Room {r.number} ({r.guest}), "
                            f"{TYPE_NAMES[r.rtype]}, {r.nights} night(s)" for r in hits)
        else:
            txt = "No guest found with that name."
        self._show(self.search_out, txt)
        self.say(f"{len(hits)} match(es).")

    # ---------------------------------------------------------------- REPORT
    def _build_report(self):
        f = ttk.Frame(self.tabs, padding=24)
        self.tabs.add(f, text="Report")
        self.rep_vars = {}
        labels = [("occupied", "Occupied rooms"), ("vacant", "Vacant rooms"),
                  ("percent", "Occupancy rate"), ("checkouts", "Completed check-outs"),
                  ("revenue", "Revenue collected")]
        for i, (k, text) in enumerate(labels):
            ttk.Label(f, text=text + ":", font=("Segoe UI", 12)).grid(
                row=i, column=0, sticky="w", pady=8)
            v = tk.StringVar()
            self.rep_vars[k] = v
            tk.Label(f, textvariable=v, bg=BG, fg=NAVY,
                     font=("Segoe UI", 14, "bold")).grid(row=i, column=1, sticky="w", padx=24)
        self.occ_bar = ttk.Progressbar(f, length=360, maximum=100)
        self.occ_bar.grid(row=len(labels), column=0, columnspan=2, sticky="w", pady=20)

    def refresh_report(self):
        r = self.hotel.report()
        self.rep_vars["occupied"].set(f"{r['occupied']} of {NUM_ROOMS}")
        self.rep_vars["vacant"].set(str(r["vacant"]))
        self.rep_vars["percent"].set(f"{r['percent']} %")
        self.rep_vars["checkouts"].set(str(r["checkouts"]))
        self.rep_vars["revenue"].set(f"Rs {r['revenue']}")
        self.occ_bar["value"] = r["percent"]

    # ------------------------------------------------------------------ misc
    def refresh_all(self):
        self.refresh_rooms()
        self.refresh_report()
        self.room_box["values"] = self.occupied_numbers()

    def run_dos_version(self):
        """Launch the original assembly HOTEL.EXE in DOSBox, if installed."""
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        exe = os.path.join(root, "bin", "HOTEL.EXE")
        dosbox = shutil.which("dosbox") or shutil.which("dosbox-x")
        if not dosbox:
            return messagebox.showinfo(
                "DOSBox not found",
                "Install DOSBox (https://www.dosbox.com) and make sure it is on your PATH.")
        if not os.path.exists(exe):
            return messagebox.showerror("Missing file", f"Not found:\n{exe}")
        subprocess.Popen([dosbox, exe, "-exit"])


if __name__ == "__main__":
    HotelApp().mainloop()
