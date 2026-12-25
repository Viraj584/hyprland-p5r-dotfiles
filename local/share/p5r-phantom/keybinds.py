#!/usr/bin/python
"""CONTROLS: a Persona 5 Royal Hyprland keybinds sheet.

Binds are parsed at runtime from the Lua config (binds.lua), so new binds show
up automatically. Run with --dump to print the parsed sheet without a window.
"""
from pathlib import Path
from dataclasses import dataclass, field
import re
import subprocess
import sys

ASSETS = Path(__file__).resolve().parent
HYPR = Path.home() / ".config" / "hypr" / "config"
BINDS = HYPR / "binds.lua"
VARIABLES = HYPR / "variables.lua"

# --------------------------------------------------------------------------
# Lua scanning helpers (just enough Lua for hl.bind lines)
# --------------------------------------------------------------------------


def _scan(text):
    """Yield (index, char, in_string) for text, honouring "..." and '...'."""
    quote = None
    escaped = False
    for i, ch in enumerate(text):
        if quote:
            yield i, ch, True
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == quote:
                quote = None
            continue
        if ch in "\"'":
            quote = ch
            yield i, ch, True
            continue
        yield i, ch, False


def strip_comment(line):
    for i, ch, in_string in _scan(line):
        if not in_string and line.startswith("--", i):
            return line[:i]
    return line


def paren_depth(text):
    depth = 0
    for _, ch, in_string in _scan(text):
        if not in_string:
            depth += (ch in "({[") - (ch in ")}]")
    return depth


def split_top(text, sep):
    """Split on sep outside strings and brackets."""
    parts, depth, start = [], 0, 0
    skip_until = -1
    for i, ch, in_string in _scan(text):
        if i < skip_until or in_string:
            continue
        if ch in "({[":
            depth += 1
        elif ch in ")}]":
            depth -= 1
        elif depth == 0 and text.startswith(sep, i):
            parts.append(text[start:i])
            start = i + len(sep)
            skip_until = start
    parts.append(text[start:])
    return [p.strip() for p in parts]


def lua_string(token):
    token = token.strip()
    if len(token) >= 2 and token[0] == token[-1] and token[0] in "\"'":
        return re.sub(r"\\(.)", r"\1", token[1:-1])
    return None


# --------------------------------------------------------------------------
# Pretty key names
# --------------------------------------------------------------------------

MOD_ALIASES = {
    "SUPER": "SUPER", "MOD4": "SUPER", "WIN": "SUPER", "$MAINMOD": "SUPER",
    "CONTROL": "CTRL", "CTRL": "CTRL", "SHIFT": "SHIFT", "ALT": "ALT", "MOD1": "ALT",
}
MOD_ORDER = ["SUPER", "CTRL", "SHIFT", "ALT"]

KEY_NAMES = {
    "left": "←", "right": "→", "up": "↑", "down": "↓",
    "return": "↵ Enter", "enter": "↵ Enter", "kp_enter": "Num ↵",
    "escape": "Esc", "space": "Space", "tab": "Tab ⇥", "backspace": "⌫ Bksp",
    "delete": "Del", "insert": "Ins", "home": "Home", "end": "End",
    "prior": "PgUp", "page_up": "PgUp", "next": "PgDn", "page_down": "PgDn",
    "print": "PrtSc", "period": ".", "comma": ",", "minus": "−", "plus": "+",
    "equal": "=", "slash": "/", "backslash": "\\", "semicolon": ";",
    "apostrophe": "'", "grave": "`", "bracketleft": "[", "bracketright": "]",
    "mouse:272": "LMB drag", "mouse:273": "RMB drag", "mouse:274": "MMB",
    "mouse:275": "Mouse 4", "mouse:276": "Mouse 5",
    "mouse_up": "Wheel ↑", "mouse_down": "Wheel ↓",
    "mouse_left": "Wheel ←", "mouse_right": "Wheel →",
    "code:25": "W", "code:82": "Num −", "code:86": "Num +", "code:63": "Num *", "code:106": "Num /",
    "xf86audioraisevolume": "Vol +", "xf86audiolowervolume": "Vol −",
    "xf86audiomute": "Mute", "xf86audiomicmute": "Mic mute",
    "xf86audioplay": "Play", "xf86audiopause": "Pause", "xf86audiostop": "Stop",
    "xf86audionext": "Next ⏭", "xf86audioprev": "Prev ⏮",
    "xf86monbrightnessup": "Bright +", "xf86monbrightnessdown": "Bright −",
    "xf86calculator": "Calc", "xf86poweroff": "Power", "xf86sleep": "Sleep",
}


def pretty_key(key):
    low = key.lower()
    if low in KEY_NAMES:
        return KEY_NAMES[low]
    match = re.fullmatch(r"code:(\d+)", low)
    if match:
        code = int(match.group(1))
        if 10 <= code <= 19:
            return str((code - 9) % 10)
        return f"Key {code}"
    if low.startswith("xf86"):
        return key[4:]
    if len(key) == 1:
        return key.upper()
    return key


def split_combo(text):
    """'SUPER + SHIFT + Left' -> (['SUPER', 'SHIFT'], 'Left')."""
    parts = [p.strip() for p in text.split("+")]
    while len(parts) > 1 and parts[-1] == "" and parts[-2] == "":
        parts = parts[:-2] + ["+"]  # a literal '+' key
    key = parts[-1] if parts else ""
    mods = [MOD_ALIASES.get(m.upper(), m.upper()) for m in parts[:-1] if m]
    mods.sort(key=lambda m: MOD_ORDER.index(m) if m in MOD_ORDER else len(MOD_ORDER))
    return mods, key


# --------------------------------------------------------------------------
# Descriptions
# --------------------------------------------------------------------------

APP_LABELS = {
    "TERMINAL": "Terminal", "FILE_MANAGER": "File manager", "EDITOR": "Text editor",
    "BROWSER": "Web browser", "CALCULATOR": "Calculator",
}
DIRECTIONS = {"l": "left", "r": "right", "u": "up", "d": "down", "t": "up", "b": "down"}

NOCTALIA = [  # longest/most specific first
    ("panel-toggle control-center notifications", "Notifications"),
    ("panel-toggle control-center", "Control centre"),
    ("panel-toggle launcher /emo", "Emoji picker"),
    ("panel-toggle launcher", "App launcher"),
    ("panel-toggle session", "Session / power menu"),
    ("panel-toggle noctalia/mpvpaper:picker", "Video wallpaper picker"),
    ("panel-toggle wallpaper", "Static wallpaper picker"),
    ("panel-toggle clipboard", "Clipboard history"),
    ("settings-toggle", "Noctalia settings"),
    ("window-switcher", "Window switcher"),
    ("session lock", "Lock screen"),
    ("volume-up", "Volume up"),
    ("volume-down", "Volume down"),
    ("volume-mute", "Mute audio"),
    ("mic-mute", "Mute microphone"),
    ("media toggle", "Play / pause"),
    ("media next", "Next track"),
    ("media previous", "Previous track"),
    ("brightness-up", "Brightness up"),
    ("brightness-down", "Brightness down"),
    ("screenshot-region", "Screenshot region"),
    ("screenshot-fullscreen", "Screenshot full screen"),
    ("screenshot-window", "Screenshot window"),
]


def ws_phrase(value):
    v = value.strip().strip("\"'")
    if v in ("m+1", "+1", "e+1", "r+1"):
        return "next workspace"
    if v in ("m-1", "-1", "e-1", "r-1"):
        return "previous workspace"
    if v in ("emptym", "empty", "emptynm"):
        return "first empty workspace"
    if v == "special":
        return "scratchpad"
    if v.startswith("special:"):
        return f"scratchpad “{v[8:]}”"
    if v == "previous":
        return "previously used workspace"
    return f"workspace {v}"


def cap(text):
    return text[:1].upper() + text[1:]


def _monitor(verb, value):
    v = value.strip("\"' ")
    rel = {"+1": "next", "-1": "previous", "r+1": "next", "r-1": "previous"}.get(v)
    return f"{verb} {rel} monitor" if rel else f"{verb} monitor {v}"


def _move_ws(m):
    target = ws_phrase(m.group(1))
    if target == "scratchpad":
        return "Send window to scratchpad"
    text = f"Move window to {target}"
    if m.group(2):
        text = f"Send window to {target} (stay here)"
    return text


def _focus_ws(m):
    target = ws_phrase(m.group(1))
    if target.startswith("workspace "):
        return "Focus " + target
    if target == "scratchpad":
        return "Show scratchpad"
    return cap(target)


DSP_PATTERNS = [
    (r"window\.close\(\)", "Close window"),
    (r"window\.kill\(\)", "Force-kill window"),
    (r"window\.float\(.*toggle.*\)", "Toggle floating"),
    (r"window\.float\(.*\)", "Float window"),
    (r"window\.pseudo\(.*\)", "Toggle pseudo-tiling"),
    (r"window\.pin\(.*\)", "Pin window (all workspaces)"),
    (r"window\.fullscreen\(\{\s*mode\s*=\s*1\s*\}\)", "Maximise window (keep bar)"),
    (r"window\.fullscreen\(.*\)", "Fullscreen"),
    (r"layout\(\s*\"togglesplit\"\s*\)", "Toggle split direction"),
    (r"layout\(\s*\"swapsplit\"\s*\)", "Swap split halves"),
    (r"layout\(\s*\"(.+)\"\s*\)", lambda m: f"Layout: {m.group(1)}"),
    (r"focus\(\{\s*direction\s*=\s*\"(\w+)\"\s*\}\)",
     lambda m: f"Focus window {DIRECTIONS.get(m.group(1), m.group(1))}"),
    (r"focus\(\{\s*workspace\s*=\s*([^,}]+?)\s*\}\)", _focus_ws),
    (r"focus\(\{\s*monitor\s*=\s*([^,}]+?)\s*\}\)", lambda m: _monitor("Focus", m.group(1))),
    (r"window\.cycle_next\(\)", "Cycle to next window"),
    (r"window\.cycle_prev\(\)", "Cycle to previous window"),
    (r"window\.move\(\{\s*direction\s*=\s*\"(\w+)\"\s*\}\)",
     lambda m: f"Move window {DIRECTIONS.get(m.group(1), m.group(1))}"),
    (r"window\.move\(\{\s*monitor\s*=\s*([^,}]+?)\s*\}\)",
     lambda m: _monitor("Move window to", m.group(1))),
    (r"window\.move\(\{\s*workspace\s*=\s*([^,}]+?)\s*(,\s*follow\s*=\s*false)?\s*\}\)", _move_ws),
    (r"window\.drag\(\)", "Move window (drag)"),
    (r"window\.resize\(\)", "Resize window (drag)"),
    (r"workspace\.toggle_special\(.*\)", "Toggle scratchpad"),
    (r"exit\(\)", "Exit Hyprland"),
]


def describe_exec(cmd, app_vars):
    cmd = re.sub(r"^(uwsm app --|uwsm-app --|uwsm app)\s+", "", cmd.strip())
    for name, value in app_vars.items():
        if value and cmd == value:
            label = APP_LABELS.get(name, cap(name.lower().replace("_", " ")))
            return f"{label} ({value.split()[0]})"
    match = re.match(r"^noctalia msg (.+)$", cmd)
    if match:
        rest = match.group(1).strip()
        for prefix, text in NOCTALIA:
            if rest == prefix:
                return text
        for prefix, text in NOCTALIA:
            if rest.startswith(prefix + " "):
                return f"{text} ({rest[len(prefix):].strip()})"
        panel = re.match(r"^panel-(?:toggle|open) (\S+)", rest)
        if panel:
            return f"Toggle {panel.group(1).replace('-', ' ')} panel"
        return f"Noctalia: {rest}"
    if re.match(r"^hyprctl kill$", cmd):
        return "Kill window (click to pick)"
    if re.match(r"^hyprctl dispatch exit", cmd):
        return "Exit Hyprland"
    if re.match(r"^hyprpicker\b", cmd):
        return "Colour picker → clipboard"
    if "keybinds.py" in cmd:
        return "This keybinds sheet"
    if "edgerunners/menu.py" in cmd:
        return "Cyberdeck menu"
    if "desktop-active/menu.py" in cmd:
        return "Start menu (desktop-active)"
    match = re.match(r"^(\S+) -e (\S+)", cmd)
    if match:
        if match.group(2) in ("btop", "htop", "top"):
            return f"System monitor ({match.group(2)})"
        return f"{match.group(2)} in terminal"
    match = re.match(r"^python3?\s+(\S+)", cmd)
    if match:
        return f"Run {Path(match.group(1)).name}"
    return None


def describe(action, ctx):
    """Return (description, is_fallback)."""
    action = re.sub(r"\s+", " ", action.strip())
    match = re.fullmatch(r"hl\.dsp\.exec_cmd\((.*)\)", action)
    if match:
        cmd = ctx.evaluate(match.group(1))
        return (describe_exec(cmd, ctx.app_vars) or f"Run: {cmd}"), False
    match = re.fullmatch(r"function\s*\(\s*\)\s*(.*?)\s*end", action)
    if match:
        body = match.group(1)
        zoom = re.search(r"zoom\w*\(\s*(-?)\s*[\d.]+\s*\)", body)
        if zoom:
            return ("Zoom out" if zoom.group(1) else "Zoom in"), False
        return f"Lua: {body}", True
    text = ctx.loop_substitute(re.sub(r"^hl\.dsp\.", "", action))
    for pattern, result in DSP_PATTERNS:
        m = re.fullmatch(pattern, text)
        if m:
            return (result(m) if callable(result) else result), False
    return text, True


# --------------------------------------------------------------------------
# Parser
# --------------------------------------------------------------------------


@dataclass
class Bind:
    group: str
    sub: str | None
    combos: list  # list of (mods, key) tuples
    desc: str
    raw: str
    fallback: bool
    flags: list
    count: int

    def search_text(self):
        keys = " ".join(" ".join(m) + " " + k + " " + pretty_key(k) for m, k in self.combos)
        return f"{keys} {self.desc} {self.raw} {self.group} {self.sub or ''}".lower()


@dataclass
class Loop:
    var: str
    start: int
    stop: int
    locals: dict = field(default_factory=dict)

    @property
    def size(self):
        return max(0, self.stop - self.start + 1)

    def range_text(self):
        return f"{self.start}–{self.stop}"


class Context:
    def __init__(self):
        self.vars = {}
        self.app_vars = {}
        self.loops = []

    def evaluate(self, expr):
        out = []
        for part in split_top(expr, ".."):
            value = lua_string(part)
            if value is not None:
                out.append(value)
                continue
            for loop in reversed(self.loops):
                if part in loop.locals:
                    out.append(loop.locals[part])
                    break
                if part == loop.var:
                    out.append(loop.range_text())
                    break
            else:
                if part in self.vars:
                    out.append(self.vars[part])
                else:
                    out.append(f"⟨{part}⟩")
        return "".join(out)

    def loop_value(self, expr):
        """Value of a loop-local assignment such as digitCode(i % 10)."""
        loop = self.loops[-1]
        match = re.fullmatch(rf"\w*[dD]igit\w*\(\s*{loop.var}\s*(%\s*10)?\s*\)", expr.strip())
        if match:
            values = [(i % 10 if match.group(1) else i) for i in range(loop.start, loop.stop + 1)]
            return f"{values[0]}…{values[-1]}" if values else "?"
        return self.evaluate(expr)

    def loop_substitute(self, text):
        for loop in self.loops:
            text = re.sub(rf"\b{re.escape(loop.var)}\b", loop.range_text(), text)
        return text


def load_globals(path):
    values = {}
    try:
        for line in path.read_text().splitlines():
            code = strip_comment(line).strip()
            m = re.fullmatch(r"(\w+)\s*=\s*(.+)", code)
            if m and lua_string(m.group(2)) is not None:
                values[m.group(1)] = lua_string(m.group(2))
    except OSError:
        pass
    return values


HEADING_RE = re.compile(r"^-{3,}\s*([^-].*?)\s*-{3,}$")
RULE_RE = re.compile(r"^-{4,}$")
SUBHEAD_RE = re.compile(r"^--\s*#?\s*([^-#\s].*?)\s*$")
BLOCK_OPEN = re.compile(r"^((local\s+)?function\b|if\b.*\bthen$|while\b.*\bdo$|for\b.*\bdo$|do$)")


def parse(path=BINDS, variables=VARIABLES):
    ctx = Context()
    ctx.app_vars = load_globals(variables)
    ctx.vars.update(ctx.app_vars)
    binds = []
    group, sub = "GENERAL", None
    blocks = []  # stack of Loop | None
    buffer = ""

    def handle_bind(stmt):
        inner = stmt[stmt.index("(") + 1: stmt.rindex(")")]
        args = split_top(inner, ",")
        combo = split_combo(ctx.evaluate(args[0]))
        action = args[1] if len(args) > 1 else ""
        flags = re.findall(r"(\w+)\s*=\s*true", args[2]) if len(args) > 2 else []
        desc, fallback = describe(action, ctx)
        raw = re.sub(r"\s+", " ", ctx.loop_substitute(action))
        raw = re.sub(r"^hl\.dsp\.exec_cmd\((.*)\)$",
                     lambda m: "exec " + ctx.evaluate(m.group(1)), raw)
        count = 1
        for loop in ctx.loops:
            count *= loop.size
        binds.append(Bind(group, sub, [combo], desc, raw, fallback, flags, count))

    for line in path.read_text().splitlines():
        stripped = line.strip()
        if buffer:
            buffer += " " + strip_comment(line).strip()
            if paren_depth(buffer) <= 0:
                handle_bind(buffer)
                buffer = ""
            continue
        if stripped.startswith("--"):
            if RULE_RE.match(stripped):
                continue
            m = HEADING_RE.match(stripped)
            if m:
                group, sub = m.group(1).strip().upper(), None
                continue
            m = SUBHEAD_RE.match(stripped)
            if m and not blocks:
                text = m.group(1)
                if len(text.split()) <= 12 and not text.endswith((".", ":", ",")):
                    sub = text
            continue
        code = strip_comment(line).strip()
        if not code:
            continue
        if code.startswith("hl.bind("):
            if paren_depth(code) > 0:
                buffer = code
            else:
                handle_bind(code)
            continue
        m = re.fullmatch(r"for\s+(\w+)\s*=\s*(-?\d+)\s*,\s*(-?\d+)\s*do", code)
        if m:
            loop = Loop(m.group(1), int(m.group(2)), int(m.group(3)))
            blocks.append(loop)
            ctx.loops.append(loop)
            continue
        if BLOCK_OPEN.match(code):
            blocks.append(None)
            continue
        if re.match(r"^end\b", code):
            if blocks and blocks.pop() is not None:
                ctx.loops.pop()
            continue
        m = re.fullmatch(r"(local\s+)?(\w+)\s*=\s*(.+)", code)
        if m:
            name, expr = m.group(2), m.group(3)
            if ctx.loops and isinstance(blocks[-1], Loop):
                ctx.loops[-1].locals[name] = ctx.loop_value(expr)
            elif not blocks:
                value = ctx.evaluate(expr)
                if "⟨" not in value:
                    ctx.vars[name] = value
    return merge(binds)


def merge(binds):
    """Merge binds with the same description in the same section."""
    merged, index = [], {}
    for bind in binds:
        key = (bind.group, bind.sub, bind.desc)
        if key in index:
            target = index[key]
            if bind.combos[0] not in target.combos:
                target.combos.extend(bind.combos)
            target.count += bind.count
            target.flags = sorted(set(target.flags) | set(bind.flags))
        else:
            index[key] = bind
            merged.append(bind)
    return merged


def grouped(binds):
    groups = {}
    for bind in binds:
        groups.setdefault(bind.group, {}).setdefault(bind.sub, []).append(bind)
    return groups


def combo_text(combo):
    mods, key = combo
    return " + ".join(mods + [pretty_key(key)])


def hyprctl_count():
    try:
        import json
        out = subprocess.run(["hyprctl", "binds", "-j"], capture_output=True, text=True, timeout=2)
        return len(json.loads(out.stdout))
    except Exception:
        return None


def dump():
    binds = parse()
    total = sum(b.count for b in binds)
    live = hyprctl_count()
    print(f"KEYMAP · {total} binds parsed · {len(binds)} entries"
          + (f" · hyprctl reports {live}" if live is not None else ""))
    for group, subs in grouped(binds).items():
        print(f"\n// {group}")
        for sub, rows in subs.items():
            if sub:
                print(f"  · {sub}")
            for bind in rows:
                keys = "  /  ".join(combo_text(c) for c in bind.combos)
                extra = f"  [{', '.join(bind.flags)}]" if bind.flags else ""
                mark = "  (raw)" if bind.fallback else ""
                print(f"    {keys:<42} {bind.desc}{mark}{extra}")


# --------------------------------------------------------------------------
# GTK window
# --------------------------------------------------------------------------


def activate(app):
    from gi.repository import Gdk, GLib, Gtk

    if window := app.get_active_window():
        window.close()  # second launch toggles the sheet off
        return
    css = Gtk.CssProvider()
    css.load_from_path(str(ASSETS / "keybinds.css"))
    Gtk.StyleContext.add_provider_for_display(
        Gdk.Display.get_default(), css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 250)

    window = Gtk.ApplicationWindow(application=app, title="Keymap", decorated=False,
                                   css_classes=["kb-window"])
    window.set_default_size(1100, 720)
    root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, css_classes=["kb-root"])
    window.set_child(root)

    try:
        binds = parse()
        error = None
    except Exception as exc:  # keep the window useful even if parsing breaks
        binds, error = [], f"Could not parse {BINDS}: {exc}"
    total = sum(b.count for b in binds)
    groups = grouped(binds)

    # Header
    header = Gtk.Box(spacing=18, css_classes=["kb-header"])
    titles = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, hexpand=True)
    titles.append(Gtk.Label(label="CONTROLS", xalign=0, css_classes=["kb-title"]))
    subtitle = Gtk.Label(xalign=0, css_classes=["kb-subtitle"])
    base_subtitle = f"★  {total} BINDS  ·  {len(binds)} ENTRIES  ·  {len(groups)} GROUPS  ·  binds.lua"
    subtitle.set_text(base_subtitle)
    titles.append(subtitle)
    header.append(titles)
    search = Gtk.SearchEntry(placeholder_text="filter keys / actions", valign=Gtk.Align.CENTER,
                             width_request=320)
    search.add_css_class("kb-search")
    header.append(search)
    close = Gtk.Button(label="✕", valign=Gtk.Align.CENTER, tooltip_text="Close (Esc)",
                       css_classes=["kb-close"])
    close.connect("clicked", lambda *_: window.close())
    header.append(close)
    root.append(header)

    # Body
    scroller = Gtk.ScrolledWindow(vexpand=True, hscrollbar_policy=Gtk.PolicyType.NEVER,
                                  css_classes=["kb-scroll"])
    flow = Gtk.FlowBox(selection_mode=Gtk.SelectionMode.NONE, homogeneous=False,
                       min_children_per_line=2, max_children_per_line=2,
                       column_spacing=14, row_spacing=14, valign=Gtk.Align.START,
                       css_classes=["kb-flow"])
    body = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
    body.append(flow)
    empty = Gtk.Label(label="★ NO TARGETS — nothing matches", visible=bool(error),
                      wrap=True, css_classes=["kb-empty"])
    if error:
        empty.set_text(error)
    body.append(empty)
    scroller.set_child(body)
    root.append(scroller)

    cards = []  # (flowchild, [(sublabel|None, [(row, bind)])])
    for group, subs in groups.items():
        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2, css_classes=["kb-card"])
        heading = Gtk.Label(xalign=0, css_classes=["kb-group"])
        heading.set_markup(f'<span foreground="#e60012">★</span> {GLib.markup_escape_text(group)}')
        card.append(heading)
        sizes = Gtk.SizeGroup(mode=Gtk.SizeGroupMode.HORIZONTAL)
        sections = []
        for sub, rows in subs.items():
            label = None
            if sub:
                label = Gtk.Label(label=sub.upper(), xalign=0, css_classes=["kb-sub"])
                card.append(label)
            items = []
            for bind in rows:
                row = Gtk.Box(spacing=14, css_classes=["kb-bind"])
                row.set_tooltip_text(bind.raw)
                keys = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4,
                               valign=Gtk.Align.CENTER)
                for mods, key in bind.combos:
                    line = Gtk.Box(spacing=4)
                    for mod in mods:
                        line.append(Gtk.Label(label=mod, css_classes=["kb-cap", "kb-mod"]))
                    line.append(Gtk.Label(label=pretty_key(key), css_classes=["kb-cap"]))
                    keys.append(line)
                sizes.add_widget(keys)
                row.append(keys)
                desc = Gtk.Label(label=bind.desc, xalign=0, hexpand=True, wrap=True,
                                 valign=Gtk.Align.CENTER,
                                 css_classes=["kb-desc"] + (["kb-raw"] if bind.fallback else []))
                row.append(desc)
                if bind.flags:
                    tags = " ".join(f.upper().replace("REPEATING", "REPEAT") for f in bind.flags)
                    row.append(Gtk.Label(label=tags, valign=Gtk.Align.CENTER, css_classes=["kb-tag"]))
                card.append(row)
                items.append((row, bind.search_text()))
            sections.append((label, items))
        child = Gtk.FlowBoxChild(focusable=False, valign=Gtk.Align.START)
        child.set_child(card)
        flow.append(child)
        cards.append((child, sections))

    def apply_filter(*_):
        words = search.get_text().lower().split()
        shown = 0
        for child, sections in cards:
            card_count = 0
            for label, items in sections:
                section_count = 0
                for row, text in items:
                    visible = all(w in text for w in words)
                    row.set_visible(visible)
                    section_count += visible
                if label:
                    label.set_visible(section_count > 0)
                card_count += section_count
            child.set_visible(card_count > 0)
            shown += card_count
        empty.set_visible(bool(error) or shown == 0)
        subtitle.set_text(base_subtitle if not words else f"{shown} / {len(binds)} ENTRIES MATCH")

    search.connect("search-changed", apply_filter)
    search.set_key_capture_widget(window)

    # Footer
    footer = Gtk.Box(spacing=12, css_classes=["kb-footer"])
    footer.append(Gtk.Label(label="ESC close  ·  CTRL+F search  ·  SUPER+F1 toggle",
                            xalign=0, hexpand=True, css_classes=["kb-hint"]))
    footer.append(Gtk.Label(label=str(BINDS).replace(str(Path.home()), "~"),
                            css_classes=["kb-hint", "kb-path"]))
    root.append(footer)

    keys = Gtk.EventControllerKey(propagation_phase=Gtk.PropagationPhase.CAPTURE)

    def on_key(controller, key, code, mods):
        if key == Gdk.KEY_Escape:
            window.close()
            return True
        if mods & Gdk.ModifierType.CONTROL_MASK and key in (Gdk.KEY_f, Gdk.KEY_F):
            search.grab_focus()
            return True
        return False

    keys.connect("key-pressed", on_key)
    window.add_controller(keys)
    window.present()
    search.grab_focus()


def main():
    if "--dump" in sys.argv[1:]:
        dump()
        return 0
    import gi
    gi.require_version("Gtk", "4.0")
    gi.require_version("Gdk", "4.0")
    from gi.repository import Gtk

    app = Gtk.Application(application_id="local.p5rphantom.Keybinds")
    app.connect("activate", activate)
    return app.run(sys.argv[:1])


if __name__ == "__main__":
    sys.exit(main())
