-- Auto-start config
-- if you dont use UWSM add your auto start programs here, otherwise use XDG autostart https://wiki.archlinux.org/title/XDG_Autostart

hl.on("hyprland.start", function ()
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd("noctalia")
    hl.exec_cmd("/home/chivda/.local/share/desktop-active/hud-fix.sh")  -- realign HUD desktop clock
    hl.exec_cmd("python3 /home/chivda/.local/share/edgerunners/power-mode.py")  -- battery saver
    hl.exec_cmd("xhost +SI:localuser:root")
end)
