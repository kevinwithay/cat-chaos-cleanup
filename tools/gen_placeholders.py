#!/usr/bin/env python3
"""Generate every placeholder / vector-fallback PNG listed in assets/asset_manifest.json.

Run: python3 tools/gen_placeholders.py [id ...]
Reads assets/asset_manifest.json, writes assets/placeholders/<same relative path>.
Safe to re-run; it only writes to assets/placeholders/ (never touches assets/gemini/).
"""
from __future__ import annotations
import json, math, os, random, sys, hashlib
from PIL import Image, ImageDraw, ImageFilter, ImageChops

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vector_art as v
from vector_art import (Pen, hexrgb, lighten, darken, mix, draw_glyph, star_points, heart_points, fnt, INK, CREAM, VANILLA,
                        CORAL, MINT, SKY, BUTTER, LILAC, PEACH, ROSE, GOLD, LEAF, FOG, TEAL, SKY_DARK, BUTTER_DARK, LILAC_DARK, DUSTY)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = json.load(open(os.path.join(ROOT, "assets", "asset_manifest.json")))
PH = os.path.join(ROOT, "assets", "placeholders")

GENERIC_GLYPHS = ["circle", "heart", "star", "leaf", "drop", "bolt", "diamond", "moon", "flower", "cloud", "square", "paw"]
CUSTOM_GLYPHS = {"book", "cupcake", "donut", "cookie", "macaron", "lipstick", "bottle", "compact", "polish"}


def out_path(e):
    rel = e["placeholder"].replace("res://assets/placeholders/", "")
    return os.path.join(PH, rel)


def save(img, e):
    path = out_path(e)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if img.size != tuple(e["size"]):
        img = img.resize(tuple(e["size"]), Image.LANCZOS)
    img.save(path, "PNG")
    return path


def rounded_mask(img, radius):
    w, h = img.size
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w, h), radius=radius, fill=255)
    if img.mode == "RGBA":
        img.putalpha(ImageChops.multiply(img.getchannel("A"), m))
    else:
        img.putalpha(m)
    return img


def split_label(txt):
    words = txt.split()
    if len(words) == 1: return [txt]
    # split near the middle by character count
    best, best_d = None, 1e9
    for i in range(1, len(words)):
        a = " ".join(words[:i]); b = " ".join(words[i:])
        d = abs(len(a) - len(b))
        if d < best_d: best, best_d = (a, b), d
    return list(best)


def draw_label(p, txt, cx, top, maxw, size1=42, size2=34, bottom=228):
    """Fit a label into 1-2 lines centred on cx, between top and bottom. Returns font size used."""
    for sz in (size1, size1 - 3, size1 - 5):
        f = fnt(sz, "Bold", "Fredoka", p.s, 96)
        if p.text_size(txt, f)[0] <= maxw:
            p.text((cx, (top + bottom) / 2 + 1), txt, f, fill=INK, anchor="mm")
            return sz
    lines = split_label(txt)
    for sz in (size2, size2 - 3, size2 - 6, size2 - 8):
        f = fnt(sz, "Bold", "Fredoka", p.s, 96)
        if max(p.text_size(l, f)[0] for l in lines) <= maxw:
            gap = sz * 1.02
            mid = (top + bottom) / 2
            for i, l in enumerate(lines):
                p.text((cx, mid + (i - (len(lines) - 1) / 2) * gap + 1), l, f, fill=INK, anchor="mm")
            return sz
    f = fnt(26, "Bold", "Fredoka", p.s, 96)
    p.text((cx, (top + bottom) / 2 + 1), txt, f, fill=INK, anchor="mm")
    return 26


# ------------------------------------------------------------------ items / tiles
def tile_item(e, size=256):
    m = e["meta"]
    color = m.get("color", CORAL)
    label = m.get("label", e["id"])
    symbol = m.get("symbol")
    if not symbol:
        h = int(hashlib.md5(e["id"].encode()).hexdigest(), 16)
        symbol = GENERIC_GLYPHS[h % len(GENERIC_GLYPHS)]
    p = Pen(size, size, 1, 0.5)
    k = size / 256
    def S(v): return v * k
    p.rrect((S(18), S(20), S(246), S(252)), S(50), fill=hexrgb(INK, 40))
    p.rrect((S(12), S(8), S(244), S(238)), S(50), fill=darken(color, 0.22), outline=INK, width=S(11))
    p.rrect((S(12), S(8), S(244), S(224)), S(50), fill=color, outline=INK, width=S(11))
    # glossy highlight on the tile top
    p.rrect((S(30), S(22), S(226), S(56)), S(17), fill=lighten(color, 0.42))
    # icon badge
    p.circle(S(128), S(96), S(58), fill=lighten(color, 0.55), outline=INK, width=S(8))
    if symbol in CUSTOM_GLYPHS:
        fill = darken(color, 0.28) if color not in ("#E7DFEA",) else LILAC_DARK
        accent = lighten(color, 0.5)
        draw_glyph(p, S(128), S(96), S(36), symbol, fill=fill, outline=INK, ow=S(5), accent=accent)
    elif symbol in ("lamp", "plant", "cushion"):
        draw_glyph(p, S(128), S(96), S(38), symbol, fill=darken(color, 0.12), outline=INK, ow=S(5), accent=m.get("tier", 1))
    else:
        draw_glyph(p, S(128), S(96), S(34), symbol, fill=INK)
    draw_label(p, label, S(128), S(156), S(206), size1=S(40), size2=S(34), bottom=S(222))
    return v.pixelize(p.finish(), size, size)


def tile_sand(e, size=160):
    m = e["meta"]
    color = m["color"]; sym = m["symbol"]; name = m["name"]
    p = Pen(size, size, 1, 0.5)
    p.rrect((6, 6, 154, 154), 36, fill=darken(color, 0.26), outline=INK, width=11)
    p.rrect((6, 6, 154, 144), 36, fill=color, outline=INK, width=11)
    # sand grain
    rng = random.Random(name)
    for _ in range(16):
        gx = rng.uniform(26, 134); gy = rng.uniform(28, 126)
        if abs(gx - 80) < 36 and abs(gy - 78) < 36: continue
        p.circle(gx, gy, rng.uniform(2, 4.5), fill=darken(color, 0.16))
    p.rrect((22, 18, 138, 38), 10, fill=lighten(color, 0.5))
    p.circle(80, 78, 40, fill=lighten(color, 0.32), outline=darken(color, 0.18), width=6)
    draw_glyph(p, 80, 78, 26, sym, fill="#FFFBE9", outline=INK, ow=5)
    return v.pixelize(p.finish(), size, size)


# ------------------------------------------------------------------ reveals
def reveal_art(e):
    w = h = 768
    m = e["meta"]; pal = m.get("palette", "kairi"); kind = m.get("reveal_kind", "gem"); title = m.get("title", e["id"])
    p = Pen(w, h, 1, 0.5)
    bgs = {"kairi": "#FFE7A8", "flash": "#E3D4F7", "yoongi": "#D3EAFF", "gem": "#D7F3EA", "cake": "#FFD7DE"}
    bg = bgs.get(pal, "#FFE9B8")
    p.rrect((0, 0, w, h), 80, fill=bg)
    # pattern dots
    for gy in range(40, 700, 84):
        for gx in range(40 + (0 if (gy // 84) % 2 == 0 else 42), w, 84):
            p.rect((gx - 8, gy - 8, gx + 8, gy + 8), fill=lighten(bg, 0.42))
    # big pale sun/backdrop
    p.circle(384, 330, 280, fill=lighten(bg, 0.48))
    # decorations
    rng = random.Random(e["id"])
    for _ in range(26):
        x, y = rng.uniform(36, w - 36), rng.uniform(36, 560)
        if 150 < x < 618 and 60 < y < 580: continue
        col = rng.choice([CORAL, GOLD, MINT, SKY, LILAC, ROSE])
        if rng.random() < 0.5:
            p.poly(star_points(x, y, rng.uniform(14, 26), None, 4, rng.uniform(-30, 30)), fill=col, outline=INK, width=6)
        else:
            p.circle(x, y, rng.uniform(8, 15), fill=col, outline=INK, width=5)
    # main picture
    if kind == "cat":
        src = m.get("derived_from") or {"kairi": "cat_kairi", "flash": "cat_flash", "yoongi": "cat_yoongi"}.get(pal, "cat_kairi")
        cat_path = os.path.join(PH, src + ".png")
        if os.path.exists(cat_path):
            cat = Image.open(cat_path).convert("RGBA")
            # active gemini cat if available (keeps reveals in sync after swap)
            gem_rel = MANIFEST["entries"].get(src, {}).get("gemini", "")
            gem_path = os.path.join(ROOT, gem_rel.replace("res://", "")) if gem_rel else ""
            if gem_path and os.path.exists(gem_path): cat = Image.open(gem_path).convert("RGBA")
            # crop transparent margins for a bigger hero, then match the low-res pixel raster
            bbox = cat.getbbox()
            if bbox: cat = cat.crop(bbox)
            cat.thumbnail((280, 270), Image.NEAREST)
            lw, lh = p.img.size
            p.img.alpha_composite(cat, ((lw - cat.width) // 2, 22 + (270 - cat.height) // 2))
        else:
            draw_glyph(p, 384, 320, 150, "paw", fill=PEACH, outline=INK, ow=14)
    elif kind == "gem":
        p.poly(star_points(384, 320, 220, 60, 8, -90), fill="#FFF0C2")
        p.poly(star_points(384, 320, 150, 40, 8, -67), fill="#FFE39A")
        draw_glyph(p, 384, 320, 190, "diamond", fill="#7FE3D0", outline=INK, ow=16, accent="#FFFDF8")
        for x, y, r in [(210, 190, 24), (560, 170, 20), (590, 480, 24), (180, 470, 18)]:
            p.poly(star_points(x, y, r, r * 0.35, 4), fill=GOLD, outline=INK, width=7)
    else:  # cake
        p.poly(star_points(384, 320, 220, 40, 10, -90), fill="#FFF0F5")
        draw_glyph(p, 384, 330, 190, "cake", fill="#FFE3B8", outline=INK, ow=16, accent="#FFF7FB")
        for x, y, r, c in [(200, 200, 22, GOLD), (570, 200, 20, CORAL), (590, 470, 22, GOLD), (176, 460, 16, CORAL)]:
            p.poly(star_points(x, y, r, r * 0.35, 4), fill=c, outline=INK, width=7)
    # title ribbon
    f = fnt(46, "Bold", "Fredoka", p.s, 96)
    tw = p.text_size(title, f)[0]
    bw = max(360, min(w - 60, tw + 110))
    p.rrect((w / 2 - bw / 2, 638, w / 2 + bw / 2, 724), 30, fill=CREAM, outline=INK, width=10)
    p.text((w / 2, 682), title, f, fill=INK, anchor="mm")
    return v.pixelize(v.hard_pixel_mask(p.finish(), 36), w, h)


# ------------------------------------------------------------------ clean objects
def clean_art(e):
    w = h = 900
    p = Pen(w, h, 1, 0.5)
    obj = e["meta"]["object"]
    if obj == "helmet":
        # soft shadow
        p.ellipse((150, 742, 770, 846), fill=hexrgb(INK, 38))
        # straps behind
        p.line([(256, 520), (372, 800)], fill=INK, width=34)
        p.line([(256, 520), (372, 800)], fill=CORAL, width=18)
        p.line([(644, 520), (528, 800)], fill=INK, width=34)
        p.line([(644, 520), (528, 800)], fill=CORAL, width=18)
        p.rrect((428, 752, 472, 836), 12, fill=BUTTER, outline=INK, width=12)
        # shell
        p.pie((140, 150, 760, 880), 180, 360, fill=SKY, outline=INK, width=22)
        # coral racing stripe
        p.poly([(402, 150), (470, 148), (500, 534), (336, 534)], fill=CORAL, outline=INK, width=16)
        p.poly([(418, 160), (458, 160), (478, 512), (364, 512)], fill=lighten(CORAL, 0.22))
        # re-draw shell top arc outline to sit above stripe base
        p.arc((140, 150, 760, 880), 180, 360, fill=INK, width=22)
        # rim
        p.rrect((120, 510, 780, 590), 40, fill=SKY_DARK, outline=INK, width=22)
        # vents
        for vx in (236, 308, 592, 664):
            p.rrect((vx - 18, 292 if vx in (236, 664) else 250, vx + 18, 410 if vx in (236, 664) else 370), 18, fill=INK)
            p.rrect((vx - 18, 292 if vx in (236, 664) else 250, vx + 18, 410 if vx in (236, 664) else 370), 18, fill=None)
        # star stickers
        p.poly(star_points(250, 226, 36, 16), fill=BUTTER, outline=INK, width=10)
        p.poly(star_points(674, 250, 26, 12), fill=GOLD, outline=INK, width=8)
        # shine
        p.arc((292, 206, 480, 400), 200, 250, fill=lighten(SKY, 0.72), width=24)
        for x, y, r, c in [(116, 310, 24, GOLD), (790, 410, 20, CORAL), (780, 690, 22, GOLD), (110, 700, 18, MINT)]:
            p.poly(star_points(x, y, r, r * 0.34, 4), fill=c, outline=INK, width=7)
    elif obj == "bike":
        p.ellipse((90, 742, 810, 856), fill=hexrgb(INK, 34))
        # wheels
        for cx in (260, 640):
            p.circle(cx, 660, 150, fill=CREAM, outline=INK, width=22)
            p.circle(cx, 660, 116, fill=None, outline="#B9ACBF", width=10)
            p.circle(cx, 660, 34, fill=GOLD, outline=INK, width=12)
            for k in range(8):
                ang = k * math.pi / 4
                p.line([(cx + math.cos(ang) * 36, 660 + math.sin(ang) * 36), (cx + math.cos(ang) * 112, 660 + math.sin(ang) * 112)], fill="#B9ACBF", width=5)
        # frame
        p.line([(260, 660), (400, 470), (560, 470), (640, 660)], fill=INK, width=34)
        p.line([(260, 660), (400, 470), (560, 470), (640, 660)], fill=CORAL, width=16)
        p.line([(400, 470), (460, 660), (260, 660)], fill=INK, width=30)
        p.line([(400, 470), (460, 660), (260, 660)], fill=MINT, width=14)
        p.line([(560, 470), (460, 660)], fill=INK, width=30)
        p.line([(560, 470), (460, 660)], fill=SKY, width=14)
        p.line([(560, 470), (590, 392)], fill=INK, width=26)
        p.line([(560, 470), (590, 392)], fill=GOLD, width=12)
        p.rrect((560, 360, 674, 386), 12, fill=INK)
        p.rrect((572, 420, 640, 444), 10, fill=INK)
        p.circle(460, 660, 42, fill=GOLD, outline=INK, width=14)
        p.poly(star_points(210, 290, 30, 13), fill=GOLD, outline=INK, width=8)
        p.poly(star_points(760, 250, 24, 10), fill=CORAL, outline=INK, width=8)
        p.circle(124, 420, 22, fill=SKY, outline=INK, width=8)
        p.circle(790, 520, 16, fill=MINT, outline=INK, width=7)
    elif obj == "boots":
        p.ellipse((110, 746, 790, 852), fill=hexrgb(INK, 34))
        for bx, col in ((230, BUTTER), (470, CORAL)):
            p.rrect((bx, 292, bx + 190, 660), 44, fill=col, outline=INK, width=20)
            p.rrect((bx + 38, 316, bx + 152, 360), 18, fill=lighten(col, 0.5), outline=INK, width=10)
            p.rrect((bx - 8, 610, bx + 300, 760), 48, fill=INK, outline=INK, width=16)
            p.rrect((bx, 622, bx + 280, 728), 36, fill=col, outline=INK, width=12)
            p.rrect((bx - 8, 746, bx + 300, 804), 28, fill=CREAM, outline=INK, width=16)
            for dx in range(0, 180, 36):
                p.line([(bx + 26 + dx, 632), (bx + 44 + dx, 716)], fill=lighten(col, 0.62), width=10)
        # shoelaces
        for bx in (230, 470):
            for k in range(4):
                y = 398 + k * 50
                p.line([(bx + 36, y), (bx + 156, y + 24)], fill=INK, width=12)
                p.line([(bx + 156, y), (bx + 36, y + 24)], fill=CREAM, width=6)
        for x, y, r, c in [(120, 240, 26, GOLD), (800, 320, 22, SKY), (810, 610, 20, CORAL), (96, 580, 18, MINT)]:
            p.poly(star_points(x, y, r, r * 0.34, 4), fill=c, outline=INK, width=7)
    elif obj == "window":
        p.ellipse((90, 744, 810, 856), fill=hexrgb(INK, 34))
        p.rrect((170, 150, 730, 750), 44, fill=SKY, outline=INK, width=24)
        # sky + clouds in glass
        for cx, cy, rr in ((300, 340, 66), (372, 322, 74), (446, 350, 58)):
            p.circle(cx, cy, rr, fill="#FFFFFF", outline=INK, width=10)
        p.poly(star_points(590, 268, 34, 14), fill=GOLD, outline=INK, width=8)
        p.rect((186, 438, 714, 470), fill=CREAM, outline=INK, width=14)
        p.rect((436, 164, 464, 736), fill=CREAM, outline=INK, width=14)
        p.rrect((130, 724, 770, 790), 26, fill="mint" if False else "#E7C9A0", outline=INK, width=20)
        # sparkles on glass
        for x, y, r, c in ((242, 236, 18, "#FFFFFF"), (640, 576, 20, "#FFFFFF"), (352, 590, 14, "#FFF3D6"), (624, 350, 16, "#FFFFFF")):
            p.poly(star_points(x, y, r, r * 0.34, 4), fill=c, outline=INK, width=5)
        for x, y, r, c in [(100, 300, 24, GOLD), (804, 260, 22, CORAL), (806, 650, 20, SKY), (98, 650, 18, MINT)]:
            p.poly(star_points(x, y, r, r * 0.34, 4), fill=c, outline=INK, width=7)
    elif obj == "sink":
        p.ellipse((100, 750, 800, 856), fill=hexrgb(INK, 34))
        # cabinet
        p.rrect((180, 520, 720, 804), 34, fill="#BFE7F1", outline=INK, width=22)
        p.rrect((230, 566, 430, 758), 20, fill="#DDF4FA", outline=INK, width=14)
        p.rrect((470, 566, 670, 758), 20, fill="#DDF4FA", outline=INK, width=14)
        p.circle(404, 660, 16, fill=GOLD, outline=INK, width=10)
        p.circle(496, 660, 16, fill=GOLD, outline=INK, width=10)
        # basin
        p.ellipse((150, 372, 750, 618), fill="#FFFDF8", outline=INK, width=22)
        p.ellipse((222, 408, 678, 566), fill=SKY, outline=INK, width=16)
        p.ellipse((300, 446, 430, 500), fill="#FFFFFF")
        # tap
        p.line([(450, 398), (450, 240), (576, 240), (576, 304)], fill=INK, width=40)
        p.line([(450, 398), (450, 240), (576, 240), (576, 304)], fill=GOLD, width=20)
        p.rrect((420, 360, 480, 414), 16, fill=GOLD, outline=INK, width=14)
        # bubbles + sparkles
        for bx, by, br in ((262, 280, 56), (344, 232, 66), (640, 320, 48), (704, 250, 36), (198, 198, 36)):
            p.circle(bx, by, br, fill="#FFFFFF", outline=INK, width=12)
            p.arc((bx - br * 0.5, by - br * 0.5, bx + br * 0.5, by + br * 0.5), 200, 260, fill=SKY, width=8)
        for x, y, r, c in [(118, 560, 22, GOLD), (792, 560, 22, CORAL), (790, 186, 18, SKY)]:
            p.poly(star_points(x, y, r, r * 0.34, 4), fill=c, outline=INK, width=7)
    else:  # bathroom
        p.ellipse((90, 744, 810, 856), fill=hexrgb(INK, 34))
        # tiled mat
        p.rrect((120, 690, 780, 824), 44, fill=MINT, outline=INK, width=18)
        for i in range(1, 6):
            p.line([(120 + i * 110, 700), (120 + i * 110, 814)], fill=lighten(MINT, 0.35), width=8)
        # tub
        p.rrect((130, 400, 770, 716), 74, fill="#FFFDF8", outline=INK, width=22)
        p.rrect((176, 444, 724, 620), 48, fill=SKY, outline=INK, width=14)
        # water shine
        p.line([(226, 500), (330, 500)], fill="#FFFFFF", width=16, caps=True)
        p.line([(590, 486), (668, 486)], fill="#FFFFFF", width=16, caps=True)
        # tub feet
        p.ellipse((190, 700, 300, 768), fill=GOLD, outline=INK, width=16)
        p.ellipse((600, 700, 710, 768), fill=GOLD, outline=INK, width=16)
        # bubbles
        for bx, by, br in [(224, 420, 62), (318, 380, 78), (426, 360, 92), (540, 382, 78), (636, 418, 62), (284, 330, 44), (482, 300, 50), (590, 326, 40)]:
            p.circle(bx, by, br, fill="#FFFFFF", outline=INK, width=14)
            p.arc((bx - br * 0.55, by - br * 0.55, bx + br * 0.55, by + br * 0.55), 200, 260, fill=hexrgb(SKY, 255), width=10)
        # faucet
        p.line([(714, 408), (714, 250), (640, 250), (640, 290)], fill=INK, width=38)
        p.line([(714, 408), (714, 250), (640, 250), (640, 290)], fill=SKY_DARK, width=20)
        p.circle(714, 412, 26, fill=BUTTER, outline=INK, width=14)
        # duck
        p.ellipse((294, 540, 430, 636), fill=BUTTER, outline=INK, width=16)
        p.circle(410, 520, 46, fill=BUTTER, outline=INK, width=16)
        p.poly([(450, 520), (492, 536), (450, 550)], fill=CORAL, outline=INK, width=12)
        p.circle(422, 510, 8, fill=INK)
        # floating sparkles
        for x, y, r, c in [(96, 240, 24, GOLD), (810, 300, 22, CORAL), (100, 590, 20, GOLD), (822, 596, 20, SKY)]:
            p.poly(star_points(x, y, r, r * 0.34, 4), fill=c, outline=INK, width=7)
    return v.pixelize(p.finish(), w, h)


# ------------------------------------------------------------------ merge stage
def merge_stage_art(stage, label, w=960, h=460, variant="studio"):
    p = Pen(w, h, 1, 0.5)
    palettes = {"studio": ("#F1E6FA", "#E6C2E2", ROSE), "kitchen": ("#FFF2C9", "#F1D3A6", CORAL),
                "bedroom": ("#E7E0FF", "#D9C3EE", SKY_DARK), "garden": ("#DFF6E4", "#C7E7C0", TEAL),
                "home": ("#FFEAD9", "#ECC9A8", CORAL)}
    wall, floor, curtain_col = palettes.get("kitchen" if "kitchen" in variant else "bedroom" if "bedroom" in variant else "garden" if "garden" in variant else "home" if "home" in variant else "studio", palettes["studio"])
    floor_y = h * 0.67
    p.rect((0, 0, w, floor_y), fill=wall)
    for gy in range(34, int(floor_y) - 24, 64):
        for gx in range(34 + (0 if (gy // 64) % 2 == 0 else 32), w, 64):
            p.rect((gx - 5, gy - 5, gx + 5, gy + 5), fill=lighten(wall, 0.4))
    p.rect((0, floor_y, w, h), fill=floor)
    for gy in (floor_y + 44, floor_y + 102):
        p.line([(0, gy), (w, gy)], fill=darken(floor, 0.14), width=7)
    p.rect((0, floor_y - 18, w, floor_y + 6), fill=CREAM)
    p.line([(0, floor_y - 18), (w, floor_y - 18)], fill=INK, width=8)
    # window
    v._window(p, 84, 62, 196, 156, curtain=curtain_col if stage >= 1 else "#D9CFE0")
    # bare bulb / garland
    if stage >= 1:
        p.line([(330, 26), (w - 60, 46)], fill=INK, width=5)
        for i in range(9):
            x = 360 + i * 62; y = 31 + i * 2 + math.sin(i) * 2
            col = [CORAL, GOLD, MINT, SKY, LILAC][i % 5]
            p.line([(x, y), (x + 4, y + 16)], fill=INK, width=4)
            p.circle(x + 4, y + 26, 13, fill=col, outline=INK, width=5)
    else:
        p.line([(480, 0), (480, 54)], fill=INK, width=7)
        p.circle(480, 72, 22, fill="#FFF7DA", outline=INK, width=8)
    # rug
    if stage >= 1:
        p.ellipse((250, floor_y + 24, 740, h - 14), fill=lighten(PEACH, 0.15 if stage >= 3 else 0.0), outline=INK, width=8)
        p.ellipse((330, floor_y + 54, 660, h - 38), fill=None, outline="#FFF3E0", width=9)
    # frames
    if stage >= 2:
        v._frame(p, 336, 92, 104, 122, art=BUTTER)
        v._frame(p, 458, 72, 84, 98, art=MINT)
    if stage >= 3:
        v._frame(p, 562, 106, 72, 86, art=CORAL)
    # stage 0: moving boxes
    if stage == 0:
        for (bx, by, bw, bh, col) in [(300, 250, 176, 128, "#FFD0B3"), (470, 282, 152, 100, SKY), (360, 168, 120, 96, BUTTER)]:
            p.rrect((bx, by, bx + bw, by + bh), 16, fill=col, outline=INK, width=9)
            p.line([(bx + bw / 2, by), (bx + bw / 2, by + bh)], fill=INK, width=7)
            p.rrect((bx + bw / 2 - 24, by + bh * 0.3, bx + bw / 2 + 24, by + bh * 0.52), 8, fill=lighten(col, 0.5), outline=INK, width=5)
        p.poly([(352, 150), (420, 168), (430, 132), (372, 118)], fill=lighten("#FFD0B3", 0.3), outline=INK, width=7)
    # plant
    if stage >= 2:
        draw_glyph(p, 300, 322, 88, "plant", fill=MINT, outline=INK, ow=10, accent="tier3" if stage >= 3 else "tier2")
        # plant pot accent colour mismatch fix: overlay tiny pot in soft coral
    # lamp
    if stage >= 1:
        if stage >= 3:
            p.circle(764, 228, 118, fill="#FFE7A8")
        draw_glyph(p, 764, 318, 92, "lamp", fill=BUTTER, outline=INK, ow=10, accent="tier3" if stage >= 2 else "tier1")
    # armchair
    if stage >= 3:
        p.circle(555, 404, 58, fill=darken(floor, 0.16))
        draw_glyph(p, 552, 316, 104, "cushion", fill=ROSE, outline=INK, ow=10, accent="tier3")
        # side table
        p.rrect((620, 376, 700, 400), 12, fill=BUTTER, outline=INK, width=9)
        p.line([(660, 400), (660, 436)], fill=INK, width=10)
        p.ellipse((626, 430, 694, 444), fill=INK)
        p.rrect((646, 344, 686, 376), 9, fill=SKY, outline=INK, width=7)
        p.poly(star_points(666, 334, 12, 5), fill=GOLD, outline=INK, width=5)
    # floor shadow strip
        # stage label pill
    txt = f"STAGE {stage} · {label}"
    f = fnt(28, "Bold", "Nunito", p.s)
    tw = p.text_size(txt, f)[0]
    p.rrect((26, 22, 26 + tw + 46, 72), 14, fill=CREAM, outline=INK, width=8)
    p.text((26 + (tw + 46) / 2, 47), txt, f, fill=INK, anchor="mm")
    if stage >= 3:
        for x, y, r, c in [(842, 122, 22, GOLD), (886, 186, 16, CORAL), (812, 78, 14, SKY), (462, 294, 16, GOLD)]:
            p.poly(star_points(x, y, r, r * 0.35, 4), fill=c, outline=INK, width=6)
    return v.pixelize(v.hard_pixel_mask(p.finish(), 22), w, h)


# ------------------------------------------------------------------ icons
def draw_icon(p: Pen, kind: str, fill: str):
    """Draw a 128x128 symbol in design coords with thick ink outline."""
    def sym(g, cx, cy, r, col=None, ow=8, accent=None):
        draw_glyph(p, cx, cy, r, g, fill=col or fill, outline=INK, ow=ow, accent=accent)
    if kind == "hint":
        p.circle(64, 52, 30, fill=BUTTER, outline=INK, width=8)
        p.rrect((48, 74, 80, 98), 10, fill=SKY, outline=INK, width=8)
        p.line([(52, 98), (76, 98)], fill=INK, width=8)
        p.line([(56, 84), (72, 84)], fill=INK, width=6)
        p.arc((48, 36, 80, 68), 200, 260, fill="#FFFFFF", width=6)
        for a, b in [((64, 8), (64, 18)), ((22, 24), (30, 32)), ((106, 24), (98, 32)), ((14, 58), (24, 58)), ((114, 58), (104, 58))]:
            p.line([a, b], fill=INK, width=8)
    elif kind == "undo":
        p.arc((24, 30, 104, 108), 20, 300, fill=INK, width=22)
        p.arc((24, 30, 104, 108), 20, 300, fill=fill, width=11)
        p.poly([(10, 52), (46, 38), (44, 78)], fill=fill, outline=INK, width=8)
    elif kind == "restart":
        p.arc((24, 28, 104, 108), 60, 360, fill=INK, width=22)
        p.arc((24, 28, 104, 108), 60, 360, fill=fill, width=11)
        p.poly([(108, 32), (114, 72), (76, 62)], fill=fill, outline=INK, width=8)
    elif kind == "pause":
        p.rrect((28, 24, 54, 104), 12, fill=fill, outline=INK, width=8)
        p.rrect((74, 24, 100, 104), 12, fill=fill, outline=INK, width=8)
    elif kind == "play":
        p.poly([(36, 20), (106, 64), (36, 108)], fill=fill, outline=INK, width=9)
    elif kind == "settings":
        pts = []
        for i in range(16):
            a = 2 * math.pi * i / 16
            r = 46 if i % 2 == 0 else 34
            pts.append((64 + math.cos(a) * r, 64 + math.sin(a) * r))
        p.poly(pts, fill=fill, outline=INK, width=8)
        p.circle(64, 64, 19, fill=CREAM, outline=INK, width=8)
        p.circle(64, 64, 7, fill=INK)
    elif kind == "home":
        p.poly([(64, 12), (116, 58), (102, 58), (102, 110), (26, 110), (26, 58), (12, 58)], fill=fill, outline=INK, width=8)
        p.rrect((52, 72, 76, 110), 8, fill=SKY, outline=INK, width=7)
    elif kind == "back":
        p.line([(84, 22), (40, 64), (84, 106)], fill=INK, width=22)
        p.line([(84, 22), (40, 64), (84, 106)], fill=fill, width=11)
    elif kind == "sound":
        p.poly([(14, 48), (36, 48), (64, 24), (64, 104), (36, 80), (14, 80)], fill=fill, outline=INK, width=8)
        p.arc((52, 34, 98, 94), -55, 55, fill=INK, width=10)
        p.arc((62, 22, 116, 106), -50, 50, fill=INK, width=10)
    elif kind == "music":
        p.ellipse((20, 80, 52, 108), fill=fill, outline=INK, width=8)
        p.ellipse((72, 70, 104, 98), fill=fill, outline=INK, width=8)
        p.line([(48, 90), (48, 30), (98, 20), (98, 80)], fill=INK, width=14)
        p.line([(48, 42), (98, 32)], fill=INK, width=20)
        p.line([(48, 42), (98, 32)], fill=fill, width=9)
    elif kind == "haptics":
        p.rrect((40, 12, 88, 116), 14, fill=fill, outline=INK, width=8)
        p.rrect((48, 28, 80, 94), 6, fill=SKY, outline=INK, width=5)
        p.circle(64, 105, 5, fill=INK)
        for x0, sgn in ((28, -1), (100, 1)):
            p.line([(x0, 44), (x0 + sgn * 12, 54), (x0, 64)], fill=INK, width=8)
            p.line([(x0 + sgn * 0, 68), (x0 + sgn * 14, 78), (x0 + sgn * 2, 90)], fill=INK, width=8)
    elif kind == "timer":
        p.circle(64, 72, 42, fill=fill, outline=INK, width=9)
        p.rrect((52, 8, 76, 26), 8, fill=INK)
        p.line([(100, 28), (108, 20)], fill=INK, width=10)
        p.line([(64, 72), (64, 46)], fill=INK, width=9)
        p.line([(64, 72), (86, 82)], fill=INK, width=9)
        p.circle(64, 72, 7, fill=INK)
    elif kind == "hand":
        p.rrect((30, 52, 96, 106), 24, fill=fill, outline=INK, width=8)
        for i, x in enumerate((36, 54, 72, 88)):
            p.rrect((x, 24 + (4 if i in (0, 3) else 0), x + 16, 72), 8, fill=fill, outline=INK, width=8)
        p.rrect((12, 60, 42, 94), 14, fill=fill, outline=INK, width=8)
        p.rrect((36, 52, 96, 106), 24, fill=fill, outline=None)
        p.arc((30, 98, 96, 150), 190, 350, fill=INK, width=0)
        p.rrect((34, 92, 92, 108), 8, fill=fill)
        p.line([(34, 106), (92, 106)], fill=INK, width=8)
    elif kind == "box":
        p.rrect((22, 46, 106, 112), 12, fill=fill, outline=INK, width=8)
        p.rrect((14, 30, 114, 56), 10, fill=lighten(fill, 0.22), outline=INK, width=8)
        p.rect((56, 30, 72, 112), fill=BUTTER)
        p.line([(56, 30), (56, 112)], fill=INK, width=6)
        p.line([(72, 30), (72, 112)], fill=INK, width=6)
        p.ellipse((34, 10, 64, 36), fill=BUTTER, outline=INK, width=7)
        p.ellipse((64, 10, 94, 36), fill=BUTTER, outline=INK, width=7)
        p.circle(64, 26, 8, fill=GOLD, outline=INK, width=5)
    elif kind in ("star", "star_empty"):
        p.poly(star_points(64, 68, 54, 25), fill=fill, outline=INK if kind == "star" else "#B9ACBF", width=9)
        if kind == "star":
            p.circle(50, 52, 7, fill="#FFFBE9")
    elif kind == "lock":
        p.arc((36, 16, 92, 72), 180, 360, fill=INK, width=14)
        p.line([(36, 44), (36, 58)], fill=INK, width=14)
        p.line([(92, 44), (92, 58)], fill=INK, width=14)
        p.rrect((24, 54, 104, 114), 18, fill=fill, outline=INK, width=9)
        p.circle(64, 80, 10, fill=INK)
        p.rrect((59, 84, 69, 102), 5, fill=INK)
    elif kind == "check":
        p.line([(22, 66), (50, 94), (108, 32)], fill=INK, width=30)
        p.line([(22, 66), (50, 94), (108, 32)], fill="#4DBB8C", width=16)
    elif kind == "paw":
        sym("paw", 64, 68, 50, fill, 9)
    elif kind == "close":
        p.line([(28, 28), (100, 100)], fill=INK, width=28)
        p.line([(100, 28), (28, 100)], fill=INK, width=28)
        p.line([(28, 28), (100, 100)], fill=fill, width=14)
        p.line([(100, 28), (28, 100)], fill=fill, width=14)
    elif kind == "story":
        # open story book with bookmark
        p.poly([(10, 34), (60, 44), (60, 104), (10, 94)], fill=fill, outline=INK, width=9)
        p.poly([(118, 34), (68, 44), (68, 104), (118, 94)], fill=lighten(fill, 0.18), outline=INK, width=9)
        p.line([(64, 46), (64, 106)], fill=INK, width=10)
        p.rrect((74, 56, 106, 62), 3, fill="#FFF7E0")
        p.rrect((74, 72, 100, 78), 3, fill="#FFF7E0")
        p.rrect((22, 56, 48, 62), 3, fill="#FFF7E0")
        p.poly([(88, 28), (98, 28), (98, 56), (93, 50), (88, 56)], fill=CORAL, outline=INK, width=5)
    elif kind == "info":
        p.circle(64, 64, 50, fill=fill, outline=INK, width=9)
        p.circle(64, 36, 8, fill=INK)
        p.rrect((57, 52, 71, 98), 7, fill=INK)
    elif kind == "mode_tidy":
        # feather duster
        p.line([(28, 108), (72, 58)], fill=INK, width=24)
        p.line([(28, 108), (72, 58)], fill="#E0A14A", width=11)
        for dx, dy, rr in [(78, 44, 24), (94, 28, 22), (102, 54, 20), (72, 26, 18), (58, 44, 16)]:
            p.circle(dx, dy, rr, fill=fill, outline=INK, width=8)
        for dx, dy, rr in [(80, 42, 14), (94, 32, 12), (64, 42, 9)]:
            p.circle(dx, dy, rr, fill=lighten(fill, 0.4))
    elif kind == "mode_sand":
        p.rrect((16, 72, 62, 112), 12, fill=CORAL, outline=INK, width=8)
        p.rrect((66, 72, 112, 112), 12, fill=BUTTER, outline=INK, width=8)
        p.rrect((42, 24, 88, 66), 12, fill=SKY, outline=INK, width=8)
        p.circle(30, 90, 5, fill="#FFFDF8")
        p.line([(56, 38), (74, 54)], fill=INK, width=6)
        p.line([(74, 38), (56, 54)], fill=INK, width=6)
        p.circle(80, 92, 6, fill=INK)
    elif kind == "mode_shelf":
        p.rrect((10, 52, 118, 64), 5, fill=INK)
        p.rrect((10, 104, 118, 116), 5, fill=INK)
        for x, col, hh in [(18, CORAL, 34), (38, BUTTER, 42), (58, MINT, 30), (78, SKY, 40), (96, LILAC, 32)]:
            p.rrect((x, 52 - hh, x + 16, 52), 4, fill=col, outline=INK, width=6)
        for x, col, y in [(20, SKY, 68), (40, LILAC, 74), (60, CORAL, 66), (80, MINT, 70), (98, BUTTER, 64)]:
            p.circle(x + 8, y + 8, 13, fill=col, outline=INK, width=6)
    elif kind == "mode_clean":
        # sponge + bubbles
        p.rrect((16, 52, 86, 108), 18, fill=fill, outline=INK, width=8)
        p.rrect((16, 86, 86, 108), 16, fill=darken(fill, 0.25), outline=INK, width=7)
        for cx, cy, rr in [(92, 38, 17), (110, 62, 10), (72, 28, 12), (58, 112, 9)]:
            p.circle(cx, cy, rr, fill="#FFFFFF", outline=INK, width=7)
        p.circle(92, 80, 4, fill=INK); p.circle(76, 68, 4, fill=INK)
        p.arc((76, 70, 98, 92), 20, 160, fill=INK, width=5)
    elif kind == "mode_merge":
        p.rrect((12, 42, 52, 82), 12, fill=fill, outline=INK, width=8)
        p.circle(32, 62, 8, fill=CREAM, outline=INK, width=5)
        p.rrect((76, 42, 116, 82), 12, fill=fill, outline=INK, width=8)
        p.circle(96, 62, 8, fill=CREAM, outline=INK, width=5)
        p.line([(34, 88), (54, 102), (74, 102), (94, 88)], fill=INK, width=9)
        p.poly(star_points(64, 96, 34, 15), fill=GOLD, outline=INK, width=8)
    else:
        p.circle(64, 64, 48, fill=fill, outline=INK, width=8)


def icon_art(e):
    p = Pen(128, 128, 1, 0.5)
    draw_icon(p, e["meta"]["icon"], e["meta"]["fill"])
    return v.pixelize(p.finish(), 128, 128)


# ------------------------------------------------------------------ story art placeholders
STORY_PAL = [
    ("#FFE7A8", "#D98A2B", "The Back-Alley Trio"), ("#FFE0CC", "#E58C5A", "A Window Full of Warmth"),
    ("#DFF6EE", "#3E9C8B", "The Kitchen Heist"), ("#EDE2FF", "#8B6BB1", "Bedroom Whiskers"),
    ("#DCEEFF", "#4C86C9", "Rain on the Roof"), ("#FFE4EA", "#D06682", "Café Crumbs"),
    ("#DFF7E8", "#3E9C8B", "The Little Garden"), ("#FFE9CF", "#D98A2B", "A Door Left Open"),
    ("#E7DEFF", "#7455B8", "The Night Before Home"), ("#FFE1E8", "#C94F6D", "Forever Home"),
]

def story_art(e):
    m = e["meta"]
    if m.get("cover", False):
        w, h = 1200, 600
        p = Pen(w, h, 1, 0.5)
        for i, (c, y) in enumerate([("#FFD45C", 0), ("#FFB98A", 120), ("#B79BFF", 240), ("#7FE3C0", 360), ("#7CC7FF", 480)]):
            p.rect((0, y, w, y + 120), fill=c)
            for gx in range(0, w, 24):
                p.rect((gx, y, gx + 12, y + 12), fill=lighten(c, 0.28))
        p.rrect((80, 70, 1120, 530), 40, fill=CREAM, outline=INK, width=18)
        title = "The Adventures of a Street Cat"
        f1 = fnt(56, "Bold", "Fredoka", p.s, 96)
        p.text((w / 2, 170), "The Adventures of", f1, fill=INK, anchor="mm")
        p.text((w / 2, 252), "a Street Cat", f1, fill=CORAL, anchor="mm", stroke=8, stroke_fill=INK)
        # three cat faces
        for k, col in enumerate((BUTTER, "#4B3B4F", "#A9B2C7")):
            cx = 380 + k * 220; cy = 400
            p.poly([(cx - 82, cy - 42), (cx - 70, cy - 112), (cx - 22, cy - 72)], fill=col, outline=INK, width=10)
            p.poly([(cx + 82, cy - 42), (cx + 70, cy - 112), (cx + 22, cy - 72)], fill=col, outline=INK, width=10)
            p.circle(cx, cy, 84, fill=col, outline=INK, width=12)
            p.circle(cx - 30, cy - 8, 12, fill=INK); p.circle(cx + 30, cy - 8, 12, fill=INK)
            p.poly([(cx - 12, cy + 16), (cx + 12, cy + 16), (cx, cy + 30)], fill=CORAL, outline=INK, width=6)
            p.line([(cx - 46, cy + 25), (cx - 86, cy + 14)], fill=INK, width=6)
            p.line([(cx + 46, cy + 25), (cx + 86, cy + 14)], fill=INK, width=6)
        sub = fnt(28, "Bold", "Fredoka", p.s, 96)
        p.text((w / 2, 500), "100 puzzles · 10 story beats · one cosy home", sub, fill=INK, anchor="mm")
        return v.pixelize(p.finish(), w, h)
    ci = int(m.get("chapter", 0))
    bg, accent, title = STORY_PAL[ci % len(STORY_PAL)]
    w, h = 960, 540
    p = Pen(w, h, 1, 0.5)
    # sky/wall bands with checker dither
    for i, c in enumerate((bg, lighten(bg, 0.12), lighten(bg, 0.24))):
        y0 = int(h * 0.68 * i / 3); y1 = int(h * 0.68 * (i + 1) / 3)
        p.rect((0, y0, w, y1), fill=c)
    for gy in range(16, int(h * 0.66), 32):
        for gx in range(16 + (0 if (gy // 32) % 2 else 16), w, 32):
            p.rect((gx, gy, gx + 8, gy + 8), fill=lighten(bg, 0.34))
    # floor
    p.rect((0, int(h * 0.68), w, h), fill="#EACCA8")
    for gy in range(int(h * 0.68) + 30, h, 44):
        p.line([(0, gy), (w, gy)], fill="#D8B58E", width=6)
    p.rect((0, int(h * 0.68) - 12, w, int(h * 0.68) + 10), fill=CREAM, outline=INK, width=8)
    # big window / glow
    v._window(p, 96, 80, 230, 190, curtain=accent)
    p.circle(620, 160, 92, fill=lighten("#FFE7A8", 0.25), outline=INK, width=10)
    p.rrect((520, 212, 720, 246), 12, fill=accent, outline=INK, width=8)
    # floor rug
    p.ellipse((240, 392, 780, 514), fill=lighten(accent, 0.56), outline=INK, width=9)
    p.ellipse((312, 420, 708, 492), fill=None, outline=CREAM, width=9)
    # three cats as stylised faces peeking
    for k, col in enumerate((BUTTER, "#4B3B4F", "#A9B2C7")):
        cx = 292 + k * 188; cy = 330 + (k % 2) * 10
        p.poly([(cx - 64, cy - 28), (cx - 56, cy - 88), (cx - 18, cy - 54)], fill=col, outline=INK, width=9)
        p.poly([(cx + 64, cy - 28), (cx + 56, cy - 88), (cx + 18, cy - 54)], fill=col, outline=INK, width=9)
        p.circle(cx, cy, 66, fill=col, outline=INK, width=10)
        p.circle(cx - 24, cy - 8, 10, fill=INK); p.circle(cx + 24, cy - 8, 10, fill=INK)
        p.poly([(cx - 10, cy + 10), (cx + 10, cy + 10), (cx, cy + 22)], fill=CORAL, outline=INK, width=5)
        p.line([(cx - 36, cy + 22), (cx - 68, cy + 12)], fill=INK, width=5)
        p.line([(cx + 36, cy + 22), (cx + 68, cy + 12)], fill=INK, width=5)
    # title ribbon
    f = fnt(34, "Bold", "Fredoka", p.s, 96)
    p.rrect((40, 448, 620, 520), 22, fill=CREAM, outline=INK, width=9)
    p.rrect((54, 460, 170, 508), 14, fill=accent, outline=INK, width=7)
    p.text((112, 484), f"CH {ci+1}", fnt(26, "Bold", "Fredoka", p.s, 96), fill=CREAM, anchor="mm")
    p.text((190, 484), title, f, fill=INK, anchor="lm")
    return v.pixelize(p.finish(), w, h)


# ------------------------------------------------------------------ dispatcher
def generate(e, cats=None):
    kind = e["kind"]; aid = e["id"]
    if kind == "character":
        name = {"cat_kairi": "kairi", "cat_flash": "flash", "cat_yoongi": "yoongi"}[aid]
        img = v.make_cat(name, 768)
        if cats is not None: cats[name] = img
        return img
    if kind == "logo":
        return v.make_logo(1200, 600)
    if kind == "hero_bg":
        return v.make_hero_room(960, 640)
    if kind == "celebration":
        return v.make_celebration(960, 640, cats)
    if kind == "room_bg":
        return v.make_room_bg(aid, 1008, 820)
    if kind in ("item", "merge_item"):
        if kind == "merge_item":
            ee = json.loads(json.dumps(e))
            ee["meta"] = dict(e["meta"]); ee["meta"]["symbol"] = e["meta"]["chain"]
            ee["meta"]["tier"] = f"tier{e['meta']['tier']}"
            return tile_item(ee, 256)
        return tile_item(e, 256)
    if kind == "sand_block":
        return tile_sand(e, 160)
    if kind == "reveal":
        return reveal_art(e)
    if kind == "clean_object":
        return clean_art(e)
    if kind == "merge_stage":
        return merge_stage_art(e["meta"]["stage"], e["meta"]["label"], 960, 460, e["id"])
    if kind == "story_art":
        return story_art(e)
    if kind == "icon":
        return icon_art(e)
    raise ValueError(f"unknown kind {kind} for {aid}")


def main():
    only = set(sys.argv[1:])
    entries = MANIFEST["entries"]
    cats = {}
    # order: characters first, celebration last, rest in manifest order
    ordered = [e for e in entries.values() if e["kind"] == "character"]
    ordered += [e for e in entries.values() if e["kind"] not in ("character", "celebration")]
    ordered += [e for e in entries.values() if e["kind"] == "celebration"]
    made = 0
    for e in ordered:
        if only and e["id"] not in only and e["kind"] not in ("character", "celebration"):
            continue
        img = generate(e, cats)
        save(img, e)
        made += 1
        print("  ✓", e["id"], e["kind"], tuple(e["size"]), "->", os.path.relpath(out_path(e), ROOT))
    print(f"Generated {made} placeholder/fallback PNGs in assets/placeholders/")


if __name__ == "__main__":
    main()
