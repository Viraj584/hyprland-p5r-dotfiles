#!/usr/bin/python
"""HIDEOUT — Persona 5 Royal on-demand command deck with in-game Calendar & Time-of-Day (SUPER+H)."""
from datetime import datetime, timedelta
from pathlib import Path
import glob
import subprocess
import sys

import gi
gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
from gi.repository import Gdk, Gio, GLib, Gtk
try:
    gi.require_version("GioUnix", "2.0")
    from gi.repository import GioUnix
    DesktopAppInfo = GioUnix.DesktopAppInfo
except (ValueError, ImportError):
    DesktopAppInfo = Gio.DesktopAppInfo

ASSETS = Path(__file__).resolve().parent
UWSM = ["uwsm", "app", "--"]
NOCT = ["noctalia", "msg"]

ACTIONS = (
    ("Applications", "apps", NOCT + ["panel-open", "launcher"]),
    ("Files", "folders", UWSM + ["dolphin"]),
    ("Browser", "world", UWSM + ["zen-browser", "--new-tab", (ASSETS / "home.html").as_uri()]),
    ("Terminal", "terminal-2", UWSM + ["kitty"]),
    ("Control Center", "adjustments-horizontal", NOCT + ["panel-open", "control-center"]),
    ("System readout", "device-desktop-analytics", UWSM + [
        "kitty", "--hold", "--title", "Persona 5 Royal · Status", "-o", "background_opacity=0.92",
        "fastfetch", "--config", str(ASSETS / "system.jsonc")]),
    ("Controls / Keymap", "apps", ["python3", str(ASSETS / "keybinds.py")]),
    ("Session", "power", NOCT + ["panel-open", "session"]),
)

PINNED = ["zen.desktop", "kitty.desktop", "org.kde.dolphin.desktop", "org.vinegarhq.Sober.desktop",
          "antigravity.desktop", "com.anthropic.Claude.desktop", "steam.desktop",
          "com.heroicgameslauncher.hgl.desktop", "btop.desktop", "org.gnome.TextEditor.desktop",
          "org.qbittorrent.qBittorrent.desktop", "localsend.desktop", "mpv.desktop"]

TOGGLES = (
    ("WIFI", NOCT + ["wifi-toggle"]),
    ("BT", NOCT + ["bluetooth-toggle"]),
    ("DND", NOCT + ["notification-dnd-toggle"]),
    ("AWAKE", NOCT + ["caffeine-toggle"]),
    ("MOTION", ["python3", str(ASSETS / "motion.py")]),
    ("WALLS", NOCT + ["panel-open", "noctalia/mpvpaper:picker"]),
)


def p5_period(now: datetime) -> str:
    mins = now.hour * 60 + now.minute
    if 300 <= mins < 480:
        return "EARLY MORNING"
    if 480 <= mins < 720:
        return "MORNING"
    if 720 <= mins < 810:
        return "LUNCHTIME"
    if 810 <= mins < 930:
        return "AFTERNOON"
    if 930 <= mins < 1080:
        return "AFTER SCHOOL"
    if 1080 <= mins < 1320:
        return "EVENING"
    return "LATE NIGHT"


class Telemetry:
    def __init__(self):
        self._cpu = self._cpu_sample()

    @staticmethod
    def _cpu_sample():
        with open("/proc/stat") as f:
            v = [int(x) for x in f.readline().split()[1:]]
        idle = v[3] + v[4]
        return idle, sum(v)

    def cpu(self):
        idle, total = self._cpu_sample()
        pi, pt = self._cpu
        self._cpu = (idle, total)
        return 0.0 if total == pt else 1 - (idle - pi) / (total - pt)

    @staticmethod
    def mem():
        info = {}
        with open("/proc/meminfo") as f:
            for line in f:
                k, v = line.split(":")
                info[k] = int(v.split()[0])
        used = info["MemTotal"] - info["MemAvailable"]
        return used / info["MemTotal"], used / 1048576, info["MemTotal"] / 1048576

    @staticmethod
    def temp():
        for hw in glob.glob("/sys/class/hwmon/hwmon*"):
            try:
                if Path(hw, "name").read_text().strip() == "coretemp":
                    return int(Path(hw, "temp1_input").read_text()) / 1000
            except OSError:
                continue
        try:
            return int(Path("/sys/class/thermal/thermal_zone0/temp").read_text()) / 1000
        except OSError:
            return None

    @staticmethod
    def battery():
        for bat in glob.glob("/sys/class/power_supply/BAT*"):
            try:
                cap = int(Path(bat, "capacity").read_text())
                status = Path(bat, "status").read_text().strip()
                return cap, status
            except OSError:
                continue
        return None, None

    @staticmethod
    def uptime():
        secs = int(float(Path("/proc/uptime").read_text().split()[0]))
        h, m = divmod(secs // 60, 60)
        return f"{h}h {m:02d}m"


def meter(name):
    box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=3, css_classes=["meter"])
    head = Gtk.Box()
    head.append(Gtk.Label(label=name, xalign=0, hexpand=True, css_classes=["meter-name"]))
    value = Gtk.Label(label="--", xalign=1, css_classes=["meter-value"])
    head.append(value)
    bar = Gtk.LevelBar(min_value=0, max_value=1, css_classes=["meter-bar"])
    bar.set_size_request(-1, 7)
    box.append(head)
    box.append(bar)
    return box, value, bar


def spawn(command, status, window):
    try:
        subprocess.Popen(command, start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError as error:
        status.set_text(str(error))
        status.set_visible(True)
        return False
    window.close()
    return True


def activate(app):
    if window := app.get_active_window():
        window.close()
        return
    css = Gtk.CssProvider()
    css.load_from_path(str(ASSETS / "menu.css"))
    Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), css,
                                              Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 250)
    window = Gtk.ApplicationWindow(application=app, title="Hideout", decorated=False)
    window.set_default_size(1180, 680)

    overlay = Gtk.Overlay()
    window.set_child(overlay)
    overlay.set_child(Gtk.Box(halign=Gtk.Align.FILL, valign=Gtk.Align.FILL, css_classes=["city"]))
    overlay.add_overlay(Gtk.Box(halign=Gtk.Align.FILL, valign=Gtk.Align.FILL, css_classes=["scrim"]))

    root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, css_classes=["deck"])
    root.set_margin_start(26)
    root.set_margin_end(26)
    root.set_margin_top(20)
    root.set_margin_bottom(18)
    overlay.add_overlay(root)

    status = Gtk.Label(xalign=0, wrap=True, visible=False, css_classes=["status"])

    # ---- header with live P5R Time-of-Day & Calendar strip
    header = Gtk.Box(spacing=14)
    mark = Gtk.Image.new_from_file(str(ASSETS / "chip.svg"))
    mark.set_pixel_size(42)
    header.append(mark)
    titles = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
    titles.append(Gtk.Label(label="HIDEOUT", xalign=0, css_classes=["title"]))
    titles.append(Gtk.Label(label="★  PHANTOM THIEVES  ·  TAKE YOUR HEART", xalign=0, css_classes=["subtitle"]))
    header.append(titles)

    # 7-day in-game P5R calendar ribbon in the header center
    header.append(Gtk.Box(hexpand=True))
    cal_strip = Gtk.Box(spacing=6, valign=Gtk.Align.CENTER, css_classes=["cal-strip"])
    today = datetime.now().date()
    for offset in range(-2, 5):
        d = today + timedelta(days=offset)
        cell = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0,
                       css_classes=["cal-day"] + (["today"] if offset == 0 else []))
        cell.append(Gtk.Label(label=d.strftime("%a").upper(), css_classes=["cal-dow"]))
        cell.append(Gtk.Label(label=d.strftime("%d"), css_classes=["cal-num"]))
        cal_strip.append(cell)
    header.append(cal_strip)
    header.append(Gtk.Box(hexpand=True))

    period = Gtk.Label(xalign=1, halign=Gtk.Align.END, css_classes=["period-badge"])
    clock = Gtk.Label(xalign=1, css_classes=["clock"])
    date = Gtk.Label(xalign=1, css_classes=["date"])
    clockbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
    clockbox.append(period)
    clockbox.append(clock)
    clockbox.append(date)
    header.append(clockbox)
    close = Gtk.Button(icon_name="window-close-symbolic", tooltip_text="Close (Esc)",
                       valign=Gtk.Align.START, css_classes=["dismiss"])
    close.connect("clicked", lambda *_: window.close())
    header.append(close)
    root.append(header)
    root.append(Gtk.Box(css_classes=["rule"]))

    body = Gtk.Box(spacing=18, vexpand=True)
    root.append(body)

    # ---- left: telemetry
    left = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, css_classes=["card"])
    left.set_size_request(270, -1)
    left.append(Gtk.Label(label="★ STATUS", xalign=0, css_classes=["section"]))
    cpu_box, cpu_val, cpu_bar = meter("CPU LOAD")
    mem_box, mem_val, mem_bar = meter("MEMORY")
    tmp_box, tmp_val, tmp_bar = meter("CORE TEMP")
    bat_box, bat_val, bat_bar = meter("BATTERY")
    for b in (cpu_box, mem_box, tmp_box, bat_box):
        left.append(b)
    left.append(Gtk.Box(vexpand=True))
    up = Gtk.Label(xalign=0, css_classes=["readout"])
    left.append(up)
    body.append(left)

    tele = Telemetry()

    def refresh():
        now = datetime.now()
        period.set_text(p5_period(now))
        clock.set_text(now.strftime("%H:%M:%S"))
        date.set_text(now.strftime("%m/%d  %a  ·  %Y").upper())
        c = tele.cpu()
        cpu_val.set_text(f"{c * 100:4.0f}%")
        cpu_bar.set_value(c)
        frac, used, total = tele.mem()
        mem_val.set_text(f"{used:.1f}/{total:.0f}G")
        mem_bar.set_value(frac)
        t = tele.temp()
        tmp_val.set_text(f"{t:.0f}°C" if t is not None else "n/a")
        tmp_bar.set_value(min(1, (t or 0) / 100))
        for w, hot in ((tmp_box, (t or 0) > 80), (cpu_box, c > .85), (mem_box, frac > .85)):
            (w.add_css_class if hot else w.remove_css_class)("hot")
        cap, st = tele.battery()
        bat_val.set_text(f"{cap}% {('▲' if st == 'Charging' else '▼' if st == 'Discharging' else '■')}" if cap is not None else "AC")
        bat_bar.set_value((cap or 100) / 100)
        (bat_box.add_css_class if (cap or 100) < 20 else bat_box.remove_css_class)("hot")
        up.set_text(f"UPTIME  {tele.uptime()}")
        return True

    refresh()
    GLib.timeout_add(1000, refresh)

    # ---- centre: pinned app grid
    centre = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10, hexpand=True, css_classes=["card"])
    centre.append(Gtk.Label(label="★ CONFIDANTS — PINNED APPS", xalign=0, css_classes=["section"]))
    grid = Gtk.FlowBox(selection_mode=Gtk.SelectionMode.NONE, max_children_per_line=4,
                       min_children_per_line=3, column_spacing=10, row_spacing=10, homogeneous=True)
    for desktop_id in PINNED:
        info = DesktopAppInfo.new(desktop_id)
        if info is None:
            continue
        tile = Gtk.Button(css_classes=["tile"], tooltip_text=info.get_description() or info.get_name())
        inner = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        icon = Gtk.Image.new_from_gicon(info.get_icon()) if info.get_icon() else Gtk.Image.new_from_icon_name("application-x-executable")
        icon.set_pixel_size(42)
        inner.append(icon)
        inner.append(Gtk.Label(label=info.get_name(), ellipsize=3, max_width_chars=14, css_classes=["tile-label"]))
        tile.set_child(inner)
        tile.connect("clicked", lambda _b, d=desktop_id: spawn(UWSM + [d], status, window))
        grid.append(tile)
    centre.append(grid)
    body.append(centre)

    # ---- right: commands
    right = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=5, css_classes=["card"])
    right.set_size_request(300, -1)
    right.append(Gtk.Label(label="★ COMMANDS", xalign=0, css_classes=["section"]))
    choices = []
    for number, (name, icon, command) in enumerate(ACTIONS, start=1):
        button = Gtk.Button(css_classes=["choice"])
        button.set_size_request(280, 40)
        row = Gtk.Box(spacing=13)
        file = Gio.File.new_for_path(str(ASSETS / "icons" / f"{icon}-symbolic.svg"))
        glyph = Gtk.Image.new_from_gicon(Gio.FileIcon.new(file))
        glyph.set_pixel_size(20)
        row.append(glyph)
        row.append(Gtk.Label(label=name, xalign=0, hexpand=True))
        row.append(Gtk.Label(label=str(number), css_classes=["shortcut"]))
        button.update_property([Gtk.AccessibleProperty.LABEL], [name])
        button.set_tooltip_text(f"{name} ({number})")
        button.set_child(row)
        button.connect("clicked", lambda _b, c=command: spawn(c, status, window))
        right.append(button)
        choices.append(button)
    right.append(status)
    body.append(right)

    # ---- footer: toggles
    footer = Gtk.Box(spacing=8, css_classes=["footer"])
    for label, command in TOGGLES:
        b = Gtk.Button(label=label, css_classes=["toggle"])
        b.connect("clicked", lambda _b, c=command: subprocess.Popen(c, start_new_session=True,
                                                                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
        footer.append(b)
    footer.append(Gtk.Box(hexpand=True))
    footer.append(Gtk.Label(label="1–8 ACT  ·  ↑↓ SELECT  ·  ESC RETREAT", css_classes=["hint"]))
    root.append(footer)

    keys = Gtk.EventControllerKey()

    def on_key(_c, key, _code, mods):
        if key == Gdk.KEY_Escape:
            window.close()
            return True
        if mods & (Gdk.ModifierType.ALT_MASK | Gdk.ModifierType.CONTROL_MASK | Gdk.ModifierType.SUPER_MASK):
            return False
        if Gdk.KEY_1 <= key < Gdk.KEY_1 + len(choices):
            choices[key - Gdk.KEY_1].emit("clicked")
            return True
        if key in (Gdk.KEY_Up, Gdk.KEY_Down):
            focus = window.get_focus()
            pos = choices.index(focus) if focus in choices else -1
            choices[(pos + (1 if key == Gdk.KEY_Down else -1)) % len(choices)].grab_focus()
            return True
        return False

    keys.connect("key-pressed", on_key)
    window.add_controller(keys)
    window.present()
    choices[0].grab_focus()


if __name__ == "__main__":
    app = Gtk.Application(application_id="local.p5rphantom.Hideout")
    app.connect("activate", activate)
    sys.exit(app.run(sys.argv))
