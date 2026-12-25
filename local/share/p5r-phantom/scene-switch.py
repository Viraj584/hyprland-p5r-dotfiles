#!/usr/bin/env python3
"""Switch live mpvpaper scene or pause/resume via mpvpaper IPC socket (zero stutter)."""
import json
import os
import socket
import subprocess
import sys
from pathlib import Path

STATE = Path.home() / ".local/state/noctalia/mpvpaper"
SOCK = STATE / "ipc-eDP-1.sock"
ASSIGN = STATE / "assignments.json"


def send_ipc(payload: dict) -> bool:
    if not SOCK.exists():
        return False
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.settimeout(0.8)
            s.connect(str(SOCK))
            s.sendall((json.dumps(payload) + "\n").encode())
            return True
    except OSError:
        return False


def main():
    if len(sys.argv) < 2:
        sys.exit(0)
    arg = sys.argv[1]
    if arg == "--pause":
        send_ipc({"command": ["set_property", "pause", True]})
        return
    if arg == "--resume":
        send_ipc({"command": ["set_property", "pause", False]})
        return

    video = str(Path(arg).resolve())
    if not Path(video).is_file():
        return

    # Persist assignment for Noctalia mpvpaper plugin
    if ASSIGN.parent.exists():
        data = json.loads(ASSIGN.read_text()) if ASSIGN.exists() else {}
        for k in ("assignments", "lastAssignments"):
            m = data.setdefault(k, {})
            m.pop("*", None)
            m["eDP-1"] = video
        ASSIGN.write_text(json.dumps(data) + "\n")

    # Hot-swap video in running mpvpaper via IPC without restarting process
    if not send_ipc({"command": ["loadfile", video, "replace"]}):
        # Fallback: restart mpvpaper directly with VA-API options
        subprocess.run(["pkill", "-x", "mpvpaper"], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        subprocess.Popen([
            "mpvpaper", "-o",
            f"loop no-audio hwdec=vaapi vd-lavc-threads=1 cache=no scale=spline36 cscale=spline36 dscale=mitchell input-ipc-server={SOCK}",
            "eDP-1", video
        ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    main()
