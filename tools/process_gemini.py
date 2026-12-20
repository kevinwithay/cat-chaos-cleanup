#!/usr/bin/env python3
"""Process raw Gemini web outputs (Chrome -> Gemini, downloaded JPEGs) into final game PNGs.

Run: python3 tools/process_gemini.py
Reads:  assets/gemini/raw/*_raw.jpg
Writes: assets/gemini/<manifest target>.png at the exact manifest size
Then run: python3 tools/apply_assets.py   (flips active paths + status in the manifest)
"""
from __future__ import annotations
import os, sys, json, math
from collections import deque
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "assets", "gemini", "raw")
OUT = os.path.join(ROOT, "assets", "gemini")
FONT_DIR = os.path.join(ROOT, "assets", "fonts")
INK = (46, 34, 56)
CREAM = (255, 243, 214)
VANILLA = (255, 251, 233)
KEY = (255, 0, 255)

def pixel_font(size, weight=700):
    f = ImageFont.truetype(os.path.join(FONT_DIR, "PixelifySans.ttf"), int(size))
    try:
        f.set_variation_by_axes([min(700, max(400, weight))])
    except Exception:
        pass
    return f

def load_raw(name):
    p = os.path.join(RAW, name + "_raw.jpg")
    im = Image.open(p).convert("RGB")
    return im

def remove_flat_bg(im, thresh=34, seeds=None):
    """Flood-fill the flat cream background from the borders, returning RGBA with soft-clean edges."""
    rgb = im.copy()
    w, h = rgb.size
    seeds = seeds or [(2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3), (w // 2, 2), (w // 2, h - 3), (2, h // 2), (w - 3, h // 2)]
    for xy in seeds:
        if rgb.getpixel(xy) != KEY:
            ImageDraw.floodfill(rgb, xy, KEY, thresh=thresh)
    arr = rgb.load()
    alpha = Image.new("L", (w, h), 255)
    ap = alpha.load()
    for y in range(h):
        for x in range(w):
            if arr[x, y] == KEY:
                ap[x, y] = 0
    # clean one-pixel JPEG halo around the cutout: if a pixel touches transparency and is near the key colour family, clear it
    out = im.convert("RGBA")
    out.putalpha(alpha)
    return out

def bbox_alpha(im):
    return im.getchannel("A").getbbox()

def fit_center(rgba, target_w, target_h, box_w, box_h, y_bias=0.0, refine_nearest=False):
    bbox = bbox_alpha(rgba)
    if bbox is None:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    crop = rgba.crop(bbox)
    scale = min(box_w / crop.width, box_h / crop.height)
    nw, nh = max(1, int(round(crop.width * scale))), max(1, int(round(crop.height * scale)))
    resample = Image.NEAREST if refine_nearest else Image.LANCZOS
    crop = crop.resize((nw, nh), resample)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    x = (target_w - nw) // 2
    y = int((target_h - nh) * 0.5 + y_bias)
    canvas.alpha_composite(crop, (x, y))
    return canvas

def add_ground_shadow(canvas, bottom_y, width=380):
    """Subtle stepped pixel shadow ellipse at the cat's feet (kept under the sprite)."""
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx = canvas.width // 2
    for (dy, ww, alpha) in [(10, width, 12), (0, int(width * 0.78), 20), (-10, int(width * 0.5), 24)]:
        d.rounded_rectangle((cx - ww // 2, bottom_y + dy - 10, cx + ww // 2, bottom_y + dy + 10), radius=10, fill=(46, 34, 56, alpha))
    out = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    out.alpha_composite(layer)
    out.alpha_composite(canvas)
    return out

def stepped_corner_mask(w, h, low=(120, 80), radius=6):
    m = Image.new("L", low, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, low[0] - 1, low[1] - 1), radius=radius, fill=255)
    return m.resize((w, h), Image.NEAREST)

def rounded_card_mask(w, h, low, radius):
    m = Image.new("L", low, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, low[0] - 1, low[1] - 1), radius=radius, fill=255)
    return m.resize((w, h), Image.NEAREST)

# ------------------------------------------------------------------ cats
CAT_SPECS = [("cat_kairi", 34), ("cat_flash", 30), ("cat_yoongi", 30)]

def process_cats():
    results = {}
    for name, thresh in CAT_SPECS:
        raw = load_raw(name)
        rgba = remove_flat_bg(raw, thresh=thresh)
        # Erode edge halo: keep alpha, but any semi-isolated cream pixel just outside dark outline gets removed by a light 3x3 majority pass
        a = rgba.getchannel("A")
        # threshold alpha to hard pixel edges (no soft 1px halo)
        a = a.point(lambda v: 255 if v > 140 else 0)
        rgba.putalpha(a)
        canvas = fit_center(rgba, 768, 768, 690, 690, y_bias=8)
        canvas = add_ground_shadow(canvas, 728, 360 if name == "cat_kairi" else 390)
        out = os.path.join(OUT, name + ".png")
        canvas.save(out)
        results[name] = canvas
        print("  cat", name, "->", os.path.relpath(out, ROOT), canvas.size)
    return results

# ------------------------------------------------------------------ logo
def process_logo():
    raw = load_raw("logo_title")
    rgba = remove_flat_bg(raw, thresh=32)
    a = rgba.getchannel("A").point(lambda v: 255 if v > 140 else 0)
    rgba.putalpha(a)
    canvas = fit_center(rgba, 1200, 600, 1130, 560, y_bias=4)
    out = os.path.join(OUT, "logo_title.png")
    canvas.save(out)
    print("  logo ->", os.path.relpath(out, ROOT), canvas.size)

# ------------------------------------------------------------------ room + celebration
def process_scene(name, target=(960, 640)):
    raw = load_raw(name)
    w, h = target
    # 2496x1664 is exactly 3:2, so resize straight to 960x640
    im = raw.resize((w, h), Image.LANCZOS).convert("RGBA")
    mask = stepped_corner_mask(w, h, (120, 80), 6)
    im.putalpha(mask)
    out = os.path.join(OUT, name + ".png")
    im.save(out)
    print("  scene", name, "->", os.path.relpath(out, ROOT), im.size)

# ------------------------------------------------------------------ derived reveals
def process_reveals(cats):
    specs = [
        ("reveal_kairi", "cat_kairi", "Kairi's Sock Stash", (255, 231, 168), (255, 212, 92)),
        ("reveal_yoongi", "cat_yoongi", "Yoongi's Bubble Nap", (185, 226, 255), (124, 199, 255)),
        ("reveal_flash", "cat_flash", "Flash's Studio Party", (212, 190, 255), (183, 155, 255)),
    ]
    for rid, cat_name, title, bg, accent in specs:
        w = h = 768
        # author the backdrop at half res and pixel-upscale 2x for crisp hi-bit dither dots
        low = Image.new("RGB", (384, 384), bg)
        d = ImageDraw.Draw(low)
        # 16-bit checker dither band at top
        for y in range(0, 120, 8):
            for x in range(0, 384, 8):
                if (x // 8 + y // 8) % 2 == 0 and (y < 48 or (x // 8) % 2 == 0):
                    d.rectangle((x, y, x + 8, y + 8), fill=tuple(min(255, c + 18) for c in bg))
        # big pale sun circle
        d.ellipse((72, 50, 312, 290), fill=tuple(min(255, c + 34) for c in bg))
        # pattern dots in corners
        for gy in range(24, 340, 42):
            for gx in range(24 + ((gy // 42) % 2) * 21, 384, 42):
                if 70 < gx < 320 and 70 < gy < 290:
                    continue
                d.rectangle((gx - 5, gy - 5, gx + 5, gy + 5), fill=tuple(min(255, c + 40) for c in bg))
        # confetti pixels
        import random
        rng = random.Random(rid)
        for _ in range(22):
            x = rng.choice([rng.randint(18, 80), rng.randint(300, 366)])
            y = rng.randint(24, 290)
            col = rng.choice([(255, 122, 138), (255, 200, 61), (127, 227, 192), (124, 199, 255), (183, 155, 255), (255, 251, 233)])
            d.rectangle((x, y, x + 12, y + 12), fill=col, outline=INK, width=3)
        bg_img = low.resize((w, h), Image.NEAREST).convert("RGBA")
        bg_img.putalpha(rounded_card_mask(w, h, (384, 384), 36))
        # cat cutout
        cat = cats[cat_name].copy()
        cat = cat.crop(cat.getbbox())
        cat.thumbnail((580, 540), Image.LANCZOS)
        bg_img.alpha_composite(cat, ((w - cat.width) // 2, 28 + (540 - cat.height) // 2))
        # title ribbon
        draw = ImageDraw.Draw(bg_img)
        f = pixel_font(46, 700)
        tw = draw.textlength(title, font=f)
        bw = max(360, min(w - 50, tw + 120))
        x0, y0, x1, y1 = (w - bw) // 2, 636, (w + bw) // 2, 724
        # stepped pixel plate
        draw.rounded_rectangle((x0, y0, x1, y1), radius=26, fill=INK)
        draw.rounded_rectangle((x0 + 8, y0 + 8, x1 - 8, y1 - 8), radius=20, fill=CREAM)
        draw.rectangle((x0 + 26, y0 + 14, x1 - 26, y0 + 22), fill=VANILLA)
        draw.text((w // 2, (y0 + y1) // 2 - 2), title, font=f, fill=INK, anchor="mm")
        # accent pixel squares at ribbon ends
        for cx in (x0 + 22, x1 - 34):
            draw.rectangle((cx, (y0 + y1) // 2 - 8, cx + 12, (y0 + y1) // 2 + 4), fill=accent, outline=INK, width=3)
        out = os.path.join(OUT, "reveals", rid + ".png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        bg_img.save(out)
        print("  reveal", rid, "->", os.path.relpath(out, ROOT), bg_img.size)

def main():
    os.makedirs(OUT, exist_ok=True)
    cats = process_cats()
    process_logo()
    process_scene("bg_hero_room")
    process_scene("art_celebration")
    process_reveals(cats)
    print("Done. Now run: python3 tools/apply_assets.py")

if __name__ == "__main__":
    main()
