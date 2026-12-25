# Hyprland × Persona 5 Royal — Phantom Edition Dotfiles

A heavily customized **CachyOS + Hyprland (Lua) + Noctalia** desktop setup featuring a custom-built **Persona 5 Royal: Phantom Edition** native C++/Qt6/Wayland (`wlr-layer-shell`) shell, custom live wallpapers, browser overhaul, cursors, icons, terminal/monitor themes, and boot splash.

---

## Highlights

### Native `p5r-phantom-shell` (C++17 / Qt6 Quick / `wlr-layer-shell`)
Built directly on Wayland layer-shell for low RAM, crisp cel-shaded geometry, and zero heavy blur lag on hybrid Intel UHD + NVIDIA laptop GPUs:
- **Rotatable Non-Rectangular Bar (`SUPER + B`)** — flips smoothly between **Top Horizontal**, **Left Vertical**, and **Right Vertical** orientations with slanted comic-cut workspace pills, dynamic HP (Battery) & SP (CPU) battle gauges, and live status modules.
- **Scene-Aware Calendar, Deadline & Kinetic Clock HUD (`SUPER + SHIFT + H`)** — authentic Persona 5 Royal tilted date card, moon phase, editable deadline tracker (`"DAYS UNTIL DEADLINE"`), and kinetic ransom-note clock anchored cleanly to avoid overlapping wallpaper artwork.
- **Full-Screen Interactive Calendar & Deadline Editor (`SUPER + K`)** — P5R-styled monthly calendar with editable heist/study deadlines synced live with the desktop HUD and [Phantom Forge IDE](https://github.com/Viraj584/phantom-forge-ide).
- **Showtime / Take Your Heart Power Wheel (`SUPER + ALT + C`)** — radial comic-cut overlay for Lock, Logout, Suspend, Reboot, and Shutdown.
- **Meta-Nav App Launcher (`SUPER + Space`) & Palace Window Switcher (`SUPER + Tab`)** — custom P5R launcher and window switcher cleanly replacing default bindings with zero overlap.
- **Leblanc / Confidant Control Center (`SUPER + X`)** — quick toggles for Wi-Fi, Bluetooth, Brightness, Power, Media, and **Third-Eye Hyprland GLSL Screen Shaders** (`leblanc-warmth.glsl`, `manga-noir.glsl`, `metaverse-crimson.glsl`).
- **Battle-Gauge OSD & Speech-Bubble Notifications** — slanted HP/SP-style volume & brightness OSD plus comic speech-bubble notifications and calling-card cut-ins.
- **Leblanc Stereo Media Widget & Stealth Mode (`SUPER + SHIFT + P`)** — instant performance mode that pauses live wallpaper playback and idle animations.

### Live Wallpapers, Browser, Cursors, Icons & Boot Splash
- **Live Wallpapers (`SUPER + M` to cycle)** — Real-ESRGAN Anime 4x supersampled `Panther-Pin2-HD`, `Panther-Comic`, `Metaverse-Tokyo`, and `Joker-Metaverse` via `mpvpaper`.
- **Zen Browser Complete Overhaul** — custom `userChrome.css`, `userContent.css`, and Phantom Hideout `home.html` start page synced automatically via `sync-extras.py`.
- **Custom Cursor & Icon Packs** — `P5R-Phantom-Cursor` (XCursor pack) and `P5RPhantom` icon theme synced across GTK3, GTK4, Qt6ct, KDE/Dolphin, and GSettings.
- **Terminal & System Aesthetics** — Kitty config, Fish prompt (`phantom.fish`), 1:1 Phantom Thieves `fastfetch` emblem, `btop` P5R theme, and GTK/Qt6 palettes.
- **Plymouth Boot Splash** — 24-frame `"TAKE YOUR TIME"` animated boot screen (`local/share/p5r-phantom/plymouth/p5r-take-your-time`).

---

## Keybindings (Phantom Profile)

| Shortcut | Action |
|---|---|
| `SUPER + B` | Rotate bar: Top Horizontal ↔ Left Vertical ↔ Right Vertical |
| `SUPER + Space` | Meta-Nav App Launcher |
| `SUPER + Tab` | Palace Window Switcher |
| `SUPER + K` | Full-Screen P5R Calendar & Deadline Editor |
| `SUPER + X` | Leblanc / Confidant Control Center & GLSL Shaders |
| `SUPER + ALT + C` | Showtime Power / Logout / Suspend / Restart Wheel |
| `SUPER + M` | Cycle Live Wallpapers |
| `SUPER + G` | Toggle P5R Tabbed Window Group |
| `SUPER + ALT + Left / Right` | Slide between tabs in window group |
| `SUPER + CTRL + ALT + Arrows` | Merge/move window into or out of a tab group |
| `SUPER + SHIFT + P` | Stealth / Max Performance Mode (pause live wallpaper) |
| `SUPER + SHIFT + H` | Show / Hide Desktop Calendar & Clock HUD |
| `SUPER + SHIFT + M` | Toggle P5R UI Sound Effects |
| `SUPER + I` | Launch [Phantom Forge IDE](https://github.com/Viraj584/phantom-forge-ide) |
| `SUPER + H` | Active Desktop Hideout Menu |
| `SUPER + F1` | Keybind Cheat-Sheet |
| `SUPER + Return` / `W` / `E` | Terminal (`kitty`) / Browser (`zen`) / File Manager |

---

## Repository Layout

```text
.
├── config/                  # ~/.config/{hypr,noctalia,kitty,gtk-3.0,gtk-4.0,qt6ct,btop,fish}
├── local/
│   ├── bin/desktop-theme    # Profile switcher (phantom, persona, edgerunners, etc.)
│   └── share/
│       ├── p5r-phantom/     # Native C++/Qt6 shell, shaders, Zen CSS, SFX, Plymouth, scripts
│       └── icons/           # P5R-Phantom-Cursor & P5RPhantom icon theme
├── wallpapers/              # Static high-res wallpapers & lock screen art
├── live-wallpapers/         # MP4 loops for mpvpaper
└── install.sh               # Automated installer + native Qt6 shell build script
```

---

## Installation (Arch / CachyOS + Hyprland)

### 1. Prerequisites
Ensure Hyprland, Noctalia, `mpvpaper`, `kitty`, `fish`, `fastfetch`, `btop`, and Qt6 Wayland build headers are installed:
```bash
sudo pacman -S --needed base-devel pkgconf qt6-base qt6-declarative qt6-wayland wayland wayland-protocols \
  kitty fish fastfetch btop mpvpaper python
```

### 2. Install & Build
```bash
git clone https://github.com/Viraj584/hyprland-p5r-dotfiles.git
cd hyprland-p5r-dotfiles
./install.sh
```

The installer backs up nothing destructively without care (copies configs into `~/.config`, `~/.local`, `~/Pictures/P5R-Phantom`, `~/Videos/P5R-Phantom`), compiles `p5r-phantom-shell`, and activates the `phantom` profile via `desktop-theme phantom`.

### 3. Optional: Plymouth `"TAKE YOUR TIME"` Boot Splash
```bash
~/.local/share/p5r-phantom/install-plymouth.sh
```

> **Note:** A few Lua paths in `accent.lua` and `binds.lua` reference `/home/chivda`. If your Linux username differs, update those paths with:
> `sed -i "s|/home/chivda|$HOME|g" ~/.local/share/p5r-phantom/accent.lua ~/.config/hypr/config/binds.lua ~/.local/share/p5r-phantom/install-plymouth.sh`
