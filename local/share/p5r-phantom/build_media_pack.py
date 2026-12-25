#!/usr/bin/env python3
"""Rebuild ultra-crisp native 1920x1080 wallpapers (Pin 2 default HD), pixel-locked live loops, and clean opaque cut-in art."""
import math
import subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HOME = Path.home()
BRAIN = HOME / ".gemini/antigravity-cli/brain/15f5cfc5-6819-446d-9946-a20a26fa1c62"
PICS = HOME / "Pictures/P5R-Phantom"
VIDS = HOME / "Videos/P5R-Phantom"
ASSETS = HOME / ".local/share/p5r-phantom/assets"
PICS.mkdir(parents=True, exist_ok=True)
VIDS.mkdir(parents=True, exist_ok=True)
ASSETS.mkdir(parents=True, exist_ok=True)

W, H = 1920, 1080


def draw_star(draw: ImageDraw.ImageDraw, cx: float, cy: float, r_out: float, r_in: float,
              points: int, angle_deg: float, fill, outline=None):
    pts = []
    for i in range(points * 2):
        a = math.radians(angle_deg + i * (180.0 / points))
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    draw.polygon(pts, fill=fill, outline=outline)


def upscale_pin2_hd() -> Image.Image:
    """Super-crisp 1920x1080 upscale of the 2nd Pinterest link (Ann Takamaki P5R PS4 Dynamic Theme) using ffmpeg Lanczos + CAS."""
    src = PICS / "ref-panther-pin2.jpg"
    tmp = PICS / "_pin2_hd_tmp.png"
    # ffmpeg Lanczos + Contrast Adaptive Sharpening (cas) + subtle unsharp for crisp anime cel lines at exact 1920x1080
    subprocess.run([
        "ffmpeg", "-y", "-i", str(src),
        "-vf", "scale=1920:1080:flags=lanczos+accurate_rnd+full_chroma_int,cas=strength=0.65,unsharp=5:5:0.55:5:5:0.0,eq=contrast=1.06:saturation=1.08",
        "-frames:v", "1", str(tmp)
    ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    im = Image.open(tmp).convert("RGB")
    tmp.unlink(missing_ok=True)
    return im


def fit_1080p_crisp(path: Path) -> Image.Image:
    tmp = PICS / "_fit_tmp.png"
    subprocess.run([
        "ffmpeg", "-y", "-i", str(path),
        "-vf", "scale=1920:1080:force_original_aspect_ratio=increase:flags=lanczos,crop=1920:1080,cas=strength=0.35",
        "-frames:v", "1", str(tmp)
    ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    im = Image.open(tmp).convert("RGB")
    tmp.unlink(missing_ok=True)
    return im


def build_clean_cutin_banner():
    """Build a crisp, 100% opaque Persona 5 Royal Calling Card / Phantom Crest cut-in graphic (640x160) — zero messy crop or bleed."""
    cw, ch = 640, 160
    im = Image.new("RGBA", (cw, ch), (8, 8, 10, 255))
    d = ImageDraw.Draw(im)

    # Dramatic diagonal crimson & panther-magenta comic speed-stripes on right side
    d.polygon([(290, 0), (640, 0), (640, 160), (220, 160)], fill=(230, 0, 18, 255))
    d.polygon([(350, 0), (410, 0), (340, 160), (280, 160)], fill=(230, 0, 92, 255))
    d.polygon([(465, 0), (492, 0), (422, 160), (395, 160)], fill=(8, 8, 10, 255))
    d.polygon([(520, 0), (534, 0), (464, 160), (450, 160)], fill=(250, 250, 250, 230))

    # Crisp halftone dots on the matte-black left half
    for y in range(10, ch, 10):
        for x in range(10, 310, 10):
            d.ellipse((x - 1.5, y - 1.5, x + 1.5, y + 1.5), fill=(250, 250, 250, 24))

    # Composite the iconic crisp flaming Phantom Thieves Top Hat emblem from our custom Phantom-Lock artwork cleanly on the right!
    lock = Image.open(BRAIN / "phantom_lock_1798187852013.jpg").convert("RGB")
    lw, lh = lock.size
    hat = lock.crop((int(lw * 0.64), int(lh * 0.43), int(lw * 0.96), int(lh * 0.97)))
    hat = hat.resize((220, 160), Image.Resampling.LANCZOS).convert("RGBA")
    # Slanted mask so hat integrates diagonally into the right half with razor edge
    mask = Image.new("L", (220, 160), 0)
    md = ImageDraw.Draw(mask)
    md.polygon([(46, 0), (220, 0), (220, 160), (0, 160)], fill=255)
    im.paste(hat, (420, 0), mask)

    # Crisp white diagonal slash separator & golden Phantom stars
    d2 = ImageDraw.Draw(im)
    d2.polygon([(460, 0), (470, 0), (424, 160), (414, 160)], fill=(250, 250, 250, 255))
    draw_star(d2, 378, 36, 20, 8, 5, -16, fill=(247, 201, 72, 255), outline=(8, 8, 10, 255))
    draw_star(d2, 338, 124, 13, 5, 4, 12, fill=(250, 250, 250, 255))

    im.convert("RGB").save(ASSETS / "cutin-banner.png")


def render_pixel_sharp_live_mp4(still_rgb: Image.Image, out_mp4: Path, style: str):
    """Pixel-locked 1920x1080@30fps seamless loop (CRF 15) — zero image blur/drift, crisp twinkling P5R sparkles & subtle aura."""
    fps = 30
    secs = 8
    total_frames = fps * secs
    base_rgba = still_rgb.convert("RGBA")

    particles = []
    for i in range(20):
        seed = (i * 137.508) % 360.0
        px = (i * 103 + 75) % W
        py = (i * 67 + 50) % H
        size = 7 + (i % 4) * 4
        kind = "star4" if (style in ("pin2", "panther") or i % 2 == 0) else "star5"
        if style in ("pin2", "panther"):
            color = (250, 250, 250, 225) if i % 2 == 0 else ((247, 201, 72, 215) if i % 3 == 0 else (255, 70, 140, 200))
        else:
            color = (247, 201, 72, 215) if i % 4 == 0 else ((230, 0, 18, 200) if i % 2 == 0 else (250, 250, 250, 215))
        particles.append((px, py, size, kind, color, seed, 1 + (i % 2)))

    cmd = [
        "ffmpeg", "-y",
        "-f", "rawvideo", "-vcodec", "rawvideo",
        "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(fps),
        "-i", "-",
        "-c:v", "libx264", "-preset", "medium", "-crf", "15",
        "-pix_fmt", "yuv420p", "-movflags", "+faststart",
        "-g", "60",
        str(out_mp4),
    ]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    for f in range(total_frames):
        t = (f / total_frames) * (2.0 * math.pi)
        u = f / total_frames
        overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)

        # Gentle twinkling P5R 4-point & 5-point comic sparkles drifting cleanly without blurring the crisp 1080p art
        for (bx, by, sz, kind, col, seed, spd) in particles:
            cx = (bx + u * spd * 144.0) % W
            cy = (by - u * spd * 81.0) % H
            twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 2.0 + math.radians(seed)))
            cur_r = sz * (0.70 + 0.40 * twinkle)
            c = (col[0], col[1], col[2], int(col[3] * twinkle))
            rot = seed + u * 90.0 * (1 if spd == 1 else -1)
            if kind == "star4":
                draw_star(d, cx, cy, cur_r * 1.35, cur_r * 0.20, 4, rot, fill=c)
            else:
                draw_star(d, cx, cy, cur_r, cur_r * 0.42, 5, rot, fill=c)

        comp = Image.alpha_composite(base_rgba, overlay).convert("RGB")
        proc.stdin.write(comp.tobytes())

    proc.stdin.close()
    if proc.wait() != 0:
        raise RuntimeError(f"ffmpeg failed for {out_mp4}")
    print(f"Rendered crisp 1080p live wallpaper: {out_mp4} ({out_mp4.stat().st_size // 1024} KiB)")


def main():
    print("Upscaling Pin 2 (Ann Takamaki P5R PS4 Theme) to ultra-crisp 1920x1080...")
    pin2_hd = upscale_pin2_hd()
    pin2_hd.save(PICS / "Panther-Pin2-HD.jpg", quality=98)

    panther_custom = fit_1080p_crisp(BRAIN / "panther_comic_1798187856894.jpg")
    panther_custom.save(PICS / "Panther-Comic.jpg", quality=98)

    moon_custom = fit_1080p_crisp(BRAIN / "metaverse_tokyo_wallpaper_1798187855047.jpg")
    moon_custom.save(PICS / "Metaverse-Tokyo.jpg", quality=98)

    print("Building clean opaque Calling Card cut-in graphic...")
    build_clean_cutin_banner()

    print("Encoding ultra-sharp pixel-locked 1080p30 CRF-15 live wallpapers...")
    render_pixel_sharp_live_mp4(pin2_hd, VIDS / "Panther-Pin2-HD.mp4", "pin2")
    render_pixel_sharp_live_mp4(panther_custom, VIDS / "Panther-Comic.mp4", "panther")
    render_pixel_sharp_live_mp4(moon_custom, VIDS / "Metaverse-Tokyo.mp4", "moon")
    print("Done!")


if __name__ == "__main__":
    main()
