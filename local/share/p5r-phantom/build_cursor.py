#!/usr/bin/env python3
"""Generate custom Persona 5 Royal animated Hyprcursor + XCursor theme (P5R-Phantom-Cursor)."""
import math
import os
import shutil
import struct
import subprocess
from pathlib import Path
from PIL import Image, ImageDraw

HOME = Path.home()
THEME_NAME = "P5R-Phantom-Cursor"
OUT_ROOT = HOME / ".local/share/icons" / THEME_NAME
CURSORS_DIR = OUT_ROOT / "cursors"
WORK = Path("/home/chivda/.local/share/p5r-phantom/cursor-src")

SIZE = 32  # Base cursor pixel size (sharp at 1x 1080p)
SS = 4     # 4x supersampling for razor-sharp anti-aliased comic ink edges
S = SIZE * SS

RED = (230, 0, 18, 255)
MAGENTA = (230, 0, 92, 255)
WHITE = (250, 250, 250, 255)
GOLD = (247, 201, 72, 255)
INK = (8, 8, 10, 255)


def new_canvas():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def down(im: Image.Image) -> Image.Image:
    return im.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def draw_star(d, cx, cy, r_out, r_in, pts_n, deg, fill, outline=None, width=2):
    pts = []
    for i in range(pts_n * 2):
        a = math.radians(deg + i * (180.0 / pts_n))
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(pts, fill=fill)
    if outline:
        d.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def make_arrow() -> tuple[Image.Image, int, int]:
    """Jagged Persona 5 Royal crimson-shadowed comic pointer arrow."""
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Crimson offset comic drop shadow
    pts_s = [(14, 14), (104, 72), (62, 76), (82, 114), (62, 122), (44, 84), (16, 108)]
    d.polygon([(x + 6, y + 6) for x, y in pts_s], fill=RED)
    # Stark white comic cutout border
    d.polygon([(10, 8), (106, 68), (62, 74), (84, 114), (58, 124), (40, 86), (12, 110)], fill=WHITE)
    # Matte jet-black core
    d.polygon([(17, 19), (92, 66), (54, 70), (74, 108), (61, 114), (41, 76), (19, 95)], fill=INK)
    # Crimson racing stripe inside arrow
    d.polygon([(23, 30), (68, 59), (48, 62), (24, 78)], fill=RED)
    # Tiny gold highlight diamond near tip
    d.polygon([(26, 34), (35, 40), (26, 46), (22, 40)], fill=GOLD)
    return down(im), 3, 2


def make_hand() -> tuple[Image.Image, int, int]:
    """Joker crimson-glove pointing hand cursor."""
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # White outer outline silhouette of stylized gloved pointing hand
    hand = [
        (46, 10), (62, 10), (66, 48), (82, 46), (92, 54),
        (106, 62), (104, 96), (90, 116), (44, 116), (24, 88),
        (20, 66), (34, 60), (44, 72), (44, 16)
    ]
    d.polygon([(x + 5, y + 5) for x, y in hand], fill=INK)
    d.polygon(hand, fill=WHITE)
    # Inner Joker crimson glove
    inner = [
        (50, 17), (58, 17), (61, 56), (78, 53), (87, 60),
        (98, 67), (96, 92), (85, 109), (48, 109), (31, 86),
        (29, 71), (36, 68), (48, 82), (48, 20)
    ]
    d.polygon(inner, fill=RED)
    # Gold cuff button accent
    d.rectangle([48, 100, 86, 108], fill=INK)
    d.ellipse([60, 100, 72, 108], fill=GOLD)
    return down(im), 13, 3


def make_ibeam() -> tuple[Image.Image, int, int]:
    """Slanted Persona 5 comic text I-beam."""
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # White backing
    d.polygon([(44, 14), (86, 10), (84, 24), (70, 26), (66, 102), (80, 100), (78, 116), (36, 120), (38, 104), (52, 102), (56, 26), (42, 28)], fill=WHITE)
    # Crimson inner core
    d.polygon([(48, 18), (82, 15), (81, 21), (66, 23), (62, 105), (76, 104), (75, 112), (41, 115), (42, 107), (56, 105), (60, 23), (46, 24)], fill=RED)
    # Gold center tick
    d.polygon([(52, 60), (72, 58), (70, 68), (50, 70)], fill=GOLD)
    return down(im), 15, 16


def make_crosshair() -> tuple[Image.Image, int, int]:
    """Phantom target reticle crosshair."""
    im = new_canvas()
    d = ImageDraw.Draw(im)
    c = S // 2
    d.ellipse([c - 34, c - 34, c + 34, c + 34], outline=WHITE, width=10)
    d.ellipse([c - 34, c - 34, c + 34, c + 34], outline=RED, width=5)
    for dx, dy in ((0, -48), (0, 48), (-48, 0), (48, 0)):
        d.line([(c + dx // 2, c + dy // 2), (c + dx, c + dy)], fill=WHITE, width=10)
        d.line([(c + dx // 2, c + dy // 2), (c + dx, c + dy)], fill=INK, width=5)
    d.ellipse([c - 6, c - 6, c + 6, c + 6], fill=GOLD)
    return down(im), 16, 16


def make_resize(horizontal: bool) -> tuple[Image.Image, int, int]:
    im = new_canvas()
    d = ImageDraw.Draw(im)
    c = S // 2
    if horizontal:
        pts = [(10, c), (42, c - 26), (42, c - 10), (86, c - 10), (86, c - 26), (118, c),
               (86, c + 26), (86, c + 10), (42, c + 10), (42, c + 26)]
    else:
        pts = [(c, 10), (c + 26, 42), (c + 10, 42), (c + 10, 86), (c + 26, 86), (c, 118),
               (c - 26, 86), (c - 10, 86), (c - 10, 42), (c - 26, 42)]
    d.polygon([(x + 4, y + 4) for x, y in pts], fill=RED)
    d.polygon(pts, fill=WHITE)
    d.line(pts + [pts[0]], fill=INK, width=6)
    return down(im), 16, 16


def make_wait_frames(with_arrow: bool) -> list[tuple[Image.Image, int, int, int]]:
    """12-frame animated spinning Showtime Gold & Crimson 5-point Phantom Star."""
    frames = []
    for f in range(12):
        im = new_canvas()
        d = ImageDraw.Draw(im)
        ang = f * 30.0
        if with_arrow:
            # Small pointer top-left + spinning star bottom-right
            d.polygon([(8, 8), (62, 42), (38, 46), (48, 70), (34, 76), (24, 52), (10, 66)], fill=WHITE)
            d.polygon([(14, 16), (52, 40), (34, 43), (42, 64), (35, 67), (26, 47), (15, 57)], fill=INK)
            draw_star(d, 88, 88, 34, 15, 5, ang, fill=WHITE)
            draw_star(d, 88, 88, 28, 12, 5, ang, fill=RED)
            draw_star(d, 88, 88, 14, 6, 5, -ang, fill=GOLD)
            frames.append((down(im), 3, 2, 70))
        else:
            draw_star(d, 64, 64, 52, 22, 5, ang, fill=INK)
            draw_star(d, 64, 64, 46, 20, 5, ang, fill=WHITE)
            draw_star(d, 64, 64, 38, 16, 5, ang, fill=RED)
            draw_star(d, 64, 64, 18, 8, 5, -ang * 2, fill=GOLD)
            frames.append((down(im), 16, 16, 70))
    return frames


def write_xcursor(path: Path, frames: list[tuple[Image.Image, int, int, int]]):
    """Write standard freedesktop Xcursor binary directly (no xcursorgen needed)."""
    XCURSOR_IMAGE_TYPE = 0xFFFD0002
    n = len(frames)
    header_size = 16
    toc_size = n * 12
    offset = header_size + toc_size

    chunks = []
    toc = []
    for im, hx, hy, delay in frames:
        w, h = im.size
        rgba = im.convert("RGBA").tobytes()
        # Xcursor stores premultiplied ARGB32 little-endian (B, G, R, A)
        buf = bytearray(w * h * 4)
        for i in range(0, len(rgba), 4):
            r, g, b, a = rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]
            if a < 255:
                r = (r * a) // 255
                g = (g * a) // 255
                b = (b * a) // 255
            buf[i] = b
            buf[i + 1] = g
            buf[i + 2] = r
            buf[i + 3] = a
        chunk = struct.pack("<IIIIIIIII", 36, XCURSOR_IMAGE_TYPE, w, 1, w, h, hx, hy, delay) + bytes(buf)
        toc.append((XCURSOR_IMAGE_TYPE, w, offset))
        chunks.append(chunk)
        offset += len(chunk)

    with path.open("wb") as f:
        f.write(b"Xcur")
        f.write(struct.pack("<III", header_size, 0x00010000, n))
        for t, s, pos in toc:
            f.write(struct.pack("<III", t, s, pos))
        for c in chunks:
            f.write(c)


def main():
    if OUT_ROOT.exists():
        shutil.rmtree(OUT_ROOT)
    CURSORS_DIR.mkdir(parents=True, exist_ok=True)
    WORK.mkdir(parents=True, exist_ok=True)

    arrow, ahx, ahy = make_arrow()
    hand, hhx, hhy = make_hand()
    ibeam, ihx, ihy = make_ibeam()
    cross, chx, chy = make_crosshair()
    hres, hrhx, hrhy = make_resize(True)
    vres, vrhx, vrhy = make_resize(False)
    wait_f = make_wait_frames(False)
    prog_f = make_wait_frames(True)

    specs = {
        "left_ptr": ([(arrow, ahx, ahy, 50)], ["default", "arrow", "top_left_arrow"]),
        "pointer": ([(hand, hhx, hhy, 50)], ["hand", "hand1", "hand2", "pointing_hand"]),
        "xterm": ([(ibeam, ihx, ihy, 50)], ["text", "ibeam", "vertical-text"]),
        "crosshair": ([(cross, chx, chy, 50)], ["cross", "tcross", "plus", "cell"]),
        "sb_h_double_arrow": ([(hres, hrhx, hrhy, 50)], ["ew-resize", "col-resize", "e-resize", "w-resize"]),
        "sb_v_double_arrow": ([(vres, vrhx, vrhy, 50)], ["ns-resize", "row-resize", "n-resize", "s-resize"]),
        "watch": (wait_f, ["wait"]),
        "left_ptr_watch": (prog_f, ["progress", "half-busy"]),
    }

    for name, (frames, aliases) in specs.items():
        write_xcursor(CURSORS_DIR / name, frames)
        for al in aliases:
            link = CURSORS_DIR / al
            if not link.exists():
                link.symlink_to(name)

    (OUT_ROOT / "index.theme").write_text(
        f"[Icon Theme]\nName={THEME_NAME}\nComment=Persona 5 Royal Phantom Edition animated comic cursor\nInherits=Bibata-Modern-Ice\n"
    )
    (OUT_ROOT / "cursor.theme").write_text(f"[Icon Theme]\nName={THEME_NAME}\n")

    # Compile native Hyprcursor pack from the generated XCursor theme!
    extracted = WORK / "extracted"
    if extracted.exists():
        shutil.rmtree(extracted)
    subprocess.run(["hyprcursor-util", "--extract", str(OUT_ROOT), "--output", str(extracted)], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    ext_dir = extracted / f"extracted_{THEME_NAME}"
    if ext_dir.is_dir():
        compiled = WORK / "compiled"
        if compiled.exists():
            shutil.rmtree(compiled)
        subprocess.run(["hyprcursor-util", "--create", str(ext_dir), "--output", str(compiled)], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        comp_dir = compiled / f"theme_{THEME_NAME}"
        if (comp_dir / "hyprcursors").is_dir():
            shutil.copytree(comp_dir / "hyprcursors", OUT_ROOT / "hyprcursors", dirs_exist_ok=True)
            if (comp_dir / "manifest.hl").is_file():
                shutil.copy2(comp_dir / "manifest.hl", OUT_ROOT / "manifest.hl")
            print("Compiled native Hyprcursor + XCursor theme at", OUT_ROOT)
            return
    print("Generated XCursor theme at", OUT_ROOT)


if __name__ == "__main__":
    main()
