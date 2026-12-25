#!/bin/sh
# Launch Persona 5 Royal PHANTOM native Wayland shell & hide Noctalia's rectangular default bar
# so PhantomBar (rotatable Top/Left/Right non-rectangular P5R bar) owns the edge cleanly.

systemctl --user stop p5r-eyes.service >/dev/null 2>&1 || true
pkill -x p5r-eyes >/dev/null 2>&1 || true
systemctl --user stop p3r-shell.service >/dev/null 2>&1 || true
pkill -x p3r-shell >/dev/null 2>&1 || true
systemctl --user stop p5r-phantom-shell.service >/dev/null 2>&1 || true
pkill -x p5r-phantom-shell >/dev/null 2>&1 || true

for i in $(seq 1 40); do
    noctalia msg status >/dev/null 2>&1 && break
    sleep 0.4
done

noctalia msg config-reload >/dev/null 2>&1 || true
noctalia msg desktop-widgets-hide >/dev/null 2>&1 || true
noctalia msg bar-hide >/dev/null 2>&1 || true
python3 /home/chivda/.local/share/p5r-phantom/sync-extras.py on >/dev/null 2>&1 || true

systemd-run --user --unit=p5r-phantom-shell \
    --setenv=QT_QPA_PLATFORM=wayland \
    --setenv=QSG_RENDER_LOOP=threaded \
    /home/chivda/.local/share/p5r-phantom/p5r-shell/p5r-phantom-shell >/dev/null 2>&1 || true
