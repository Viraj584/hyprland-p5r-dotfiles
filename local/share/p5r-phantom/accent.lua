-- Persona 5 Royal • PHANTOM EDITION (New Profile)
-- Tuned for i7-10850H + Intel UHD CometLake-H iGPU + NVIDIA Quadro T1000 hybrid laptop:
-- Crisp cel-shaded comic borders, P5R whip/slash/slide/tab animations, new Phantom shortcuts, zero blur lag.

local crimson = "rgb(e60012)"
local magenta = "rgb(e6005c)"
local white   = "rgb(fafafa)"
local gold    = "rgb(f7c948)"
local ink     = "rgb(08080a)"
local slate   = "rgb(3d323a)"
local p5ctl   = "/home/chivda/.local/share/p5r-phantom/p5r-ctl"

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 3,
        col = {
            active_border = { colors = { crimson, white, gold, magenta }, angle = -14 },
            inactive_border = slate,
        },
    },
    group = {
        drag_into_group = 1,
        merge_groups_on_drag = true,
        merge_groups_on_groupbar = true,
        col = {
            border_active = crimson,
            border_inactive = slate,
            border_locked_active = gold,
            border_locked_inactive = slate,
        },
        groupbar = {
            enabled = true,
            render_titles = true,
            font_family = "Open Sans",
            font_size = 12,
            font_weight_active = "bold",
            height = 26,
            gradients = true,
            indicator_height = 4,
            gaps_in = 3,
            gaps_out = 3,
            text_color = white,
            text_color_inactive = white,
            text_color_locked_active = ink,
            text_color_locked_inactive = white,
            col = {
                active = crimson,
                inactive = ink,
                locked_active = gold,
                locked_inactive = slate,
            },
        },
    },
    decoration = {
        rounding = 0,
        -- Solid cel-shaded P5R aesthetic = zero heavy blur overhead on Intel UHD
        active_opacity = 1.0,
        inactive_opacity = 0.96,
        fullscreen_opacity = 1.0,
        dim_inactive = true,
        dim_strength = 0.08,
        blur = { enabled = false },
        shadow = {
            enabled = true,
            range = 10,
            render_power = 3,
            offset = { 4, 4 },
            color = "rgba(e6001288)",
            color_inactive = "rgba(08080a77)",
        },
    },
    misc = {
        col = { splash = crimson },
    },
})

-- Authentic Persona 5 Royal whip-slash overshoot curves
hl.curve("p5Slash", { type = "bezier", points = { {0.10, 1.00}, {0.20, 1.14} } })
hl.curve("p5Whip",  { type = "bezier", points = { {0.06, 0.96}, {0.16, 1.10} } })
hl.curve("p5Snap",  { type = "bezier", points = { {0.05, 0.90}, {0.10, 1.00} } })

-- Borderangle disabled to save iGPU wattage on laptop
hl.animation({ leaf = "borderangle", enabled = false })
-- Dramatic P5R slide & slash window open / close / move / tab animations
hl.animation({ leaf = "windowsIn",   enabled = true, speed = 2.9, bezier = "p5Slash", style = "slide bottom" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 2.2, bezier = "p5Snap",  style = "slide top" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "p5Whip" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 2.6, bezier = "p5Whip",  style = "slidefade 18%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.4, bezier = "p5Slash", style = "slidefadevert -22%" })
hl.animation({ leaf = "layersIn",    enabled = true, speed = 2.0, bezier = "p5Slash", style = "slide left" })
hl.animation({ leaf = "layersOut",   enabled = true, speed = 1.7, bezier = "p5Snap",  style = "slide right" })

-- Zero blur / compositor overhead on native p5r-phantom-shell & Noctalia layers
hl.layer_rule({ name = "p5r-phantom-fast-bar",     match = { namespace = "^p5r-phantom-.*" }, no_anim = true, blur = false })
hl.layer_rule({ name = "p5r-phantom-fast-noctalia", match = { namespace = "^noctalia.*" }, blur = false })

-- Keep reading, dev, browser & video windows 100% opaque (maximum Intel UHD efficiency)
local opaque = "1.0 override 1.0 override 1.0 override"
hl.window_rule({
    name = "p5r-phantom-opaque-apps",
    match = { class = [[(?i)^(zen|zen-browser|app\.zen_browser\.zen|firefox|org\.mozilla\.firefox|chromium|google-chrome|org\.gnome\.TextEditor|gnome-text-editor|org\.kde\.(kate|kwrite|dolphin)|dolphin|code|codium|kitty|alacritty)$]] },
    opacity = opaque,
    opaque = true,
    no_blur = true,
})
hl.window_rule({
    name = "p5r-phantom-pip",
    match = { title = [[(?i)^picture[- ]in[- ]picture$]] },
    opacity = opaque,
    opaque = true,
    no_blur = true,
})
hl.window_rule({
    name = "p5r-phantom-dialogs",
    match = { class = "^local\\.p5rphantom\\.(Hideout|Keybinds)$" },
    float = true,
    center = true,
    size = "1180 680",
    opacity = opaque,
})

-- ═══════════════ NEW PERSONA 5 ROYAL PHANTOM SHORTCUTS ═══════════════
-- Unbind default Noctalia binds cleanly so there are ZERO duplicate launchers, popups, or overlaps!
hl.unbind("SUPER + Space")
hl.unbind("SUPER + Tab")
hl.unbind("SUPER + ALT + C")
hl.unbind("SUPER + X")
hl.unbind("SUPER + F1")
hl.unbind("XF86AudioRaiseVolume")
hl.unbind("XF86AudioLowerVolume")
hl.unbind("XF86AudioMute")
hl.unbind("XF86MonBrightnessUp")
hl.unbind("XF86MonBrightnessDown")

-- Flip rotatable bar between Top Horizontal <-> Left Vertical <-> Right Vertical
hl.bind("SUPER + B",           hl.dsp.exec_cmd(p5ctl .. " bar-flip"))
-- Open / Close Persona 5 Royal Full-Screen Interactive Calendar + Deadline Editor
hl.bind("SUPER + K",           hl.dsp.exec_cmd(p5ctl .. " calendar"))
-- Open Leblanc / Confidant Quick Control Center (Wi-Fi, BT, Brightness, Power, Metaverse Shaders)
hl.bind("SUPER + X",           hl.dsp.exec_cmd(p5ctl .. " control"))
-- Open Showtime / Take Your Heart Power, Logout, Suspend & Restart Wheel
hl.bind("SUPER + ALT + C",     hl.dsp.exec_cmd(p5ctl .. " power"))
-- Meta-Nav Quick Launcher & Palace Window Switcher (single clean bind, no Noctalia overlap)
hl.bind("SUPER + Space",       hl.dsp.exec_cmd(p5ctl .. " launcher"))
hl.bind("SUPER + Tab",         hl.dsp.exec_cmd(p5ctl .. " switcher"))
-- Cycle Live Wallpapers (Pin 2 Lovers HD -> Panther Art -> Metaverse Red Moon)
hl.bind("SUPER + M",           hl.dsp.exec_cmd(p5ctl .. " scene-next"))
-- Stealth / Max Performance Mode (instantly pauses live wallpaper & idle loops)
hl.bind("SUPER + SHIFT + P",   hl.dsp.exec_cmd(p5ctl .. " stealth"))
-- Toggle P5R UI Sound Effects
hl.bind("SUPER + SHIFT + M",   hl.dsp.exec_cmd(p5ctl .. " sfx-toggle"))
-- Show / Hide Desktop Calendar & Clock HUD anytime
hl.bind("SUPER + SHIFT + H",   hl.dsp.exec_cmd(p5ctl .. " hud-toggle"))
-- Open / Close Persona 5 Royal Controls & Keybinds Reference Overlay (also Top Bar KEYS)
hl.bind("SUPER + F1",          hl.dsp.exec_cmd(p5ctl .. " keybinds"))
-- Launch Phantom Forge Custom IDE (native Wayland borderless app)
hl.bind("SUPER + I",           hl.dsp.exec_cmd("/home/chivda/.local/bin/phantom-ide"))

-- Hardware Volume & Brightness -> P5R Slanted Battle-Gauge OSD
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(p5ctl .. " vol-up"),      { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(p5ctl .. " vol-down"),    { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(p5ctl .. " vol-mute"),    { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(p5ctl .. " bright-up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(p5ctl .. " bright-down"), { locked = true, repeating = true })

-- Native Hyprland P5R Tabbed Window Groups (SUPER+G toggles tabs, SUPER+ALT+Left/Right slides tabs,
-- SUPER+CTRL+ALT+Arrows merges/moves windows into or out of a tab group!)
hl.bind("SUPER + G",                  hl.dsp.group.toggle())
hl.bind("SUPER + ALT + Right",        hl.dsp.group.next())
hl.bind("SUPER + ALT + Left",         hl.dsp.group.prev())
hl.bind("SUPER + SHIFT + G",          hl.dsp.group.lock_active())
hl.bind("SUPER + CTRL + ALT + Left",  hl.dsp.group.move_window({ direction = "l" }))
hl.bind("SUPER + CTRL + ALT + Right", hl.dsp.group.move_window({ direction = "r" }))
hl.bind("SUPER + CTRL + ALT + Up",    hl.dsp.group.move_window({ direction = "u" }))
hl.bind("SUPER + CTRL + ALT + Down",  hl.dsp.group.move_window({ direction = "d" }))
