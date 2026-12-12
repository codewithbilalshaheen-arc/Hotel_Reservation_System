import os
import shutil
import subprocess
import tkinter as tk
from tkinter import ttk, messagebox, simpledialog

from hotel_core import (Hotel, HotelError, RATES, TYPE_NAMES, NAME_MAX, MAX_NIGHTS,
                        NUM_ROOMS, ROOM_BASE, CAL_DAYS, parse_date)
from datetime import date, timedelta

BG = "#f4f6fa"
NAVY = "#1f3a5f"
GREEN = "#2e8b57"
RED = "#c0392b"
AMBER = "#c98a1b"

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA_FILE = os.path.join(ROOT, "hotel_data.json")


class HotelApp(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("Hotel Reservation System - Air University")
        self.geometry("980x640")
        self.minsize(900, 600)
        self.configure(bg=BG)
        self.hotel = Hotel(path=DATA_FILE)
        self.cal_start = self.hotel.today
        self.res_rows = {}
        self._style()
        self._header()

        self.tabs = ttk.Notebook(self)
        self.tabs.pack(fill="both", expand=True, padx=12, pady=(0, 6))
        self._build_book()
        self._build_rooms()
        self._build_manage()
        self._build_search()
        self._build_calendar()
        self._build_report()
        self.tabs.bind("<<NotebookTabChanged>>", lambda e: self.refresh_all())

        self.status = tk.StringVar(value=self._load_message())
        tk.Label(self, textvariable=self.status, anchor="w", bg=BG, fg="#444",
                 font=("Segoe UI", 10)).pack(fill="x", padx=14, pady=(0, 8))
        self.refresh_all()

    def _load_message(self):
        return {"loaded": "Saved reservations loaded.",
                "damaged": "Data file is damaged - started with an empty hotel.",
                "new": "No saved data found - starting with an empty hotel."}[self.hotel.load_status]

    def _style(self):
        s = ttk.Style(self)
        try:
            s.theme_use("clam")
        except tk.TclError:
            pass
        s.configure("TNotebook", background=BG)
        s.configure("TNotebook.Tab", padding=(14, 8), font=("Segoe UI", 10, "bold"))
        s.configure("TFrame", background=BG)
        s.configure("TLabel", background=BG, font=("Segoe UI", 10))
        s.configure("TButton", font=("Segoe UI", 10, "bold"), padding=6)
        s.configure("Treeview", rowheight=24, font=("Segoe UI", 10))
        s.configure("Treeview.Heading", font=("Segoe UI", 10, "bold"))

    def _header(self):
        bar = tk.Frame(self, bg=NAVY)
        bar.pack(fill="x", pady=(0, 10))
        tk.Label(bar, text="HOTEL RESERVATION SYSTEM", bg=NAVY, fg="white",
                 font=("Segoe UI", 16, "bold")).pack(side="left", padx=16, pady=12)
        ttk.Button(bar, text="Run original DOS version",
                   command=self.run_dos_version).pack(side="right", padx=16)

    def say(self, msg):
        self.status.set(msg)

    def error(self, e):
        self.say("Error: " + str(e))
        messagebox.showerror("Error", str(e))

    def ask_password(self):
        for attempt in range(3):
            text = simpledialog.askstring("Operator login", "Password:", show="*", parent=self)
            if text is None:
                return False
            if self.hotel.check_password(text):
                return True
            messagebox.showerror("Error", "Wrong password.")
        messagebox.showerror("Error", "Too many wrong attempts. Program closed.")
        return False

    @staticmethod
    def bill_text(b):
        lines = [
            "------------------ BILL ------------------",
            f"Guest      : {b.guest}",
            f"Room       : {b.room} ({b.type_name})",
            f"Stay       : {b.check_in:%d/%m/%Y} - {b.check_out:%d/%m/%Y}",
            f"Nights     : {b.nights}",
            f"Rate/night : Rs {b.rate}",
            f"Subtotal   : Rs {b.subtotal}",
            f"Discount   : Rs {b.discount}" + ("  (10% for 7+ nights)" if b.discount else ""),
            f"Tax (5%)   : Rs {b.tax}",
            "------------------------------------------",
            f"TOTAL DUE  : Rs {b.total}",
        ]
        return "\n".join(lines)

    def _show(self, widget, text):
        widget.config(state="normal")
        widget.delete("1.0", "end")
        widget.insert("1.0", text)
        widget.config(state="disabled")

    def _build_book(self):
        f = ttk.Frame(self.tabs, padding=18)
        self.tabs.add(f, text="Book a room")
        self.type_var = tk.IntVar(value=1)
        ttk.Label(f, text="Room type", font=("Segoe UI", 11, "bold")).grid(row=0, column=0, sticky="w")
        for i, t in enumerate((1, 2, 3)):
            ttk.Radiobutton(f, text=f"{TYPE_NAMES[t]} - Rs {RATES[t]} / night",
                            variable=self.type_var, value=t,
                            command=self.refresh_free).grid(row=1 + i, column=0, sticky="w", pady=2)
        ttk.Label(f, text=f"Guest name (max {NAME_MAX} chars)").grid(row=4, column=0, sticky="w", pady=(12, 0))
        self.name_var = tk.StringVar()
        ttk.Entry(f, textvariable=self.name_var, width=30).grid(row=5, column=0, sticky="w")
        ttk.Label(f, text="Check-in date (DD/MM/YYYY, empty = today)").grid(row=6, column=0, sticky="w", pady=(12, 0))
        self.date_var = tk.StringVar()
        de = ttk.Entry(f, textvariable=self.date_var, width=16)
        de.grid(row=7, column=0, sticky="w")
        de.bind("<FocusOut>", lambda e: self.refresh_free())
        ttk.Label(f, text=f"Nights (1-{MAX_NIGHTS})").grid(row=8, column=0, sticky="w", pady=(12, 0))
        self.nights_var = tk.IntVar(value=1)
        ttk.Spinbox(f, from_=1, to=MAX_NIGHTS, textvariable=self.nights_var, width=6,
                    command=self.refresh_free).grid(row=9, column=0, sticky="w")
        ttk.Label(f, text="Room").grid(row=10, column=0, sticky="w", pady=(12, 0))
        self.pick_var = tk.StringVar(value="Automatic")
        self.pick_box = ttk.Combobox(f, textvariable=self.pick_var, width=14, state="readonly",
                                     values=["Automatic"])
        self.pick_box.grid(row=11, column=0, sticky="w")
        ttk.Button(f, text="Check free rooms", command=self.refresh_free).grid(row=12, column=0, sticky="w", pady=(10, 0))
        ttk.Button(f, text="Confirm booking", command=self.do_book).grid(row=13, column=0, sticky="w", pady=10)
        self.book_out = tk.Text(f, width=46, height=17, font=("Consolas", 10), state="disabled", bg="white")
        self.book_out.grid(row=0, column=1, rowspan=14, padx=24, sticky="n")

    def refresh_free(self):
        try:
            check_in = parse_date(self.date_var.get(), self.hotel.today)
            nights = int(self.nights_var.get())
            free = self.hotel.free_rooms(self.type_var.get(), check_in, nights)
        except (HotelError, tk.TclError, ValueError):
            free = []
        self.pick_box["values"] = ["Automatic"] + [str(n) for n in free]
        if self.pick_var.get() not in self.pick_box["values"]:
            self.pick_var.set("Automatic")

    def do_book(self):
        try:
            nights = int(self.nights_var.get())
        except (tk.TclError, ValueError):
            return self.error(HotelError("Nights must be a number."))
        try:
            check_in = parse_date(self.date_var.get(), self.hotel.today)
            pick = self.pick_var.get()
            room = None if pick == "Automatic" else int(pick)
            bill = self.hotel.book(self.type_var.get(), self.name_var.get(), check_in, nights, room)
        except HotelError as e:
            return self.error(e)
        self._show(self.book_out, "Reservation CONFIRMED!\n\n" + self.bill_text(bill))
        self.say(f"Room {bill.room} booked for {bill.guest}. Saved.")
        self.name_var.set("")
        self.pick_var.set("Automatic")
        self.refresh_all()

    def _build_rooms(self):
        f = ttk.Frame(self.tabs, padding=12)
        self.tabs.add(f, text="View rooms")
        cols = ("room", "type", "rate", "status", "guest", "checkin", "nights")
        heads = ("Room", "Type", "Rate", "Status", "Guest", "Check-in", "Nights")
        self.tree = ttk.Treeview(f, columns=cols, show="headings", height=20)
        for c, h, w in zip(cols, heads, (60, 80, 70, 100, 220, 110, 70)):
            self.tree.heading(c, text=h)
            self.tree.column(c, width=w, anchor="center" if c != "guest" else "w")
        self.tree.tag_configure("occupied", background="#fde8e6")
        self.tree.tag_configure("vacant", background="#e6f4ea")
        self.tree.tag_configure("reserved", background="#fff3d6")
        self.tree.pack(fill="both", expand=True)

    def refresh_rooms(self):
        self.tree.delete(*self.tree.get_children())
        for i in range(NUM_ROOMS):
            number = ROOM_BASE + i
            state, res = self.hotel.room_state(number)
            rtype = self.hotel.room_type(number)
            self.tree.insert("", "end", tags=(state,), values=(
                number, TYPE_NAMES[rtype], RATES[rtype], state.capitalize(),
                res.guest if res else "-",
                f"{res.check_in:%d/%m/%Y}" if res else "-",
                res.nights if res else "-"))

    def _build_manage(self):
        f = ttk.Frame(self.tabs, padding=12)
        self.tabs.add(f, text="Cancel / Check-out")
        cols = ("room", "guest", "checkin", "checkout", "nights")
        heads = ("Room", "Guest", "Check-in", "Check-out", "Nights")
        self.res_tree = ttk.Treeview(f, columns=cols, show="headings", height=12, selectmode="browse")
        for c, h, w in zip(cols, heads, (70, 220, 110, 110, 70)):
            self.res_tree.heading(c, text=h)
            self.res_tree.column(c, width=w, anchor="center" if c != "guest" else "w")
        self.res_tree.grid(row=0, column=0, columnspan=2, sticky="nsew")
        bt = ttk.Frame(f)
        bt.grid(row=1, column=0, sticky="w", pady=10)
        ttk.Button(bt, text="Cancel selected reservation", command=self.do_cancel).pack(side="left", padx=(0, 8))
        ttk.Button(bt, text="Check-out selected guest", command=self.do_checkout).pack(side="left")
        self.manage_out = tk.Text(f, width=50, height=14, font=("Consolas", 10), state="disabled", bg="white")
        self.manage_out.grid(row=0, column=2, rowspan=2, padx=18, sticky="n")
        f.columnconfigure(0, weight=1)

    def refresh_manage(self):
        self.res_tree.delete(*self.res_tree.get_children())
        self.res_rows = {}
        for r in sorted(self.hotel.reservations, key=lambda x: (x.room, x.check_in)):
            iid = self.res_tree.insert("", "end", values=(
                r.room, r.guest, f"{r.check_in:%d/%m/%Y}", f"{r.check_out:%d/%m/%Y}", r.nights))
            self.res_rows[iid] = r

    def _selected(self):
        sel = self.res_tree.selection()
        if not sel:
            raise HotelError("Select a reservation in the list first.")
        return self.res_rows[sel[0]]

    def do_cancel(self):
        try:
            res = self._selected()
            if not messagebox.askyesno("Confirm", f"Cancel the reservation of {res.guest} in room {res.room}?"):
                return
            self.hotel.cancel(res)
        except HotelError as e:
            return self.error(e)
        self._show(self.manage_out, f"Reservation cancelled.\nRoom {res.room} updated.")
        self.say(f"Reservation of {res.guest} cancelled. Saved.")
        self.refresh_all()

    def do_checkout(self):
        try:
            res = self._selected()
            bill = self.hotel.checkout(res.room)
        except HotelError as e:
            return self.error(e)
        self._show(self.manage_out, self.bill_text(bill) + "\n\nCheck-out complete. Payment received.")
        self.say(f"Room {bill.room} checked out. Rs {bill.total} received. Saved.")
        self.refresh_all()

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
        self.search_out = tk.Text(f, width=80, height=14, font=("Consolas", 10), state="disabled", bg="white")
        self.search_out.pack(anchor="w", pady=8)

    def do_search(self):
        try:
            hits = self.hotel.search(self.search_var.get())
        except HotelError as e:
            return self.error(e)
        if hits:
            txt = "\n".join(f"Room {r.room}  {r.guest} ({TYPE_NAMES[self.hotel.room_type(r.room)]}) "
                            f"{r.check_in:%d/%m/%Y}, {r.nights} night(s)" for r in hits)
        else:
            txt = "No guest found with that name."
        self._show(self.search_out, txt)
        self.say(f"{len(hits)} match(es).")

    def _build_calendar(self):
        f = ttk.Frame(self.tabs, padding=12)
        self.tabs.add(f, text="Calendar")
        top = ttk.Frame(f)
        top.pack(fill="x")
        ttk.Button(top, text="< Week", command=lambda: self.shift_cal(-7)).pack(side="left")
        ttk.Button(top, text="Week >", command=lambda: self.shift_cal(7)).pack(side="left", padx=6)
        ttk.Button(top, text="Today", command=lambda: self.shift_cal(0)).pack(side="left")
        self.cal_label = tk.StringVar()
        ttk.Label(top, textvariable=self.cal_label, font=("Segoe UI", 11, "bold")).pack(side="left", padx=16)
        self.cal_canvas = tk.Canvas(f, bg="white", height=520, highlightthickness=0)
        self.cal_canvas.pack(fill="both", expand=True, pady=8)

    def shift_cal(self, days):
        if days == 0:
            self.cal_start = self.hotel.today
        else:
            self.cal_start = max(self.cal_start + timedelta(days=days), date(2000, 1, 1))
        self.refresh_calendar()

    def refresh_calendar(self):
        c = self.cal_canvas
        c.delete("all")
        end = self.cal_start + timedelta(days=CAL_DAYS - 1)
        self.cal_label.set(f"{self.cal_start:%d/%m/%Y} - {end:%d/%m/%Y}")
        grid = self.hotel.calendar(self.cal_start)
        cw, ch, left, top = 26, 22, 56, 28
        for d in range(CAL_DAYS):
            day = self.cal_start + timedelta(days=d)
            colour = RED if day == self.hotel.today else "#333"
            c.create_text(left + d * cw + cw // 2, 14, text=f"{day.day:02d}", fill=colour, font=("Segoe UI", 8, "bold"))
        for i in range(NUM_ROOMS):
            number = ROOM_BASE + i
            y = top + i * ch
            c.create_text(28, y + ch // 2, text=str(number), font=("Segoe UI", 9, "bold"))
            for d in range(CAL_DAYS):
                x = left + d * cw
                busy = grid[number][d]
                c.create_rectangle(x, y, x + cw - 1, y + ch - 1, outline="white",
                                   fill=RED if busy else GREEN)
        for r in self.hotel.reservations:
            offset = (r.check_in - self.cal_start).days
            if 0 <= offset < CAL_DAYS:
                x = left + offset * cw
                y = top + (r.room - ROOM_BASE) * ch
                c.create_text(x + cw // 2, y + ch // 2, text=r.guest[0], fill="white", font=("Segoe UI", 9, "bold"))

    def _build_report(self):
        f = ttk.Frame(self.tabs, padding=24)
        self.tabs.add(f, text="Report")
        self.rep_vars = {}
        labels = [("occupied", "Occupied rooms"), ("vacant", "Vacant rooms"),
                  ("reserved", "Rooms reserved later"), ("percent", "Occupancy rate"),
                  ("checkouts", "Completed check-outs"), ("revenue", "Revenue collected")]
        for i, (k, text) in enumerate(labels):
            ttk.Label(f, text=text + ":", font=("Segoe UI", 12)).grid(row=i, column=0, sticky="w", pady=6)
            v = tk.StringVar()
            self.rep_vars[k] = v
            tk.Label(f, textvariable=v, bg=BG, fg=NAVY, font=("Segoe UI", 14, "bold")).grid(
                row=i, column=1, sticky="w", padx=24)
        self.occ_bar = ttk.Progressbar(f, length=360, maximum=100)
        self.occ_bar.grid(row=len(labels), column=0, columnspan=2, sticky="w", pady=16)
        bt = ttk.Frame(f)
        bt.grid(row=len(labels) + 1, column=0, columnspan=2, sticky="w")
        ttk.Button(bt, text="Write daily report file", command=self.do_daily).pack(side="left", padx=(0, 8))
        ttk.Button(bt, text="Change password", command=self.do_password).pack(side="left")

    def refresh_report(self):
        r = self.hotel.report()
        self.rep_vars["occupied"].set(f"{r['occupied']} of {NUM_ROOMS}")
        self.rep_vars["vacant"].set(str(r["vacant"]))
        self.rep_vars["reserved"].set(str(r["reserved"]))
        self.rep_vars["percent"].set(f"{r['percent']} %")
        self.rep_vars["checkouts"].set(str(r["checkouts"]))
        self.rep_vars["revenue"].set(f"Rs {r['revenue']}")
        self.occ_bar["value"] = r["percent"]

    def do_daily(self):
        try:
            path = self.hotel.write_daily_report(ROOT)
        except OSError as e:
            return self.error(HotelError("Could not write the report file: " + str(e)))
        self.say("Daily report written to " + path)
        messagebox.showinfo("Daily report", "Report written to:\n" + path)

    def do_password(self):
        old = simpledialog.askstring("Change password", "Current password:", show="*", parent=self)
        if old is None:
            return
        new = simpledialog.askstring("Change password", "New password (max 12):", show="*", parent=self)
        if new is None:
            return
        again = simpledialog.askstring("Change password", "Repeat new password:", show="*", parent=self)
        if again is None:
            return
        try:
            self.hotel.change_password(old, new, again)
        except HotelError as e:
            return self.error(e)
        self.say("Operator password changed and saved.")

    def refresh_all(self):
        self.refresh_rooms()
        self.refresh_manage()
        self.refresh_report()
        self.refresh_calendar()
        self.refresh_free()

    def run_dos_version(self):
        exe = os.path.join(ROOT, "bin", "HOTEL_UI.EXE")
        dosbox = shutil.which("dosbox") or shutil.which("dosbox-x")
        if not dosbox:
            return messagebox.showinfo(
                "DOSBox not found",
                "Install DOSBox (https://www.dosbox.com) and make sure it is on your PATH.")
        if not os.path.exists(exe):
            return messagebox.showerror("Missing file", f"Not found:\n{exe}")
        subprocess.Popen([dosbox, exe, "-exit"], cwd=ROOT)


if __name__ == "__main__":
    app = HotelApp()
    app.withdraw()
    if app.ask_password():
        app.deiconify()
        app.mainloop()
    else:
        app.destroy()
