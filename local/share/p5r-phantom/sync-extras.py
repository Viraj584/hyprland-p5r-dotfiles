#!/usr/bin/env python3
"""Sync Persona 5 Royal Phantom Edition extras: Cursor, btop, Qt6ct, KDE/Dolphin colors, Noctalia OSD/DND & Greeter."""
import os
import re
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
CFG = HOME / ".config"


def patch_ini_key(path: Path, key: str, value: str, section: str | None = None):
    if not path.exists():
        return
    text = path.read_text()
    if section is None:
        pat = rf"(?m)^{re.escape(key)}\s*=.*$"
        if re.search(pat, text):
            text = re.sub(pat, f"{key}={value}", text, count=1)
        else:
            text = text.rstrip() + f"\n{key}={value}\n"
    else:
        sec_pat = rf"(?ms)(^\[{re.escape(section)}\]\n)(.*?)(?=^\[|\Z)"
        m = re.search(sec_pat, text)
        if m:
            body = m[2]
            kpat = rf"(?m)^{re.escape(key)}\s*=.*$"
            if re.search(kpat, body):
                body = re.sub(kpat, f"{key}={value}", body, count=1)
            else:
                body = body.rstrip() + f"\n{key}={value}\n"
            text = text[:m.start(2)] + body + text[m.end(2):]
        else:
            text = text.rstrip() + f"\n\n[{section}]\n{key}={value}\n"
    path.write_text(text)


def apply_mode(phantom: bool):
    # 1. Cursor theme (Hyprland + GTK + GSettings + KDE)
    cursor = "P5R-Phantom-Cursor" if phantom else "Bibata-Modern-Ice"
    csize = "32" if phantom else "24"
    subprocess.run(["hyprctl", "setcursor", cursor, csize], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", cursor], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for gtk_dir in ("gtk-3.0", "gtk-4.0"):
        patch_ini_key(CFG / gtk_dir / "settings.ini", "gtk-cursor-theme-name", cursor)
        patch_ini_key(CFG / gtk_dir / "settings.ini", "gtk-cursor-theme-size", csize)
    patch_ini_key(CFG / "kcminputrc", "cursorTheme", cursor, "Mouse")

    # 2. btop theme
    btop = CFG / "btop/btop.conf"
    if btop.exists():
        t = btop.read_text()
        target = '"p5r-phantom"' if phantom else '"noctalia"'
        t = re.sub(r'(?m)^color_theme\s*=.*$', f'color_theme = {target}', t, count=1)
        btop.write_text(t)

    # 3. Qt6ct color scheme (Dolphin / Ark / Qt6 apps)
    qt6 = CFG / "qt6ct/qt6ct.conf"
    scheme = "/home/$USER/.config/qt6ct/colors/p5r-phantom.conf" if phantom else "/home/$USER/.config/qt6ct/colors/noctalia.conf"
    patch_ini_key(qt6, "color_scheme_path", scheme, "Appearance")

    # 4. KDE / Dolphin kdeglobals palette sync
    kde = CFG / "kdeglobals"
    if phantom and kde.exists():
        updates = {
            "Colors:View": {
                "BackgroundNormal": "8,8,10",
                "BackgroundAlternate": "18,15,21",
                "ForegroundNormal": "250,250,250",
                "ForegroundInactive": "165,152,162",
                "ForegroundActive": "247,201,72",
                "ForegroundLink": "230,0,92",
                "DecorationFocus": "230,0,18",
                "DecorationHover": "247,201,72",
            },
            "Colors:Window": {
                "BackgroundNormal": "12,10,15",
                "BackgroundAlternate": "20,17,23",
                "ForegroundNormal": "250,250,250",
                "DecorationFocus": "230,0,18",
                "DecorationHover": "230,0,92",
            },
            "Colors:Selection": {
                "BackgroundNormal": "230,0,18",
                "BackgroundAlternate": "184,0,28",
                "ForegroundNormal": "250,250,250",
                "ForegroundActive": "247,201,72",
                "DecorationFocus": "247,201,72",
                "DecorationHover": "250,250,250",
            },
            "Colors:Header": {
                "BackgroundNormal": "8,8,10",
                "BackgroundAlternate": "16,13,19",
                "ForegroundNormal": "250,250,250",
            },
            "Colors:Button": {
                "BackgroundNormal": "20,17,23",
                "ForegroundNormal": "250,250,250",
                "DecorationFocus": "230,0,18",
                "DecorationHover": "247,201,72",
            },
            "General": {
                "AccentColor": "230,0,18",
                "ColorScheme": "P5RPhantom",
            },
        }
        for sec, kv in updates.items():
            for k, v in kv.items():
                patch_ini_key(kde, k, v, sec)

    # 5. Noctalia OSD / DND (avoid duplicate OSD/toast when p5r-phantom-shell handles them)
    if phantom:
        subprocess.run(["noctalia", "msg", "osd-disable"], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        subprocess.run(["noctalia", "msg", "notification-dnd-set", "on"], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        subprocess.run(["noctalia", "msg", "osd-enable"], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        subprocess.run(["noctalia", "msg", "notification-dnd-set", "off"], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "on"
    apply_mode(mode != "off")
