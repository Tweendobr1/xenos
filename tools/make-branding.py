#!/usr/bin/env python3
"""Generate the XENos "Crimson Shard" brand artwork from scratch.

Usage (from anywhere):
    python tools/make-branding.py [all|art|calamares|plymouth]

Requires Pillow (pip install pillow). Fonts: Arial (arialbd.ttf/arial.ttf) on
Windows; DejaVu Sans as a fallback on Linux.
"""
import os
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "config"

ACCENT = (225, 29, 46)        # #e11d2e
ACCENT_HI = (255, 73, 90)     # #ff495a
ACCENT_DEEP = (140, 13, 28)   # #8c0d1c
TEXT = (255, 244, 245)

FONT_CANDIDATES_BOLD = [
    r"C:\Windows\Fonts\arialbd.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/liberation-sans/LiberationSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
]
FONT_CANDIDATES_REG = [
    r"C:\Windows\Fonts\arial.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/TTF/DejaVuSans.ttf",
    "/usr/share/fonts/liberation-sans/LiberationSans-Regular.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
]


def _first_existing(paths):
    for p in paths:
        if os.path.exists(p):
            return p
    raise FileNotFoundError("No usable font found: " + ", ".join(paths))


FONT_BOLD_PATH = _first_existing(FONT_CANDIDATES_BOLD)
FONT_REG_PATH = _first_existing(FONT_CANDIDATES_REG)


def font(path, size):
    return ImageFont.truetype(path, size)


def vgrad(w, h, top, bot):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(round(top[i] + (bot[i] - top[i]) * t) for i in range(3))
        d.line((0, y, w, y), fill=c)
    return img


def radial_glow(w, h, cx, cy, r, color, strength):
    """Soft radial glow, computed at 1/4 resolution and upscaled."""
    sw, sh = max(1, w // 4), max(1, h // 4)
    small = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    px = small.load()
    scx, scy, sr = cx / 4.0, cy / 4.0, r / 4.0
    for y in range(sh):
        dy = y - scy
        for x in range(sw):
            d = ((x - scx) ** 2 + dy * dy) ** 0.5
            if d < sr:
                t = 1.0 - d / sr
                a = int(strength * (t ** 2.2))
                if a > 0:
                    px[x, y] = color + (a,)
    return small.resize((w, h), Image.BICUBIC)


def paste_poly(img, pts, c_top, c_bot, opacity=255):
    """Fill a polygon with a vertical gradient."""
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    x0 = max(0, int(min(xs)))
    y0 = max(0, int(min(ys)))
    x1 = min(img.width, int(max(xs)) + 1)
    y1 = min(img.height, int(max(ys)) + 1)
    if x1 <= x0 or y1 <= y0:
        return
    w, h = x1 - x0, y1 - y0
    grad = vgrad(w, h, c_top, c_bot).convert("RGBA")
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon([(x - x0, y - y0) for x, y in pts], fill=opacity)
    img.alpha_composite(
        Image.composite(grad, Image.new("RGBA", (w, h), (0, 0, 0, 0)), mask),
        (x0, y0),
    )


def x_polys(x, y, w, h):
    """Two crossing shards forming the angular X mark."""
    back = [(x + 0.70 * w, y), (x + 0.98 * w, y),
            (x + 0.30 * w, y + h), (x + 0.02 * w, y + h)]
    front = [(x + 0.02 * w, y), (x + 0.30 * w, y),
             (x + 0.98 * w, y + h), (x + 0.70 * w, y + h)]
    return back, front


def draw_x(img, x, y, w, h, glow=True, glow_strength=110, glow_blur=42,
           front_top=ACCENT_HI, front_bot=(196, 18, 36),
           back_top=(196, 18, 36), back_bot=ACCENT_DEEP, opacity=255):
    back, front = x_polys(x, y, w, h)
    if glow:
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.polygon(back, fill=(255, 50, 70, glow_strength))
        d.polygon(front, fill=(255, 50, 70, glow_strength))
        layer = layer.filter(ImageFilter.GaussianBlur(glow_blur))
        img.alpha_composite(layer)
    paste_poly(img, back, back_top, back_bot, opacity)
    paste_poly(img, front, front_top, front_bot, opacity)


def spaced_width(text, f, spacing):
    return sum(f.getlength(c) for c in text) + spacing * (len(text) - 1)


def draw_spaced(img, x, baseline, text, f, fill, spacing=0, anchor="l"):
    d = ImageDraw.Draw(img)
    total = spaced_width(text, f, spacing)
    if anchor == "m":
        x -= total / 2
    elif anchor == "r":
        x -= total
    cx = x
    for ch in text:
        d.text((cx, baseline), ch, font=f, fill=fill, anchor="ls")
        cx += f.getlength(ch) + spacing
    return total


def save_png(img, rel_path):
    path = CONFIG / rel_path
    path.parent.mkdir(parents=True, exist_ok=True)
    if img.mode == "RGBA":
        img.save(path, "PNG", optimize=True)
    else:
        img.convert("RGB").save(path, "PNG", optimize=True)
    print(f"wrote {rel_path} ({img.size[0]}x{img.size[1]})")


# ===========================================================================
# Desktop wallpaper 1920x1080
# ===========================================================================
def make_wallpaper():
    w, h = 1920, 1080
    img = vgrad(w, h, (11, 4, 7), (30, 7, 13)).convert("RGBA")
    img.alpha_composite(radial_glow(w, h, 960, 520, 760, (176, 22, 40), 135))
    img.alpha_composite(radial_glow(w, h, 350, 980, 520, (92, 14, 24), 80))

    # Giant ghost X across the canvas (very low opacity)
    draw_x(img, 170, -210, 1580, 1500, glow=False, opacity=26,
           front_top=(210, 30, 48), front_bot=(130, 16, 30),
           back_top=(160, 22, 38), back_bot=(90, 10, 20))

    # Fine diagonal hatch lines
    hatch = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hatch)
    for x in range(-h, w, 86):
        hd.line((x, h, x + h, 0), fill=(255, 80, 96, 11), width=1)
    img.alpha_composite(hatch)

    # Hero emblem
    draw_x(img, 960 - 92, 152, 184, 208, glow=True, glow_strength=120, glow_blur=38)

    f_big = font(FONT_BOLD_PATH, 168)
    draw_spaced(img, 960, 560, "XENOS", f_big, TEXT + (255,), spacing=26, anchor="m")

    f_lin = font(FONT_BOLD_PATH, 46)
    draw_spaced(img, 960, 632, "LINUX", f_lin, ACCENT_HI + (255,), spacing=22, anchor="m")

    # Divider with faded ends
    seg = Image.new("RGBA", (432, 3), (0, 0, 0, 0))
    sp = seg.load()
    for x in range(432):
        a = int(255 * (1 - abs(x - 216) / 216) ** 0.7)
        for y in range(3):
            sp[x, y] = ACCENT + (a,)
    img.alpha_composite(seg, (960 - 216, 676))

    f_tag = font(FONT_REG_PATH, 24)
    draw_spaced(img, 960, 736, "ARCH LINUX   •   KDE PLASMA   •   XENOS SETUP",
                f_tag, (216, 164, 171, 255), spacing=4, anchor="m")

    # Small corner labels
    f_small = font(FONT_BOLD_PATH, 15)
    draw_spaced(img, 54, 56, "XENOS LINUX", f_small, (150, 66, 76, 220), spacing=4)
    draw_spaced(img, w - 54, 56, "ROLLING  •  2026.12", f_small, (150, 66, 76, 220),
                spacing=4, anchor="r")

    save_png(img, "art/wallpaper.png")


# ===========================================================================
# GRUB background 1920x1080
# ===========================================================================
def make_grub():
    w, h = 1920, 1080
    img = vgrad(w, h, (10, 4, 7), (32, 7, 13)).convert("RGBA")
    img.alpha_composite(radial_glow(w, h, 1550, 620, 900, (150, 18, 34), 95))
    hatch = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hatch)
    for x in range(-h, w, 92):
        hd.line((x, h, x + h, 0), fill=(255, 80, 96, 9), width=1)
    img.alpha_composite(hatch)

    # Huge X mark on the right
    draw_x(img, 1135, 160, 640, 740, glow=True, glow_strength=80, glow_blur=60,
           front_top=(214, 28, 46), front_bot=(148, 15, 30),
           back_top=(148, 16, 30), back_bot=(88, 10, 20), opacity=235)

    # Top-left lockup
    draw_x(img, 112, 92, 56, 64, glow=True, glow_strength=100, glow_blur=18)
    f_brand = font(FONT_BOLD_PATH, 42)
    draw_spaced(img, 188, 136, "XENOS", f_brand, TEXT + (255,), spacing=7)
    f_lin = font(FONT_BOLD_PATH, 17)
    draw_spaced(img, 191, 162, "LINUX", f_lin, ACCENT_HI + (255,), spacing=9)

    # Accent bar
    bar = Image.new("RGBA", (360, 3), (0, 0, 0, 0))
    bp = bar.load()
    for x in range(360):
        a = int(235 * (1 - x / 360) ** 0.8)
        for y in range(3):
            bp[x, y] = ACCENT + (a,)
    img.alpha_composite(bar, (112, 186))

    f_foot = font(FONT_REG_PATH, 18)
    draw_spaced(img, 114, 1014, "ARCH LINUX   •   KDE PLASMA   •   XENOS SETUP",
                f_foot, (158, 92, 101, 210), spacing=3)

    save_png(img, "art/grub-background.png")


# ===========================================================================
# Plymouth logo 640x320 (transparent)
# ===========================================================================
def make_plymouth():
    w, h = 640, 320
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    f_brand = font(FONT_BOLD_PATH, 92)
    f_lin = font(FONT_BOLD_PATH, 30)
    sw = spaced_width("XENOS", f_brand, 9)
    emb_w, emb_h = 104, 122
    gap = 26
    total = emb_w + gap + sw
    x0 = (w - total) // 2
    emb_y = (h - emb_h) // 2 - 6
    draw_x(img, x0, emb_y, emb_w, emb_h, glow=True, glow_strength=90, glow_blur=16)
    tx = x0 + emb_w + gap
    draw_spaced(img, tx, emb_y + emb_h - 44, "XENOS", f_brand, TEXT + (255,), spacing=9)
    draw_spaced(img, tx + 4, emb_y + emb_h - 2, "LINUX", f_lin, ACCENT_HI + (255,), spacing=13)
    save_png(img, "plymouth/logo.png")


# ===========================================================================
# Calamares logo 512x512 (rounded badge with X mark)
# ===========================================================================
def make_cala_logo():
    s = 512
    bg = vgrad(s, s, (24, 8, 13), (58, 10, 19)).convert("RGBA")
    bg.alpha_composite(radial_glow(s, s, 256, 250, 330, (190, 24, 42), 150))
    paste_poly(bg, [(330, -20), (470, -20), (210, 540), (70, 540)],
               (255, 80, 96), (160, 20, 38), opacity=30)

    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle((6, 6, s - 7, s - 7), radius=96, fill=255)
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    out.paste(bg, (0, 0), mask)

    border = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bd = ImageDraw.Draw(border)
    bd.rounded_rectangle((18, 18, s - 19, s - 19), radius=86, outline=ACCENT + (210,), width=5)
    bd.rounded_rectangle((18, 18, s - 19, s - 19), radius=86, outline=(255, 130, 142, 70), width=2)
    out.alpha_composite(border)

    draw_x(out, 256 - 138, 256 - 162, 276, 324, glow=True, glow_strength=120, glow_blur=30)
    save_png(out, "archiso/airootfs/usr/share/calamares/branding/xenos/logo.png")


# ===========================================================================
# Calamares welcome 900x420
# ===========================================================================
def make_welcome():
    w, h = 900, 420
    img = vgrad(w, h, (13, 4, 8), (40, 8, 15)).convert("RGBA")
    img.alpha_composite(radial_glow(w, h, 760, 130, 480, (170, 20, 38), 125))
    draw_x(img, 610, 16, 350, 400, glow=False, opacity=55,
           front_top=(230, 34, 52), front_bot=(140, 16, 30),
           back_top=(180, 24, 40), back_bot=(100, 12, 22))
    paste_poly(img, [(470, 0), (505, 0), (900, 310), (900, 350)],
               (255, 90, 104), (170, 20, 38), opacity=28)

    draw_x(img, 56, 74, 102, 114, glow=True, glow_strength=110, glow_blur=22)
    f_brand = font(FONT_BOLD_PATH, 74)
    draw_spaced(img, 184, 146, "XENOS", f_brand, TEXT + (255,), spacing=8)
    f_lin = font(FONT_BOLD_PATH, 26)
    draw_spaced(img, 188, 188, "LINUX", f_lin, ACCENT_HI + (255,), spacing=11)

    d = ImageDraw.Draw(img)
    for x in range(56, 380):
        a = int(255 * (1 - (x - 56) / 324) ** 0.8)
        d.line((x, 222, x, 225), fill=ACCENT + (a,))

    f_tag = font(FONT_REG_PATH, 22)
    d.text((58, 274), "A clean Arch Linux system with the KDE Plasma desktop.",
           font=f_tag, fill=(234, 208, 212, 255), anchor="ls")
    f_sub = font(FONT_BOLD_PATH, 16)
    draw_spaced(img, 58, 326, "ARCH LINUX   •   KDE PLASMA   •   XENOS SETUP",
                f_sub, (214, 118, 129, 255), spacing=3)
    save_png(img, "archiso/airootfs/usr/share/calamares/branding/xenos/welcome.png")


# ===========================================================================
# Calamares banner 920x128
# ===========================================================================
def make_banner():
    w, h = 920, 128
    img = vgrad(w, h, (34, 8, 15), (15, 5, 9)).convert("RGBA")
    img.alpha_composite(radial_glow(w, h, 110, 60, 260, (170, 20, 38), 80))
    for i, x in enumerate((690, 745, 800)):
        paste_poly(img, [(x, 0), (x + 26, 0), (x - 42, 128), (x - 68, 128)],
                   (255, 74, 92), (150, 18, 34), opacity=38 - i * 9)

    draw_x(img, 42, 31, 54, 60, glow=True, glow_strength=110, glow_blur=16)
    f_brand = font(FONT_BOLD_PATH, 54)
    bw = draw_spaced(img, 116, 83, "XENOS", f_brand, TEXT + (255,), spacing=7)
    f_lin = font(FONT_BOLD_PATH, 22)
    draw_spaced(img, 116 + bw + 14, 86, "LINUX", f_lin, ACCENT_HI + (255,), spacing=8)

    d = ImageDraw.Draw(img)
    d.rectangle((42, 108, 878, 111), fill=ACCENT + (255,))
    d.rectangle((42, 108, 250, 111), fill=ACCENT_HI + (255,))
    save_png(img, "archiso/airootfs/usr/share/calamares/branding/xenos/banner.png")


GROUPS = {
    "art": [make_wallpaper, make_grub],
    "calamares": [make_cala_logo, make_welcome, make_banner],
    "plymouth": [make_plymouth],
}


def main():
    requested = sys.argv[1:] or ["all"]
    if "all" in requested:
        funcs = [f for g in GROUPS.values() for f in g]
    else:
        funcs = []
        for name in requested:
            if name not in GROUPS:
                sys.exit(f"unknown group: {name} (use all|art|calamares|plymouth)")
            funcs.extend(GROUPS[name])
    for fn in funcs:
        fn()


if __name__ == "__main__":
    main()
