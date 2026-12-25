#!/usr/bin/env python3
"""Build Persona 5 Royal 'TAKE YOUR TIME' Plymouth Boot Animation pack (24 crisp PNG frames + script + installer)."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HOME = Path.home()
BRAIN = HOME / ".gemini/antigravity-cli/brain/15f5cfc5-6819-446d-9946-a20a26fa1c62"
PLY = HOME / ".local/share/p5r-phantom/plymouth/p5r-take-your-time"
PLY.mkdir(parents=True, exist_ok=True)


def draw_star(d, cx, cy, r_out, r_in, n, deg, fill):
    pts = []
    for i in range(n * 2):
        a = math.radians(deg + i * (180.0 / n))
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(pts, fill=fill)


def build():
    # Extract crisp flaming Phantom Thieves Top Hat emblem from Phantom-Lock
    lock = Image.open(BRAIN / "phantom_lock_1798187852013.jpg").convert("RGB")
    lw, lh = lock.size
    hat = lock.crop((int(lw * 0.65), int(lh * 0.44), int(lw * 0.96), int(lh * 0.96)))
    hat = hat.resize((220, 220), Image.Resampling.LANCZOS).convert("RGBA")
    # Circular jagged medallion mask
    mask = Image.new("L", (220, 220), 0)
    ImageDraw.Draw(mask).ellipse((6, 6, 214, 214), fill=255)
    emblem = Image.new("RGBA", (220, 220), (0, 0, 0, 0))
    emblem.paste(hat, (0, 0), mask)

    try:
        font_big = ImageFont.truetype("/usr/share/fonts/TTF/OpenSans-ExtraBold.ttf", 40)
        font_sub = ImageFont.truetype("/usr/share/fonts/TTF/OpenSans-Bold.ttf", 16)
    except OSError:
        font_big = ImageFont.load_default()
        font_sub = ImageFont.load_default()

    W, H = 560, 340
    for f in range(24):
        t = (f / 24.0) * 2.0 * math.pi
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        cx, cy = W // 2, 130

        # Pulsing crimson starburst ring behind Phantom Hat
        outer_r = 114 + 8 * math.sin(t)
        draw_star(d, cx, cy, outer_r + 8, 92, 12, f * 7.5, (250, 250, 250, 255))
        draw_star(d, cx, cy, outer_r, 84, 12, f * 7.5, (230, 0, 18, 255))

        # Subtle rocking Phantom Hat medallion
        rot_emblem = emblem.rotate(5.0 * math.sin(t), resample=Image.Resampling.BICUBIC)
        im.alpha_composite(rot_emblem, (cx - 110, cy - 110))

        # Orbiting Showtime Gold 5-point star
        ox = cx + math.cos(t) * 136
        oy = cy + math.sin(t) * 110
        draw_star(d, ox, oy, 18, 7, 5, f * 15, (247, 201, 72, 255))

        # Iconic slanted crimson "TAKE YOUR TIME" comic ribbon below
        d.polygon([(58, 258), (508, 242), (496, 314), (46, 330)], fill=(250, 250, 250, 255))
        d.polygon([(64, 264), (500, 249), (490, 308), (54, 323)], fill=(230, 0, 18, 255))
        d.polygon([(64, 264), (92, 263), (82, 322), (54, 323)], fill=(8, 8, 10, 255))

        d.text((104, 263), "TAKE YOUR TIME", font=font_big, fill=(250, 250, 250, 255))
        dots = "." * ((f // 6) + 1)
        d.text((220, 322), f"INFILTRATING{dots}", font=font_sub, fill=(247, 201, 72, 255))

        im.save(PLY / f"frame-{f:02d}.png")

    (PLY / "p5r-take-your-time.plymouth").write_text(
        "[Plymouth Theme]\n"
        "Name=Persona 5 Royal - Take Your Time\n"
        "Description=Persona 5 Royal Phantom Thieves boot splash animation\n"
        "ModuleName=script\n\n"
        "[script]\n"
        "ImageDir=/usr/share/plymouth/themes/p5r-take-your-time\n"
        "ScriptFile=/usr/share/plymouth/themes/p5r-take-your-time/p5r-take-your-time.script\n"
    )

    (PLY / "p5r-take-your-time.script").write_text(
        "Window.SetBackgroundTopColor(0.031, 0.031, 0.039);\n"
        "Window.SetBackgroundBottomColor(0.031, 0.031, 0.039);\n\n"
        "for (i = 0; i < 24; i++) {\n"
        "    if (i < 10) idx = \"0\" + i; else idx = \"\" + i;\n"
        "    frames[i] = Image(\"frame-\" + idx + \".png\");\n"
        "}\n\n"
        "sprite = Sprite();\n"
        "sprite.SetX(Window.GetWidth() / 2 - frames[0].GetWidth() / 2);\n"
        "sprite.SetY(Window.GetHeight() / 2 - frames[0].GetHeight() / 2);\n\n"
        "tick = 0;\n"
        "fun refresh_callback() {\n"
        "    tick++;\n"
        "    sprite.SetImage(frames[Math.Int(tick / 2) % 24]);\n"
        "}\n"
        "Plymouth.SetRefreshFunction(refresh_callback);\n"
    )

    installer = HOME / ".local/share/p5r-phantom/install-plymouth.sh"
    installer.write_text(
        "#!/bin/sh\n"
        "set -eu\n"
        "echo 'Installing Persona 5 Royal \"TAKE YOUR TIME\" Plymouth boot splash...'\n"
        "sudo rm -rf /usr/share/plymouth/themes/p5r-take-your-time\n"
        "sudo cp -a /home/chivda/.local/share/p5r-phantom/plymouth/p5r-take-your-time /usr/share/plymouth/themes/\n"
        "sudo plymouth-set-default-theme -R p5r-take-your-time\n"
        "echo 'Done! Reboot to see Persona 5 Royal TAKE YOUR TIME on boot.'\n"
    )
    installer.chmod(0o755)
    print("Built 24-frame TAKE YOUR TIME Plymouth theme & installer at", PLY)


if __name__ == "__main__":
    build()
