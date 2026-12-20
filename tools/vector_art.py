#!/usr/bin/env python3
"""Hand-built HI-BIT PIXEL art helpers for Cat Chaos Cleanup (Milestone 0 fallbacks).

All art is rasterised on a coarse pixel grid (no anti-aliasing) with a rich 32-colour palette and then
nearest-neighbour upscaled to its manifest size. No external image model is used.
Style: docs/design/STYLE_GUIDE.md — hi-bit 16-bit pixel art, stepped plum outlines, 3-tone shading, dithering.
"""
from __future__ import annotations
import math, os, random, hashlib

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "assets", "fonts")

INK = "#2E2238"
INK_RGB = (46, 34, 56)
CREAM = "#FFF3D6"
VANILLA = "#FFFBE9"
CORAL = "#FF7A8A"
DEEP_CORAL = "#C94F6D"
MINT = "#7FE3C0"
TEAL = "#2F9E8F"
SKY = "#7CC7FF"
SKY_DARK = "#3F7BC4"
BUTTER = "#FFD45C"
BUTTER_DARK = "#D98A2B"
LILAC = "#B79BFF"
LILAC_DARK = "#7455B8"
PEACH = "#FFB98A"
ROSE = "#FF9FB4"
GOLD = "#FFC83D"
LEAF = "#6ED47C"
FOG = "#D9D0E3"
DUSTY = "#7B6A8F"

_font_cache = {}

def hexrgb(h, a=255):
    if isinstance(h, (tuple, list)):
        if len(h) == 4:
            return (h[0], h[1], h[2], int(h[3] * a / 255)) if a != 255 else tuple(h)
        return (h[0], h[1], h[2], a)
    h = h.lstrip("#")
    if len(h) == 8:
        return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), int(int(h[6:8], 16) * a / 255))
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

def mix(c1, c2, t):
    a, b = hexrgb(c1), hexrgb(c2)
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3)) + (255,)

def lighten(c, t=0.5): return mix(c, "#FFFFFF", t)
def darken(c, t=0.25): return mix(c, INK, t)

def font(family="Pixel", size=48, weight="Bold", width=100):
    key = (family, int(size), weight)
    if key in _font_cache: return _font_cache[key]
    if family in ("Press", "PressStart", "PressStart2P"):
        path = os.path.join(FONT_DIR, "PressStart2P.ttf")
        f = ImageFont.truetype(path, int(size))
    else:
        path = os.path.join(FONT_DIR, "PixelifySans.ttf")
        f = ImageFont.truetype(path, int(size))
        try:
            wv = {"Light": 400, "Regular": 400, "Medium": 500, "SemiBold": 600, "Bold": 700}.get(weight, 700)
            # Fredoka/Nunito weights 800/900 requested by old calls map to Pixelify Bold max 700.
            f.set_variation_by_axes([min(700, max(400, int(wv)))])
        except Exception:
            pass
    _font_cache[key] = f
    return f

def pixelize(img, w, h):
    """Hard nearest-neighbour upscale — the final step of every hi-bit pixel asset."""
    return img.resize((int(w), int(h)), Image.NEAREST)

def dither_fill(p, box, c1, c2, density=0.5, step=2):
    """Ordered checker-dither fill used on walls/skies for that 16-bit banded look."""
    x0, y0, x1, y1 = [int(v) for v in box]
    p.rect((x0, y0, x1, y1), fill=c2)
    for y in range(y0, y1, 1):
        for x in range(x0, x1, 1):
            if ((x + y) % step == 0) or ((x // 1 + y // 1) % 4 == 0 and density > 0.7):
                p.d.rectangle((int(x * p.s), int(y * p.s), int((x + 1) * p.s) - 1, int((y + 1) * p.s) - 1), fill=hexrgb(c1))

class Pen:
    """Draw in design coordinates; rasterise hard pixels at `s` (with optional extra coarse factor `cs`)."""
    def __init__(self, w, h, s=1, cs=1.0, bg=None):
        self.w, self.h = w, h
        self.cs = cs
        self.s = s * cs
        iw = max(1, int(round(w * self.s)))
        ih = max(1, int(round(h * self.s)))
        self.img = Image.new("RGBA", (iw, ih), hexrgb(bg) if bg else (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img, "RGBA")

    def _b(self, box):
        s = self.s
        return [box[0] * s, box[1] * s, box[2] * s, box[3] * s]

    def ellipse(self, box, fill=None, outline=None, width=0):
        self.d.ellipse(self._b(box), fill=hexrgb(fill) if fill else None,
                       outline=hexrgb(outline) if outline else None, width=max(1, int(round(width * self.s))) if outline else 0)

    def circle(self, cx, cy, r, fill=None, outline=None, width=0):
        self.ellipse((cx - r, cy - r, cx + r, cy + r), fill, outline, width)

    def rrect(self, box, radius, fill=None, outline=None, width=0):
        self.d.rounded_rectangle(self._b(box), radius=max(1, radius * self.s), fill=hexrgb(fill) if fill else None,
                                 outline=hexrgb(outline) if outline else None,
                                 width=max(1, int(round(width * self.s))) if outline else 0)

    def rect(self, box, fill=None, outline=None, width=0):
        self.d.rectangle(self._b(box), fill=hexrgb(fill) if fill else None,
                         outline=hexrgb(outline) if outline else None, width=max(1, int(round(width * self.s))) if outline else 0)

    def poly(self, pts, fill=None, outline=None, width=0):
        s = self.s
        sp = [(x * s, y * s) for x, y in pts]
        if fill:
            self.d.polygon(sp, fill=hexrgb(fill))
        if outline and width:
            w = max(1, int(round(width * s)))
            sp2 = sp + [sp[0]]
            self.d.line(sp2, fill=hexrgb(outline), width=w, joint="curve")
            r = w / 2
            for x, y in sp:
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=hexrgb(outline))

    def line(self, pts, fill=INK, width=6, caps=True, joint="curve"):
        s = self.s
        sp = [(x * s, y * s) for x, y in pts]
        w = max(1, int(round(width * s)))
        self.d.line(sp, fill=hexrgb(fill), width=w, joint=joint)
        if caps:
            r = w / 2
            for x, y in sp:
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=hexrgb(fill))

    def arc(self, box, start, end, fill=INK, width=6):
        s = self.s
        self.d.arc(self._b(box), start=start, end=end, fill=hexrgb(fill), width=max(1, int(round(width * s))))

    def chord(self, box, start, end, fill=None, outline=None, width=0):
        self.d.chord(self._b(box), start=start, end=end, fill=hexrgb(fill) if fill else None,
                     outline=hexrgb(outline) if outline else None, width=max(1, int(round(width * self.s))) if outline else 0)

    def pie(self, box, start, end, fill=None, outline=None, width=0):
        self.d.pieslice(self._b(box), start=start, end=end, fill=hexrgb(fill) if fill else None,
                        outline=hexrgb(outline) if outline else None, width=max(1, int(round(width * self.s))) if outline else 0)

    pieslice = pie

    def text(self, xy, txt, fnt, fill=INK, anchor="mm", stroke=0, stroke_fill=INK, spacing=4):
        self.d.text((xy[0] * self.s, xy[1] * self.s), txt, font=fnt, fill=hexrgb(fill), anchor=anchor,
                    stroke_width=int(round(stroke * self.s)), stroke_fill=hexrgb(stroke_fill), spacing=int(spacing * self.s))

    def text_size(self, txt, fnt, stroke=0):
        b = self.d.textbbox((0, 0), txt, font=fnt, stroke_width=int(round(stroke * self.s)))
        return (b[2] - b[0]) / self.s, (b[3] - b[1]) / self.s

    def finish(self):
        if self.cs != 1.0:
            return self.img  # low-res pixel raster; caller nearest-upscales
        return self.img.resize((self.w, self.h), Image.LANCZOS)

def fnt(size, weight="Bold", family="Pixel", s=1, width=100):
    return font(family, size * s, weight, width)

# ------------------------------------------------------------------ shapes
def star_points(cx, cy, r_out, r_in=None, n=5, rot=-90):
    r_in = r_in if r_in is not None else r_out * 0.46
    pts = []
    for i in range(n * 2):
        ang = math.radians(rot + i * 180 / n)
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return pts

def heart_points(cx, cy, r, n=48):
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((cx + x * r / 17, cy + y * r / 17 + r * 0.05))
    return pts

def drop_points(cx, cy, r):
    pts = [(cx, cy - r * 1.35)]
    for i in range(0, 21):
        a = math.radians(-35 + i * (250 / 20))
        pts.append((cx + math.cos(a) * r * 0.86, cy + r * 0.25 + math.sin(a) * r * 0.86))
    return pts

def leaf_points(cx, cy, r, rot=-35):
    pts = []
    # lens shape
    for i in range(0, 21):
        t = math.pi * i / 20
        x = -r + 2 * r * i / 20
        y = -math.sin(t) * r * 0.55
        pts.append((x, y))
    for i in range(0, 21):
        t = math.pi * i / 20
        x = r - 2 * r * i / 20
        y = math.sin(t) * r * 0.55
        pts.append((x, y))
    a = math.radians(rot)
    return [(cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)) for x, y in pts]

def diamond_points(cx, cy, r):
    return [(cx, cy - r * 1.15), (cx + r * 0.85, cy), (cx, cy + r * 1.15), (cx - r * 0.85, cy)]

def bolt_points(cx, cy, r):
    base = [(0.15, -1.0), (-0.55, 0.12), (-0.08, 0.12), (-0.22, 1.0), (0.6, -0.2), (0.1, -0.2), (0.45, -1.0)]
    return [(cx + x * r, cy + y * r) for x, y in base]

def flower_points(cx, cy, r, petals=5):
    pts = []
    for i in range(petals * 2):
        ang = -math.pi / 2 + i * math.pi / petals
        rr = r if i % 2 == 0 else r * 0.62
        pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    return pts

def cloud_boxes(cx, cy, r):
    return [(cx - r * 0.55, cy - r * 0.15, cx + r * 0.35, cy + r * 0.62),
            (cx - r * 0.15, cy - r * 0.55, cx + r * 0.85, cy + r * 0.55),
            (cx + r * 0.25, cy - r * 0.05, cx + r * 1.1, cy + r * 0.62)]

def draw_glyph(p: Pen, cx, cy, r, glyph, fill=INK, outline=None, ow=0, accent=None):
    """Simple readable pictograms. `fill` is the main glyph colour."""
    g = glyph.lower()
    if g == "star":
        p.poly(star_points(cx, cy, r, r * 0.47), fill=fill, outline=outline, width=ow)
    elif g == "heart":
        p.poly(heart_points(cx, cy, r), fill=fill, outline=outline, width=ow)
    elif g in ("circle", "dot"):
        p.circle(cx, cy, r * 0.82, fill=fill, outline=outline, width=ow)
    elif g == "drop":
        p.poly(drop_points(cx, cy, r * 0.9), fill=fill, outline=outline, width=ow)
    elif g == "leaf":
        p.poly(leaf_points(cx, cy, r * 1.05, -35), fill=fill, outline=outline, width=ow)
        p.line([(cx - r * 0.5, cy + r * 0.5), (cx + r * 0.48, cy - r * 0.48)], fill=outline or accent or lighten(fill, 0.5), width=max(2, r * 0.11))
    elif g == "bolt":
        p.poly(bolt_points(cx, cy, r), fill=fill, outline=outline, width=ow)
    elif g == "diamond" or g == "gem":
        p.poly(diamond_points(cx, cy, r), fill=fill, outline=outline, width=ow)
        if accent:
            p.line([(cx - r * 0.5, cy), (cx + r * 0.5, cy)], fill=accent, width=max(2, r * 0.1))
            p.line([(cx, cy - r * 0.75), (cx - r * 0.4, cy)], fill=accent, width=max(2, r * 0.08))
            p.line([(cx, cy - r * 0.75), (cx + r * 0.4, cy)], fill=accent, width=max(2, r * 0.08))
    elif g == "moon":
        p.circle(cx, cy, r * 0.85, fill=fill, outline=outline, width=ow)
        p.circle(cx + r * 0.38, cy - r * 0.14, r * 0.68, fill=accent or CREAM)
    elif g == "flower":
        p.poly(flower_points(cx, cy, r), fill=fill, outline=outline, width=ow)
        p.circle(cx, cy, r * 0.3, fill=accent or lighten(fill, 0.6))
    elif g == "square":
        p.rrect((cx - r * 0.75, cy - r * 0.75, cx + r * 0.75, cy + r * 0.75), r * 0.28, fill=fill, outline=outline, width=ow)
    elif g == "cloud":
        for b in cloud_boxes(cx, cy + r * 0.2, r * 0.75):
            p.ellipse(b, fill=fill, outline=outline, width=ow)
        p.rrect((cx - r * 0.55, cy + r * 0.1, cx + r * 0.85, cy + r * 0.68), r * 0.28, fill=fill)
    elif g == "paw":
        p.ellipse((cx - r * 0.62, cy - r * 0.08, cx + r * 0.62, cy + r * 0.72), fill=fill, outline=outline, width=ow)
        for dx, dy, rr in [(-0.66, -0.28, 0.27), (-0.25, -0.66, 0.28), (0.25, -0.66, 0.28), (0.66, -0.28, 0.27)]:
            p.circle(cx + dx * r, cy + dy * r, rr * r, fill=fill, outline=outline, width=ow)
    elif g == "book":
        p.rrect((cx - r * 0.86, cy - r * 0.72, cx + r * 0.86, cy + r * 0.72), r * 0.16, fill=fill, outline=outline, width=ow)
        p.rrect((cx - r * 0.86, cy - r * 0.72, cx - r * 0.48, cy + r * 0.72), r * 0.14, fill=accent or darken(fill, 0.18))
        p.rrect((cx - r * 0.25, cy - r * 0.38, cx + r * 0.55, cy - r * 0.2), r * 0.07, fill=accent or CREAM)
        p.rrect((cx - r * 0.25, cy + r * 0.02, cx + r * 0.4, cy + r * 0.2), r * 0.07, fill=accent or CREAM)
    elif g == "cupcake":
        p.poly([(cx - r * 0.55, cy - r * 0.05), (cx + r * 0.55, cy - r * 0.05), (cx + r * 0.36, cy + r * 0.82), (cx - r * 0.36, cy + r * 0.82)], fill=accent or BUTTER, outline=outline, width=ow)
        for dx, dy, rr in [(-0.45, -0.2, 0.42), (0.0, -0.5, 0.5), (0.45, -0.2, 0.42)]:
            p.circle(cx + dx * r, cy + dy * r, rr * r, fill=fill, outline=outline, width=ow)
        p.circle(cx, cy - r * 0.74, r * 0.17, fill=accent or CORAL, outline=outline, width=max(2, ow * 0.6))
    elif g == "donut":
        p.circle(cx, cy, r * 0.86, fill=accent or BUTTER, outline=outline, width=ow)
        p.circle(cx, cy - r * 0.02, r * 0.72, fill=fill, outline=outline, width=max(2, ow * 0.6))
        p.circle(cx, cy, r * 0.28, fill=CORAL if accent != CORAL else CREAM, outline=outline, width=ow)
        for dx, dy in [(-0.45, -0.3), (0.42, -0.35), (0.5, 0.25), (-0.38, 0.4), (0, -0.52)]:
            p.line([(cx + dx * r - 4, cy + dy * r + 4), (cx + dx * r + 4, cy + dy * r - 4)], fill=INK, width=max(2, r * 0.08))
    elif g == "cookie":
        pts = []
        for i in range(20):
            a = 2 * math.pi * i / 20
            rr = r * (0.86 + 0.05 * math.sin(i * 2.7))
            pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
        p.poly(pts, fill=accent or "#E2AE72", outline=outline, width=ow)
        for dx, dy in [(-0.35, -0.25), (0.32, -0.3), (0.25, 0.38), (-0.3, 0.35), (0, 0.02)]:
            p.circle(cx + dx * r, cy + dy * r, r * 0.12, fill="#7A4F36")
    elif g == "macaron":
        p.ellipse((cx - r * 0.86, cy - r * 0.72, cx + r * 0.86, cy - r * 0.02), fill=fill, outline=outline, width=ow)
        p.ellipse((cx - r * 0.86, cy + r * 0.02, cx + r * 0.86, cy + r * 0.72), fill=fill, outline=outline, width=ow)
        p.rrect((cx - r * 0.78, cy - r * 0.14, cx + r * 0.78, cy + r * 0.16), r * 0.14, fill=accent or CREAM, outline=outline, width=max(2, ow * 0.7))
    elif g == "lipstick":
        p.rrect((cx - r * 0.34, cy + r * 0.02, cx + r * 0.34, cy + r * 0.86), r * 0.12, fill=accent or BUTTER, outline=outline, width=ow)
        p.rrect((cx - r * 0.28, cy - r * 0.22, cx + r * 0.28, cy + r * 0.1), r * 0.06, fill=INK if not accent else accent, outline=outline, width=ow)
        p.poly([(cx - r * 0.25, cy - r * 0.22), (cx - r * 0.25, cy - r * 0.74), (cx + r * 0.08, cy - r * 0.92), (cx + r * 0.25, cy - r * 0.74), (cx + r * 0.25, cy - r * 0.22)], fill=fill, outline=outline, width=ow)
    elif g == "bottle":
        p.rrect((cx - r * 0.48, cy - r * 0.12, cx + r * 0.48, cy + r * 0.86), r * 0.24, fill=fill, outline=outline, width=ow)
        p.rrect((cx - r * 0.2, cy - r * 0.52, cx + r * 0.2, cy - r * 0.08), r * 0.1, fill=accent or BUTTER, outline=outline, width=ow)
        p.rrect((cx - r * 0.3, cy - r * 0.84, cx + r * 0.3, cy - r * 0.5), r * 0.12, fill=lighten(fill, 0.35), outline=outline, width=ow)
        p.rrect((cx - r * 0.34, cy + r * 0.16, cx + r * 0.34, cy + r * 0.56), r * 0.1, fill=accent or CREAM)
    elif g == "compact":
        p.circle(cx, cy, r * 0.84, fill=fill, outline=outline, width=ow)
        p.circle(cx, cy, r * 0.55, fill=accent or lighten(fill, 0.45), outline=outline, width=max(2, ow * 0.7))
        p.circle(cx, cy, r * 0.14, fill=lighten(fill, 0.7), outline=outline, width=max(2, ow * 0.5))
    elif g == "polish":
        p.rrect((cx - r * 0.44, cy - r * 0.16, cx + r * 0.44, cy + r * 0.86), r * 0.22, fill=fill, outline=outline, width=ow)
        p.rrect((cx - r * 0.2, cy - r * 0.56, cx + r * 0.2, cy - r * 0.16), r * 0.08, fill=accent or BUTTER, outline=outline, width=ow)
        p.rrect((cx - r * 0.28, cy - r * 0.92, cx + r * 0.28, cy - r * 0.56), r * 0.12, fill=INK, outline=outline, width=ow)
    elif g == "lamp":
        accent_col = None if isinstance(accent, str) and accent.startswith("tier") else accent
        if accent == "tier2":
            # table lamp: shade + base
            p.poly([(cx - r * 0.62, cy - r * 0.15), (cx - r * 0.34, cy - r * 0.78), (cx + r * 0.34, cy - r * 0.78), (cx + r * 0.62, cy - r * 0.15)], fill=fill, outline=outline, width=ow)
            p.rrect((cx - r * 0.1, cy - r * 0.18, cx + r * 0.1, cy + r * 0.48), r * 0.08, fill=accent_col or BUTTER_DARK, outline=outline, width=ow)
            p.rrect((cx - r * 0.44, cy + r * 0.44, cx + r * 0.44, cy + r * 0.72), r * 0.14, fill=fill, outline=outline, width=ow)
        elif accent == "tier3":
            # floor lamp: slim stand, shade, glow
            p.line([(cx, cy - r * 0.3), (cx, cy + r * 0.75)], fill=outline or INK, width=max(4, r * 0.16))
            p.poly([(cx - r * 0.5, cy - r * 0.2), (cx - r * 0.28, cy - r * 0.78), (cx + r * 0.28, cy - r * 0.78), (cx + r * 0.5, cy - r * 0.2)], fill=fill, outline=outline, width=ow)
            p.ellipse((cx - r * 0.5, cy + r * 0.68, cx + r * 0.5, cy + r * 0.94), fill=fill, outline=outline, width=ow)
            for dx, dy in [(-0.75, -0.2), (0.75, -0.2), (-0.55, -0.65), (0.55, -0.65)]:
                p.line([(cx + dx * r * 0.82, cy + dy * r), (cx + dx * r, cy + (dy - 0.15) * r)], fill=outline or BUTTER_DARK, width=max(3, r * 0.1))
        else:
            # candle / tea light
            p.rrect((cx - r * 0.4, cy - r * 0.05, cx + r * 0.4, cy + r * 0.76), r * 0.2, fill=fill, outline=outline, width=ow)
            p.ellipse((cx - r * 0.2, cy + r * 0.48, cx + r * 0.2, cy + r * 0.76), fill=accent_col or PEACH, outline=outline, width=max(2, ow * 0.7))
            p.poly(drop_points(cx, cy - r * 0.46, r * 0.36), fill=GOLD, outline=outline, width=ow)
            p.circle(cx, cy - r * 0.34, r * 0.12, fill=CREAM)
    elif g == "plant":
        accent_col = None if isinstance(accent, str) and accent.startswith("tier") else accent
        # pot
        p.poly([(cx - r * 0.46, cy + r * 0.22), (cx + r * 0.46, cy + r * 0.22), (cx + r * 0.34, cy + r * 0.86), (cx - r * 0.34, cy + r * 0.86)], fill=accent_col or "#E9A178", outline=outline, width=ow)
        p.rrect((cx - r * 0.54, cy + r * 0.08, cx + r * 0.54, cy + r * 0.3), r * 0.1, fill=accent_col or "#E9A178", outline=outline, width=ow)
        leaves = [(-0.55, -0.35, -42, 0.62), (0.55, -0.35, 42, 0.62), (0, -0.66, 0, 0.72), (-0.2, -0.08, -75, 0.48), (0.24, -0.06, 75, 0.48)]
        if accent == "tier1":
            leaves = [(0, -0.48, -8, 0.52), (-0.35, -0.2, -55, 0.42), (0.35, -0.2, 55, 0.42)]
        elif accent == "tier2":
            leaves = [(-0.42, -0.32, -42, 0.56), (0.42, -0.32, 42, 0.56), (0, -0.6, 0, 0.62), (-0.15, -0.05, -80, 0.42), (0.15, -0.05, 80, 0.42)]
        for dx, dy, rot, sc in leaves:
            p.poly(leaf_points(cx + dx * r, cy + dy * r, r * sc, rot), fill=fill, outline=outline, width=ow,)
            p.line([(cx + dx * r - math.cos(math.radians(rot)) * r * sc * 0.7, cy + dy * r - math.sin(math.radians(rot)) * r * sc * 0.7),
                    (cx + dx * r + math.cos(math.radians(rot)) * r * sc * 0.65, cy + dy * r + math.sin(math.radians(rot)) * r * sc * 0.65)],
                   fill=darken(fill, 0.25), width=max(2, r * 0.07))
    elif g == "cushion":
        accent_col = None if isinstance(accent, str) and accent.startswith("tier") else accent
        if accent == "tier3":
            # armchair
            p.rrect((cx - r * 0.72, cy - r * 0.55, cx + r * 0.72, cy + r * 0.3), r * 0.3, fill=fill, outline=outline, width=ow)
            p.rrect((cx - r * 0.86, cy - r * 0.06, cx - r * 0.42, cy + r * 0.58), r * 0.2, fill=fill, outline=outline, width=ow)
            p.rrect((cx + r * 0.42, cy - r * 0.06, cx + r * 0.86, cy + r * 0.58), r * 0.2, fill=fill, outline=outline, width=ow)
            p.rrect((cx - r * 0.54, cy + r * 0.18, cx + r * 0.54, cy + r * 0.68), r * 0.2, fill=lighten(fill, 0.18), outline=outline, width=ow)
            p.line([(cx - r * 0.5, cy + r * 0.82), (cx - r * 0.5, cy + r * 0.96)], fill=outline or INK, width=max(4, r * 0.14))
            p.line([(cx + r * 0.5, cy + r * 0.82), (cx + r * 0.5, cy + r * 0.96)], fill=outline or INK, width=max(4, r * 0.14))
            p.circle(cx, cy - r * 0.1, r * 0.1, fill=accent_col or BUTTER, outline=outline, width=max(2, ow * 0.5))
        else:
            # pillow / cushion with corner tufts
            pts = [(cx - r * 0.78, cy - r * 0.5), (cx - r * 0.5, cy - r * 0.68), (cx + r * 0.5, cy - r * 0.68), (cx + r * 0.78, cy - r * 0.5),
                   (cx + r * 0.68, cy + r * 0.05), (cx + r * 0.82, cy + r * 0.58), (cx + r * 0.3, cy + r * 0.74), (cx - r * 0.3, cy + r * 0.74),
                   (cx - r * 0.82, cy + r * 0.58), (cx - r * 0.68, cy + r * 0.05)]
            p.poly(pts, fill=fill, outline=outline, width=ow)
            p.circle(cx, cy, r * 0.16, fill=accent_col or BUTTER, outline=outline, width=max(2, ow * 0.6))
            if accent == "tier2":
                p.circle(cx, cy + r * 0.02, r * 0.46, fill=None, outline=CREAM, width=max(3, r * 0.08))
    elif g == "helmet":
        p.pie((cx - r * 0.9, cy - r * 0.75, cx + r * 0.9, cy + r * 0.9), 180, 360, fill=fill, outline=outline, width=ow)
        p.poly([(cx - r * 0.66, cy - r * 0.08), (cx - r * 0.3, cy - r * 0.66), (cx + r * 0.05, cy - r * 0.72), (cx - r * 0.15, cy - r * 0.06)], fill=accent or CREAM)
        p.line([(cx - r * 0.9, cy - r * 0.06), (cx + r * 0.9, cy - r * 0.06)], fill=outline or INK, width=ow)
        p.arc((cx - r * 0.36, cy - r * 0.2, cx + r * 0.36, cy + r * 0.1), 0, 180, fill=outline or INK, width=max(4, r * 0.12))
    elif g == "cake":
        p.rrect((cx - r * 0.78, cy - r * 0.05, cx + r * 0.78, cy + r * 0.72), r * 0.18, fill=fill, outline=outline, width=ow)
        # icing drips
        p.rrect((cx - r * 0.78, cy - r * 0.24, cx + r * 0.78, cy + r * 0.16), r * 0.18, fill=accent or "#FFF0F5", outline=outline, width=ow)
        for dx in (-0.48, 0.05, 0.48):
            p.circle(cx + dx * r, cy + r * 0.24, r * 0.15, fill=accent or "#FFF0F5", outline=outline, width=ow)
        p.ellipse((cx - r * 0.24, cy - r * 0.66, cx + r * 0.24, cy - r * 0.2), fill=CORAL, outline=outline, width=ow)
        p.poly([(cx - r * 0.2, cy - r * 0.66), (cx - r * 0.36, cy - r * 0.84), (cx, cy - r * 0.72), (cx + r * 0.36, cy - r * 0.84), (cx + r * 0.2, cy - r * 0.66)], fill=LEAF, outline=outline, width=max(2, ow * 0.7))
    else:
        p.circle(cx, cy, r * 0.75, fill=fill, outline=outline, width=ow)

# ------------------------------------------------------------------ cats
CAT_PAL = {
    "kairi": {"fur": "#F2C777", "shade": "#C9924A", "light": "#FFF0CE", "patch": "#FFE3A8", "patch2": "#D9A55E",
              "inner_ear": "#FF9BAA", "eye": "#B8622A", "eye_hi": "#FFD27A", "collar": "#FF7A8A", "collar_dark": "#C94F6D",
              "tag": "#FFD45C", "tag_mark": "star", "nose": "#E87288", "cheek": "#FF9B8A"},
    "flash": {"fur": "#3A2F47", "shade": "#2A2036", "light": "#FFE0A8", "patch": "#F28A3C", "patch2": "#FFE0A8",
              "inner_ear": "#E58B8F", "eye": "#B8E05A", "eye_hi": "#F0FFA8", "collar": "#2F9E8F", "collar_dark": "#1E7268",
              "tag": "#D7E1EA", "tag_mark": "circle", "nose": "#FF7A8A", "cheek": "#F28A3C"},
    "yoongi": {"fur": "#8E9AB8", "shade": "#647092", "light": "#F2E0C8", "patch": "#E8AE92", "patch2": "#F8E8D6",
               "inner_ear": "#E996A6", "eye": "#6A5E92", "eye_hi": "#B7A6F0", "collar": "#B79BFF", "collar_dark": "#7455B8",
               "tag": "#FFE38A", "tag_mark": "moon", "nose": "#E07A90", "cheek": "#E8A0A0"},
}

def _tail(p: Pen, pts, width, fur, shade, patches=None):
    p.line(pts, fill=INK, width=width + 30)
    p.line(pts, fill=fur, width=width)
    # add stripes/patches along the tail
    for i, (x, y) in enumerate(patches or []):
        p.circle(x, y, width * 0.42, fill=shade if i % 2 == 0 else "#F2A24B")

def _cat_ear(p, pal, cx, cy, side, ow=18):
    # side -1 left, +1 right. Triangle with rounded tip + inner ear
    if side < 0:
        pts = [(cx - 150, cy + 36), (cx - 138, cy - 108), (cx - 44, cy - 70)]
        inner = [(cx - 119, cy + 10), (cx - 112, cy - 68), (cx - 68, cy - 48)]
    else:
        pts = [(cx + 150, cy + 36), (cx + 138, cy - 108), (cx + 44, cy - 70)]
        inner = [(cx + 119, cy + 10), (cx + 112, cy - 68), (cx + 68, cy - 48)]
    p.poly(pts, fill=pal["fur"], outline=INK, width=ow)
    p.poly(inner, fill=pal["inner_ear"])
    # patch on one ear for torties
    if pal is CAT_PAL["flash"]:
        p.circle(cx + side * 105, cy - 58, 26, fill=pal["patch"])
    elif pal is CAT_PAL["yoongi"]:
        p.circle(cx - side * 112, cy - 48, 22, fill=pal["patch2"])

def draw_cat_body(p: Pen, name, cx, cy, scale=1.0, pose=None, ow=18):
    """Draw a full cat at design coords. (cx,cy) is the centre of the composition; body spans ~420 high."""
    pal = CAT_PAL[name]
    S = scale
    def E(x, y, rx, ry):  # helper ellipse box relative to cx,cy
        return (cx + x * S, cy + y * S, cx + (x + rx) * S, cy + (y + ry) * S)
    def C(x, y, r, **kw): p.circle(cx + x * S, cy + y * S, r * S, **kw)
    def L(pts, fill=INK, width=6, **kw):
        p.line([(cx + x * S, cy + y * S) for x, y in pts], fill=fill, width=width * S, **kw)
    def P(pts, fill=None, outline=None, width=0):
        p.poly([(cx + x * S, cy + y * S) for x, y in pts], fill=fill, outline=outline, width=width * S)
    def R(x0, y0, x1, y1, r, fill=None, outline=None, width=0):
        p.rrect((cx + x0 * S, cy + y0 * S, cx + x1 * S, cy + y1 * S), r * S, fill=fill, outline=outline, width=width * S)

    def eye(ex, ey, rx=29, ry=33, lidded=0.0, color=None, sparkle=True, closed=False, happy=False):
        if closed or happy:
            # happy closed arc ^
            L([(ex - 24, ey + 6), (ex - 10, ey - 12), (ex + 2, ey - 15), (ex + 14, ey - 10), (ex + 25, ey + 6)], fill=INK, width=11)
            return
        p.ellipse(E(ex - rx, ey - ry, rx * 2, ry * 2), fill=INK)
        p.ellipse(E(ex - rx + 5, ey - ry + 5, (rx - 5) * 2, (ry - 5) * 2), fill=lighten(color or pal["eye"], 0.15))
        C(ex, ey + 2, rx * 0.56, fill=INK)
        C(ex - rx * 0.28, ey - ry * 0.32, rx * 0.24, fill="#FFFFFF")
        if sparkle: C(ex + rx * 0.26, ey + ry * 0.25, rx * 0.12, fill="#FFFFFF")
        if lidded > 0:
            # eyelid covering top part
            p.chord((cx + (ex - rx - 2) * S, cy + (ey - ry - 4) * S, cx + (ex + rx + 2) * S, cy + (ey + ry + 4) * S), 180, 360, fill=pal["fur"])
            L([(ex - rx - 2, ey - ry * lidded), (ex + rx + 2, ey - ry * lidded)], fill=INK, width=10)
            # redraw lower pupil dot so it reads sleepy
            C(ex - rx * 0.22, ey + ry * 0.12, rx * 0.15, fill="#FFFFFF")

    if name == "kairi":
        # --- Kairi: sitting upright, duster raised, tail curled
        # tail curling around base
        _tail(p, [(cx - 120 * S, cy + 168 * S), (cx - 190 * S, cy + 160 * S), (cx - 212 * S, cy + 112 * S), (cx - 186 * S, cy + 90 * S),
                  (cx - 150 * S, cy + 112 * S)], 54 * S, pal["fur"], pal["shade"], [(cx - 205 * S, cy + 138 * S), (cx - 208 * S, cy + 103 * S)])
        # body
        p.ellipse(E(-138, -44, 276, 292), fill=pal["fur"], outline=INK, width=ow * S)
        # belly light
        p.ellipse(E(-84, 34, 168, 202), fill=pal["light"])
        # haunch shade
        p.ellipse(E(-112, 120, 92, 112), fill=pal["shade"], outline=None)
        p.ellipse(E(22, 120, 92, 112), fill=pal["shade"], outline=None)
        # redraw body outline
        p.ellipse(E(-138, -44, 276, 292), fill=None, outline=INK, width=ow * S)
        # front paws (cream socks)
        R(-86, 188, -20, 240, 28, fill=pal["light"], outline=INK, width=ow * S)
        R(20, 188, 86, 240, 28, fill=pal["light"], outline=INK, width=ow * S)
        # toe lines
        L([(-60, 220), (-60, 238)], width=6); L([(-42, 220), (-42, 238)], width=6)
        L([(42, 220), (42, 238)], width=6); L([(60, 220), (60, 238)], width=6)
        # raised arm holding duster (right side)
        p.line([(cx + 100 * S, cy + 20 * S), (cx + 176 * S, cy - 28 * S), (cx + 196 * S, cy - 86 * S)], fill=INK, width=74 * S)
        p.line([(cx + 100 * S, cy + 20 * S), (cx + 176 * S, cy - 28 * S), (cx + 196 * S, cy - 86 * S)], fill=pal["fur"], width=40 * S)
        C(198, -92, 28, fill=pal["light"], outline=INK, width=ow * S)
        # feather duster: handle + fluffy top
        L([(204, -98), (262, -168)], fill=INK, width=24)
        L([(204, -98), (262, -168)], fill=BUTTER_DARK, width=10)
        for dx, dy, rr in [(-6, -194, 48), (36, -168, 44), (70, -196, 38), (18, -224, 42), (54, -228, 34), (92, -168, 28)]:
            C(262 + dx * 0.8, -86 + dy * 0.8, rr * 0.82, fill=BUTTER, outline=INK, width=ow * S * 0.7)
        for dx, dy, rr in [(2, -200, 36), (34, -178, 34), (62, -198, 28), (22, -218, 30)]:
            C(262 + dx * 0.8, -86 + dy * 0.8, rr * 0.82, fill=lighten(BUTTER, 0.4))
        # head
        hx, hy = 0, -146
        _cat_ear(p, pal, cx + hx * S, cy + hy * S, -1, ow=ow * S)
        _cat_ear(p, pal, cx + hx * S, cy + hy * S, 1, ow=ow * S)
        p.ellipse((cx + (hx - 172) * S, cy + (hy - 140) * S, cx + (hx + 172) * S, cy + (hy + 150) * S), fill=pal["fur"], outline=INK, width=ow * S)
        # forehead cream stripe + cheek fluff
        p.ellipse((cx + (hx - 42) * S, cy + (hy - 134) * S, cx + (hx + 42) * S, cy + (hy - 50) * S), fill=pal["light"])
        p.ellipse((cx + (hx - 126) * S, cy + (hy + 22) * S, cx + (hx - 48) * S, cy + (hy + 112) * S), fill=pal["light"])
        p.ellipse((cx + (hx + 48) * S, cy + (hy + 22) * S, cx + (hx + 126) * S, cy + (hy + 112) * S), fill=pal["light"])
        p.ellipse((cx + (hx - 172) * S, cy + (hy - 140) * S, cx + (hx + 172) * S, cy + (hy + 150) * S), fill=None, outline=INK, width=ow * S)
        # cheeks
        p.ellipse((cx + (hx - 132) * S, cy + (hy + 42) * S, cx + (hx - 86) * S, cy + (hy + 74) * S), fill=mix(pal["fur"], pal["cheek"], 0.55))
        p.ellipse((cx + (hx + 86) * S, cy + (hy + 42) * S, cx + (hx + 132) * S, cy + (hy + 74) * S), fill=mix(pal["fur"], pal["cheek"], 0.55))
        eye(hx - 64, hy + 6, 30, 34, color=pal["eye"])
        eye(hx + 64, hy + 6, 30, 34, color=pal["eye"])
        # little eyebrows
        L([(hx - 84, hy - 44), (hx - 60, hy - 50), (hx - 42, hy - 44)], width=7)
        L([(hx + 42, hy - 44), (hx + 60, hy - 50), (hx + 84, hy - 44)], width=7)
        # nose + mouth
        P([(hx - 17, hy + 46), (hx + 17, hy + 46), (hx, hy + 64)], fill=pal["nose"], outline=INK, width=7)
        L([(hx, hy + 64), (hx, hy + 74)], width=7)
        L([(hx, hy + 74), (hx - 20, hy + 90), (hx - 42, hy + 80)], width=8)
        L([(hx, hy + 74), (hx + 20, hy + 90), (hx + 42, hy + 80)], width=8)
        # whiskers
        for sgn in (-1, 1):
            L([(hx + sgn * 104, hy + 70), (hx + sgn * 158, hy + 52)], width=6)
            L([(hx + sgn * 104, hy + 86), (hx + sgn * 158, hy + 98)], width=6)
        # collar + star tag
        _collar(p, pal, hx, hy + 126, 118, S, cx, cy, ow)
        C(0, 276, 2, fill=None)

    elif name == "flash":
        # --- Flash: pouncing after a yarn ball, big meow
        # tail up behind
        _tail(p, [(cx + 98 * S, cy + 70 * S), (cx + 168 * S, cy + 32 * S), (cx + 196 * S, cy - 46 * S), (cx + 178 * S, cy - 128 * S)],
              58 * S, pal["fur"], pal["patch"], [(cx + 178 * S, cy + 2 * S), (cx + 192 * S, cy - 58 * S), (cx + 183 * S, cy - 104 * S)])
        # back legs / body arcing left
        p.ellipse(E(-118, 26, 250, 214), fill=pal["fur"], outline=INK, width=ow * S)
        # tortie patches on body
        p.ellipse(E(-66, 74, 132, 114), fill=pal["patch"])
        p.ellipse(E(40, 108, 74, 80), fill=pal["patch2"])
        p.ellipse(E(-118, 26, 250, 214), fill=None, outline=INK, width=ow * S)
        # belly light
        p.ellipse(E(-74, 118, 150, 100), fill=pal["light"])
        # back paw
        p.ellipse(E(-158, 168, 112, 72), fill=pal["light"], outline=INK, width=ow * S)
        L([(-112, 214), (-108, 234)], width=6); L([(-86, 216), (-84, 236)], width=6)
        # front legs stretching to yarn ball at right
        p.line([(cx + 30 * S, cy + 70 * S), (cx + 130 * S, cy + 104 * S), (cx + 220 * S, cy + 118 * S)], fill=INK, width=72 * S)
        p.line([(cx + 30 * S, cy + 70 * S), (cx + 130 * S, cy + 104 * S), (cx + 220 * S, cy + 118 * S)], fill=pal["fur"], width=38 * S)
        C(232, 122, 30, fill=pal["light"], outline=INK, width=ow * S)
        p.line([(cx + 52 * S, cy + 106 * S), (cx + 140 * S, cy + 142 * S), (cx + 212 * S, cy + 152 * S)], fill=INK, width=72 * S)
        p.line([(cx + 52 * S, cy + 106 * S), (cx + 140 * S, cy + 142 * S), (cx + 212 * S, cy + 152 * S)], fill=pal["fur"], width=38 * S)
        C(224, 156, 30, fill=pal["light"], outline=INK, width=ow * S)
        # yarn ball bottom right
        C(268, 216, 76, fill=CORAL, outline=INK, width=ow * S)
        for d in (-1, 1):
            p.arc((cx + (268 - 70) * S, cy + (216 - 58) * S, cx + (268 + 70) * S, cy + (216 + 58) * S), 200 if d < 0 else 20, 340 if d < 0 else 160, fill=CREAM, width=9 * S)
        L([(268, 182), (232, 140), (198, 150)], fill=INK, width=12)
        L([(268, 182), (232, 140), (198, 150)], fill=CORAL, width=5)
        # head, tilted with open mouth
        hx, hy = -14, -128
        p.img  # no-op
        _cat_ear(p, pal, cx + hx * S, cy + hy * S, -1, ow=ow * S)
        _cat_ear(p, pal, cx + hx * S, cy + hy * S, 1, ow=ow * S)
        p.ellipse((cx + (hx - 170) * S, cy + (hy - 138) * S, cx + (hx + 170) * S, cy + (hy + 150) * S), fill=pal["fur"], outline=INK, width=ow * S)
        # orange/cream tortie patches
        p.ellipse((cx + (hx - 130) * S, cy + (hy - 100) * S, cx + (hx - 46) * S, cy + (hy - 20) * S), fill=pal["patch"])
        p.ellipse((cx + (hx + 58) * S, cy + (hy + 30) * S, cx + (hx + 132) * S, cy + (hy + 112) * S), fill=pal["patch2"])
        p.ellipse((cx + (hx - 116) * S, cy + (hy + 32) * S, cx + (hx - 56) * S, cy + (hy + 104) * S), fill=pal["light"])
        # muzzle
        p.ellipse((cx + (hx - 70) * S, cy + (hy + 34) * S, cx + (hx + 2) * S, cy + (hy + 104) * S), fill=pal["light"])
        p.ellipse((cx + (hx - 2) * S, cy + (hy + 34) * S, cx + (hx + 70) * S, cy + (hy + 104) * S), fill=pal["light"])
        p.ellipse((cx + (hx - 170) * S, cy + (hy - 138) * S, cx + (hx + 170) * S, cy + (hy + 150) * S), fill=None, outline=INK, width=ow * S)
        # eyes wide, golden-green
        eye(hx - 64, hy - 12, 33, 37, color=pal["eye"])
        eye(hx + 64, hy - 12, 33, 37, color=pal["eye"])
        # open meow mouth
        p.ellipse((cx + (hx - 42) * S, cy + (hy + 58) * S, cx + (hx + 42) * S, cy + (hy + 128) * S), fill=INK)
        p.ellipse((cx + (hx - 32) * S, cy + (hy + 70) * S, cx + (hx + 32) * S, cy + (hy + 124) * S), fill="#F27D8F")
        p.ellipse((cx + (hx - 20) * S, cy + (hy + 96) * S, cx + (hx + 20) * S, cy + (hy + 126) * S), fill=CORAL)
        # tiny fangs
        P([(hx - 30, hy + 62), (hx - 20, hy + 84), (hx - 10, hy + 62)], fill="#FFFFFF", outline=INK, width=4)
        P([(hx + 10, hy + 62), (hx + 20, hy + 84), (hx + 30, hy + 62)], fill="#FFFFFF", outline=INK, width=4)
        # nose
        P([(hx - 15, hy + 38), (hx + 15, hy + 38), (hx, hy + 56)], fill=pal["nose"], outline=INK, width=7)
        # whiskers
        for sgn in (-1, 1):
            L([(hx + sgn * 98, hy + 62), (hx + sgn * 162, hy + 42)], width=6)
            L([(hx + sgn * 98, hy + 82), (hx + sgn * 164, hy + 90)], width=6)
        # collar + bell
        _collar(p, pal, hx, hy + 130, 120, S, cx, cy, ow, bell=True)
        # meow lines near mouth
        for dx, dy in [(-160, 44), (-174, 78), (-160, 112)]:
            L([(hx + dx, hy + dy), (hx + dx - 26, hy + dy + (dy - 78) * 0.3)], fill=CORAL, width=10 * S)
        # tiny chaos sparkles
        draw_glyph(p, cx + 150 * S, cy - 220 * S, 20 * S, "bolt", fill=GOLD, outline=INK, ow=7 * S)

    else:
        # --- Yoongi: curled up hugging a mint cushion, sleepy
        # tail wrapped in front
        _tail(p, [(cx - 170 * S, cy + 168 * S), (cx - 74 * S, cy + 232 * S), (cx + 84 * S, cy + 234 * S), (cx + 190 * S, cy + 186 * S),
                  (cx + 214 * S, cy + 128 * S)], 56 * S, pal["fur"], pal["patch"], [(cx - 112 * S, cy + 218 * S), (cx + 20 * S, cy + 240 * S), (cx + 148 * S, cy + 212 * S)])
        # body curled (large mound)
        p.ellipse(E(-196, -30, 392, 272), fill=pal["fur"], outline=INK, width=ow * S)
        # patches on body
        p.ellipse(E(-156, 22, 128, 116), fill=pal["patch"])
        p.ellipse(E(72, 42, 102, 132), fill=pal["light"])
        p.ellipse(E(-60, 116, 150, 104), fill=pal["patch2"])
        p.ellipse(E(-196, -30, 392, 272), fill=None, outline=INK, width=ow * S)
        # head leaning on cushion, slightly left
        hx, hy = -28, -138
        _cat_ear(p, pal, cx + hx * S, cy + hy * S, -1, ow=ow * S)
        _cat_ear(p, pal, cx + hx * S, cy + hy * S, 1, ow=ow * S)
        p.ellipse((cx + (hx - 170) * S, cy + (hy - 138) * S, cx + (hx + 170) * S, cy + (hy + 148) * S), fill=pal["fur"], outline=INK, width=ow * S)
        # tortie patches: peach right side, cream muzzle
        p.ellipse((cx + (hx + 46) * S, cy + (hy - 110) * S, cx + (hx + 140) * S, cy + (hy - 12) * S), fill=pal["patch"])
        p.ellipse((cx + (hx - 122) * S, cy + (hy + 26) * S, cx + (hx - 50) * S, cy + (hy + 110) * S), fill=pal["patch2"])
        p.ellipse((cx + (hx - 86) * S, cy + (hy + 40) * S, cx + (hx + 86) * S, cy + (hy + 132) * S), fill=pal["light"])
        p.ellipse((cx + (hx - 170) * S, cy + (hy - 138) * S, cx + (hx + 170) * S, cy + (hy + 148) * S), fill=None, outline=INK, width=ow * S)
        # sleepy half-lidded eyes
        eye(hx - 62, hy + 12, 31, 34, color=pal["eye"], lidded=0.22)
        eye(hx + 62, hy + 12, 31, 34, color=pal["eye"], lidded=0.22)
        # brows gently relaxed
        L([(hx - 84, hy - 30), (hx - 44, hy - 36)], width=7); L([(hx + 44, hy - 36), (hx + 84, hy - 30)], width=7)
        # nose + sleepy smile
        P([(hx - 15, hy + 54), (hx + 15, hy + 54), (hx, hy + 70)], fill=pal["nose"], outline=INK, width=7)
        L([(hx, hy + 70), (hx, hy + 80)], width=7)
        L([(hx, hy + 80), (hx - 18, hy + 94), (hx - 38, hy + 84)], width=8)
        L([(hx, hy + 80), (hx + 18, hy + 94), (hx + 38, hy + 84)], width=8)
        # whiskers
        for sgn in (-1, 1):
            L([(hx + sgn * 104, hy + 78), (hx + sgn * 158, hy + 64)], width=6)
            L([(hx + sgn * 104, hy + 94), (hx + sgn * 156, hy + 106)], width=6)
        # blush
        p.ellipse((cx + (hx - 130) * S, cy + (hy + 54) * S, cx + (hx - 88) * S, cy + (hy + 84) * S), fill=mix(pal["fur"], pal["cheek"], 0.5))
        p.ellipse((cx + (hx + 88) * S, cy + (hy + 54) * S, cx + (hx + 130) * S, cy + (hy + 84) * S), fill=mix(pal["fur"], pal["cheek"], 0.5))
        _collar(p, pal, hx, hy + 130, 118, S, cx, cy, ow)
        # cosy mint cushion hugged in front (plump pillow, tufted corners, soft seam)
        cx0 = 34
        # corner tufts behind the pillow
        for dx, dy in [(-122, -82), (122, -82), (-122, 86), (122, 86)]:
            p.circle(cx + (cx0 + dx) * S, cy + (98 + dy) * S, 20 * S, fill=MINT, outline=INK, width=ow * S)
        p.rrect((cx + (cx0 - 134) * S, cy + (34) * S, cx + (cx0 + 134) * S, cy + (202) * S), 62 * S, fill=MINT, outline=INK, width=ow * S)
        # soft highlight + seam cross + centre button
        p.rrect((cx + (cx0 - 92) * S, cy + (56) * S, cx + (cx0 + 30) * S, cy + (76) * S), 10 * S, fill=lighten(MINT, 0.55))
        p.line([(cx + (cx0 - 118) * S, cy + (118) * S), (cx + (cx0 + 118) * S, cy + (118) * S)], fill=darken(MINT, 0.14), width=6 * S)
        p.line([(cx + (cx0) * S, cy + (48) * S), (cx + (cx0) * S, cy + (188) * S)], fill=darken(MINT, 0.14), width=6 * S)
        p.circle(cx + (cx0 + 118) * S, cy + (118) * S, 17 * S, fill=lighten(MINT, 0.35), outline=INK, width=7 * S)
        # paw over the cushion
        R(cx0 - 132, 92, cx0 - 54, 172, 32, fill=pal["light"], outline=INK, width=ow * S)
        L([(cx0 - 112, 126), (cx0 - 112, 158)], width=6); L([(cx0 - 92, 124), (cx0 - 92, 160)], width=6); L([(cx0 - 72, 126), (cx0 - 72, 158)], width=6)
        # zzz
        for i, (zx, zy, zs) in enumerate([(132, -160, 24), (166, -204, 30), (206, -252, 36)]):
            draw_glyph(p, cx + zx * S, cy + zy * S, zs * S, "moon", fill=LILAC, outline=INK, ow=6 * S, accent=lighten("#F3EDFC", 0.2))

def _collar(p: Pen, pal, hx, y, half_w, S, cx, cy, ow, bell=False):
    # band
    p.rrect((cx + (hx - half_w) * S, cy + (y - 12) * S, cx + (hx + half_w) * S, cy + (y + 26) * S), 28 * S,
            fill=pal["collar"], outline=INK, width=ow * S * 0.9)
    # little shine stripe
    p.rrect((cx + (hx - half_w + 24) * S, cy + (y - 2) * S, cx + (hx - half_w + 64) * S, cy + (y + 8) * S), 5 * S, fill=lighten(pal["collar"], 0.45))
    # tag
    if pal["tag_mark"] == "star":
        p.poly(star_points(cx + hx * S, cy + (y + 48) * S, 28 * S, 13 * S), fill=pal["tag"], outline=INK, width=ow * S * 0.75)
    elif pal["tag_mark"] == "moon":
        p.circle(cx + hx * S, cy + (y + 48) * S, 26 * S, fill=pal["tag"], outline=INK, width=ow * S * 0.75)
        p.circle(cx + (hx + 10) * S, cy + (y + 42) * S, 19 * S, fill=pal["collar"])
    else:
        p.circle(cx + hx * S, cy + (y + 48) * S, 24 * S, fill=pal["tag"], outline=INK, width=ow * S * 0.75)
        p.circle(cx + hx * S, cy + (y + 52) * S, 7 * S, fill=INK)

def make_cat(name, size=768):
    """Hi-bit pixel sprite: rasterised at 256x256 hard pixels, nearest-upscaled 3x to 768x768."""
    cs = 1.0 / 3.0
    p = Pen(size, size, 1, cs)
    # dithered ground shadow in hard pixel steps
    p.ellipse((size * 0.18, size * 0.81, size * 0.82, size * 0.915), fill=hexrgb(INK, 36))
    p.ellipse((size * 0.27, size * 0.845, size * 0.73, size * 0.905), fill=hexrgb(INK, 42))
    draw_cat_body(p, name, size * 0.49, size * 0.50, scale=size / 768 * 0.98, ow=20)
    return pixelize(p.img, size, size)

# ------------------------------------------------------------------ logo
def make_logo(w=1200, h=600):
    """Hi-bit pixel logo: 300x150 pixel raster, nearest-upscaled 4x to 1200x600."""
    cs = 0.25
    p = Pen(w, h, 1, cs)
    # pixel window glint blocks behind the wordmark
    for gx, gy, gw, gh, col in [(28, 34, 14, 14, GOLD), (292, 78, 12, 12, MINT), (34, 126, 12, 12, SKY_DARK), (284, 134, 10, 10, CORAL)]:
        p.poly(star_points(gx, gy, gw, gw * 0.34, 4, 0), fill=col, outline=INK, width=7)
    lines = [("Cat Chaos", 184, 158, [CORAL, GOLD, TEAL, SKY_DARK, LILAC_DARK, DEEP_CORAL], [4, -10, 4, -8, 2, -4]),
             ("Cleanup", 204, 404, [TEAL, SKY_DARK, LILAC_DARK, CORAL, BUTTER_DARK], [2, -6, 4, -4, 4])]
    bounds = []
    for txt, size, y, cols, dy in lines:
        f = fnt(size, "Bold", "Pixel", p.s, 98)
        widths = [p.text_size(ch, f, stroke=10)[0] for ch in txt]
        gap = 0
        total = sum(widths) + gap * (len(txt) - 1)
        x = (w - total) / 2
        x_start = x
        for i, ch in enumerate(txt):
            cw = widths[i]
            if ch == " ":
                x += cw * 0.72
                continue
            col = cols[i % len(cols)]
            yy = y + dy[i % len(dy)]
            # hard pixel extrusion + drop shadow
            p.text((x + cw / 2 + 4, yy + 14), ch, f, fill=DEEP_CORAL if i % 2 else LILAC_DARK, anchor="mm", stroke=18, stroke_fill=INK)
            p.text((x + cw / 2, yy), ch, f, fill=col, anchor="mm", stroke=18, stroke_fill=INK)
            p.text((x + cw / 2, yy), ch, f, fill=col, anchor="mm", stroke=7, stroke_fill=CREAM)
            p.text((x + cw / 2, yy), ch, f, fill=col, anchor="mm")
            x += cw + gap
        bounds.append((x_start, x - gap, y, size, widths[0]))
    # cat ears peeking over the C of Cat
    x0, _, _, _, cw0 = bounds[0]
    p.poly([(x0 + 6, 112), (x0 + 24, 28), (x0 + cw0 * 0.52, 86)], fill=CORAL, outline=INK, width=16)
    p.poly([(x0 + 24, 96), (x0 + 32, 54), (x0 + cw0 * 0.4, 84)], fill=ROSE)
    p.poly([(x0 + cw0 * 0.5, 88), (x0 + cw0 * 0.88, 22), (x0 + cw0 - 4, 100)], fill=CORAL, outline=INK, width=16)
    p.poly([(x0 + cw0 * 0.62, 84), (x0 + cw0 * 0.84, 46), (x0 + cw0 * 0.94, 92)], fill=ROSE)
    # pixel paw print top right
    draw_glyph(p, w - 64, 76, 36, "paw", fill=PEACH, outline=INK, ow=10)
    # stars in the margins
    for x, y, r, c in [(w - 170, 24, 18, GOLD), (36, 526, 18, CORAL), (38, 30, 17, MINT), (w - 52, 548, 14, SKY)]:
        p.poly(star_points(x, y, r, r * 0.34, 4, -90), fill=c, outline=INK, width=8)
    # mini pixel feather duster tucked bottom-right, clear of the wordmark
    p.line([(w - 102, h - 24), (w - 78, h - 70)], fill=INK, width=22)
    p.line([(w - 102, h - 24), (w - 78, h - 70)], fill=BUTTER_DARK, width=9)
    for dx, dy, rr in [(-80, -80, 22), (-56, -96, 20), (-38, -70, 18), (-62, -60, 18)]:
        p.circle(w + dx, h + dy, rr, fill=GOLD, outline=INK, width=9)
    for dx, dy, rr in [(-78, -82, 11), (-58, -94, 10), (-44, -72, 8)]:
        p.circle(w + dx, h + dy, rr, fill=lighten(BUTTER, 0.45))
    low = p.finish()
    return pixelize(low, w, h)

# ------------------------------------------------------------------ rooms
def _window(p: Pen, x, y, w, h, frame="#FFFDF8", sky="#BFE4FF", curtain=CORAL, bars=True):
    p.rrect((x - 16, y - 16, x + w + 16, y + h + 16), 28, fill=frame, outline=INK, width=9)
    p.rrect((x, y, x + w, y + h), 16, fill=sky, outline=INK, width=7)
    # clouds + sun
    p.circle(x + w * 0.72, y + h * 0.28, min(w, h) * 0.13, fill=GOLD)
    p.ellipse((x + w * 0.12, y + h * 0.56, x + w * 0.46, y + h * 0.76), fill="#FFFFFF")
    p.ellipse((x + w * 0.34, y + h * 0.5, x + w * 0.7, y + h * 0.77), fill="#FFFFFF")
    if bars:
        p.line([(x + w / 2, y), (x + w / 2, y + h)], fill=INK, width=7)
        p.line([(x, y + h / 2), (x + w, y + h / 2)], fill=INK, width=7)
    # curtains
    p.poly([(x - 38, y - 30), (x + w * 0.22, y - 30), (x + w * 0.16, y + h * 0.46), (x + w * 0.05, y + h + 26), (x - 38, y + h + 26)], fill=curtain, outline=INK, width=8)
    p.poly([(x + w + 38, y - 30), (x + w * 0.78, y - 30), (x + w - 22, y + h * 0.44), (x + w - 8, y + h + 26), (x + w + 38, y + h + 26)], fill=curtain, outline=INK, width=8)
    p.rrect((x - 46, y - 38, x + w + 46, y - 18), 10, fill=frame, outline=INK, width=7)

def _plant_pot(p: Pen, x, y, s=1.0, leaf_color=TEAL, pot_color="#F2A97E"):
    # y is pot top centre
    for dx, dy, rot, sc in [(-42, -50, -38, 54), (42, -52, 38, 54), (0, -84, 0, 62), (-16, -12, -72, 38), (20, -12, 72, 38)]:
        p.poly(leaf_points(x + dx * s, y + dy * s, sc * s, rot), fill=leaf_color, outline=INK, width=8)
    p.poly([(x - 46 * s, y), (x + 46 * s, y), (x + 36 * s, y + 70 * s), (x - 36 * s, y + 70 * s)], fill=pot_color, outline=INK, width=8)
    p.rrect((x - 54 * s, y - 10 * s, x + 54 * s, y + 14 * s), 9, fill=pot_color, outline=INK, width=8)

def _frame(p: Pen, x, y, w, h, art="#FFE39A", frame="#FFFDF8"):
    p.rrect((x, y, x + w, y + h), 14, fill=frame, outline=INK, width=9)
    p.rrect((x + 14, y + 14, x + w - 14, y + h - 14), 8, fill=art, outline=INK, width=6)
    # tiny heart / hill inside
    p.circle(x + w * 0.36, y + h * 0.4, min(w, h) * 0.12, fill=lighten(frame, 0.4))
    p.poly([(x + 24, y + h - 24), (x + w * 0.5, y + h * 0.48), (x + w - 24, y + h - 24)], fill=TEAL)

def _rug(p: Pen, cx, cy, w, h, color="#FFD0B3", stripe="#FFF0D8"):
    p.ellipse((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), fill=color, outline=INK, width=10)
    p.ellipse((cx - w * 0.38, cy - h * 0.34, cx + w * 0.38, cy + h * 0.34), fill=None, outline=stripe, width=12)
    p.ellipse((cx - w * 0.2, cy - h * 0.18, cx + w * 0.2, cy + h * 0.18), fill=None, outline=stripe, width=8)

def draw_room(p: Pen, w, h, room="kitchen", palette=None, detail=True, label=True, seed=1):
    """Draw a cozy empty-ish room background filling w x h."""
    pal = palette or ROOM_PAL.get(room, ROOM_PAL["kitchen"])
    wall, floor, accent, trim = pal["wall"], pal["floor"], pal["accent"], pal.get("trim", "#FFFDF8")
    floor_y = h * 0.64
    # wall
    p.rect((0, 0, w, floor_y), fill=wall)
    # hi-bit pixel cornice + dithered light band along the top of the wall
    p.rect((0, 0, w, 30), fill=lighten(wall, 0.28))
    p.line([(0, 30), (w, 30)], fill=darken(wall, 0.28), width=10)
    for gx in range(0, int(w), 72):
        p.rect((gx + 10, 42, gx + 46, 58), fill=lighten(wall, 0.24))
        p.rect((gx + 52, 66, gx + 64, 78), fill=lighten(wall, 0.2))
        p.rect((gx + 52, 108, gx + 60, 116), fill=darken(wall, 0.12))
    # subtle wallpaper dots / stripes
    if room in ("kitchen", "cafe", "vanity", "bedroom"):
        step = 74
        for gy in range(40, int(floor_y) - 20, step):
            for gx in range(40 + (0 if (gy // step) % 2 == 0 else step // 2), w, step):
                p.rect((gx - 6, gy - 6, gx + 6, gy + 6), fill=lighten(wall, 0.45))
    elif room in ("bathroom", "yard"):
        # tiles
        step = 92
        for gy in range(0, int(floor_y), step):
            p.line([(0, gy), (w, gy)], fill=lighten(wall, 0.6), width=8)
        for gx in range(0, w, step):
            p.line([(gx, 0), (gx, floor_y)], fill=lighten(wall, 0.6), width=8)
    elif room in ("wardrobe", "storeroom"):
        for gx in range(0, w, 64):
            p.line([(gx, 0), (gx, floor_y)], fill=lighten(wall, 0.3), width=8)
    else:
        # study panel moulding
        p.rrect((30, 40, w - 30, floor_y - 36), 26, fill=None, outline=lighten(wall, 0.42), width=8)
    # floor
    p.rect((0, floor_y, w, h), fill=floor)
    # floor boards
    for i, gy in enumerate([floor_y + 46, floor_y + 118, floor_y + 198, floor_y + 272]):
        p.line([(0, gy), (w, gy)], fill=darken(floor, 0.14), width=7)
        off = 90 * (i % 3)
        for gx in range(off, int(w), 270):
            p.line([(gx, gy - (46 if i else 0)), (gx, gy)], fill=darken(floor, 0.1), width=6)
    # baseboard
    p.rect((0, floor_y - 26, w, floor_y + 8), fill=trim)
    p.line([(0, floor_y - 26), (w, floor_y - 26)], fill=INK, width=8)
    p.line([(0, floor_y + 8), (w, floor_y + 8)], fill=INK, width=8)
    # rug centre foreground
    _rug(p, w * 0.5, h * 0.85, w * 0.58, h * 0.2, color=lighten(accent, 0.25), stripe=lighten(trim, 0.3))

    if room == "kitchen":
        _window(p, w * 0.07, h * 0.10, w * 0.25, h * 0.3, curtain=CORAL)
        # upper cabinets right
        p.rrect((w * 0.62, h * 0.08, w * 0.93, h * 0.3), 20, fill=lighten(accent, 0.2), outline=INK, width=9)
        p.line([(w * 0.775, h * 0.08), (w * 0.775, h * 0.3)], fill=INK, width=7)
        p.circle(w * 0.75, h * 0.19, 9, fill=BUTTER, outline=INK, width=5)
        p.circle(w * 0.80, h * 0.19, 9, fill=BUTTER, outline=INK, width=5)
        # counter right with drawers
        p.rrect((w * 0.60, h * 0.5, w * 0.95, h * 0.82), 22, fill="#FFF3E2", outline=INK, width=10)
        p.rrect((w * 0.58, h * 0.47, w * 0.97, h * 0.54), 16, fill=lighten(accent, 0.1), outline=INK, width=9)
        p.line([(w * 0.60, h * 0.66), (w * 0.95, h * 0.66)], fill=INK, width=7)
        p.circle(w * 0.71, h * 0.6, 8, fill=INK); p.circle(w * 0.84, h * 0.6, 8, fill=INK)
        p.circle(w * 0.71, h * 0.74, 8, fill=INK); p.circle(w * 0.84, h * 0.74, 8, fill=INK)
        # fruit bowl on counter
        p.pieslice((w * 0.64, h * 0.36, w * 0.76, h * 0.5), 0, 180, fill=SKY, outline=INK, width=8)
        p.circle(w * 0.67, h * 0.40, 17, fill=CORAL, outline=INK, width=6)
        p.circle(w * 0.71, h * 0.37, 17, fill=GOLD, outline=INK, width=6)
        p.circle(w * 0.745, h * 0.41, 15, fill=LEAF, outline=INK, width=6)
        # pendant lamps
        for lx, col in [(w * 0.44, CORAL), (w * 0.53, BUTTER)]:
            p.line([(lx, 0), (lx, h * 0.17)], fill=INK, width=7)
            p.pieslice((lx - 46, h * 0.13, lx + 46, h * 0.25), 0, 180, fill=col, outline=INK, width=8)
            p.circle(lx, h * 0.24, 15, fill=lighten(BUTTER, 0.4), outline=INK, width=6)
        # counter left stool
        p.rrect((w * 0.09, h * 0.58, w * 0.27, h * 0.64), 16, fill=CORAL, outline=INK, width=9)
        p.line([(w * 0.12, h * 0.64), (w * 0.105, h * 0.82)], fill=INK, width=12)
        p.line([(w * 0.24, h * 0.64), (w * 0.255, h * 0.82)], fill=INK, width=12)
    elif room == "bedroom":
        _window(p, w * 0.08, h * 0.11, w * 0.24, h * 0.29, curtain=LILAC_DARK)
        # bunting
        for i in range(9):
            x0 = w * 0.36 + i * w * 0.062
            p.poly([(x0, h * 0.1 + math.sin(i / 8 * math.pi) * 26), (x0 + w * 0.05, h * 0.1 + math.sin((i + 1) / 8 * math.pi) * 26), (x0 + w * 0.025, h * 0.185 + math.sin((i + 0.5) / 8 * math.pi) * 26)],
                   fill=[CORAL, BUTTER, MINT, SKY, LILAC][i % 5], outline=INK, width=6)
        # bed right
        p.rrect((w * 0.53, h * 0.44, w * 0.97, h * 0.82), 28, fill="#FFF4F8", outline=INK, width=10)
        p.rrect((w * 0.53, h * 0.60, w * 0.97, h * 0.82), 26, fill=ROSE, outline=INK, width=10)
        p.rrect((w * 0.51, h * 0.36, w * 0.985, h * 0.52), 28, fill=LILAC, outline=INK, width=10)
        p.rrect((w * 0.57, h * 0.42, w * 0.72, h * 0.52), 22, fill="#FFFDF8", outline=INK, width=8)
        p.rrect((w * 0.74, h * 0.42, w * 0.89, h * 0.52), 22, fill="#FFFDF8", outline=INK, width=8)
        # nightstand + lamp left of bed
        p.rrect((w * 0.36, h * 0.54, w * 0.51, h * 0.76), 16, fill=BUTTER, outline=INK, width=9)
        p.line([(w * 0.36, h * 0.64), (w * 0.51, h * 0.64)], fill=INK, width=7)
        p.circle(w * 0.435, h * 0.59, 8, fill=INK); p.circle(w * 0.435, h * 0.7, 8, fill=INK)
        p.poly([(w * 0.395, h * 0.44), (w * 0.41, h * 0.34), (w * 0.46, h * 0.34), (w * 0.475, h * 0.44)], fill=PEACH, outline=INK, width=8)
        p.line([(w * 0.435, h * 0.44), (w * 0.435, h * 0.54)], fill=INK, width=7)
        # picture
        _frame(p, w * 0.63, h * 0.16, w * 0.13, h * 0.15, art="#FFE39A")
        _frame(p, w * 0.78, h * 0.2, w * 0.09, h * 0.11, art=MINT)
    elif room == "wardrobe":
        # big open wardrobe
        x0, x1 = w * 0.5, w * 0.95
        p.rrect((x0, h * 0.08, x1, h * 0.86), 26, fill=lighten(accent, 0.35), outline=INK, width=11)
        p.rect((x0 + 26, h * 0.16, x1 - 26, h * 0.5), fill="#FFF6EA")
        p.rect((x0 + 26, h * 0.54, x1 - 26, h * 0.8), fill="#FFF6EA")
        # hanging rod + clothes
        p.line([(x0 + 34, h * 0.2), (x1 - 34, h * 0.2)], fill=INK, width=9)
        for i, col in enumerate([CORAL, SKY, BUTTER, MINT, LILAC, PEACH]):
            cx0 = x0 + 60 + i * (x1 - x0 - 120) / 5
            p.poly([(cx0 - 28, h * 0.23), (cx0, h * 0.2), (cx0 + 28, h * 0.23), (cx0 + 42, h * 0.46), (cx0 - 42, h * 0.46)], fill=col, outline=INK, width=7)
            p.line([(cx0, h * 0.2), (cx0, h * 0.23)], fill=INK, width=6)
        # folded stacks
        for i, col in enumerate([BUTTER, MINT, ROSE]):
            p.rrect((x0 + 54, h * 0.7 - i * 22, x0 + 220, h * 0.74 - i * 22), 10, fill=col, outline=INK, width=7)
        for i, col in enumerate([SKY, LILAC, CORAL]):
            p.rrect((x0 + 260, h * 0.7 - i * 22, x0 + 420, h * 0.74 - i * 22), 10, fill=col, outline=INK, width=7)
        # shoes row bottom
        for i, col in enumerate([CORAL, TEAL, BUTTER]):
            p.ellipse((x0 + 60 + i * 120, h * 0.77, x0 + 160 + i * 120, h * 0.82), fill=col, outline=INK, width=7)
        # mirror left
        p.ellipse((w * 0.08, h * 0.14, w * 0.35, h * 0.62), fill="#E9F6FF", outline=INK, width=11)
        p.arc((w * 0.13, h * 0.2, w * 0.3, h * 0.55), 200, 260, fill="#FFFFFF", width=12)
        # drawer chest left
        p.rrect((w * 0.08, h * 0.62, w * 0.38, h * 0.84), 18, fill=lighten(accent, 0.25), outline=INK, width=9)
        p.line([(w * 0.08, h * 0.73), (w * 0.38, h * 0.73)], fill=INK, width=7)
        p.circle(w * 0.23, h * 0.675, 9, fill=INK); p.circle(w * 0.23, h * 0.79, 9, fill=INK)
    elif room == "desk":
        _window(p, w * 0.06, h * 0.1, w * 0.24, h * 0.3, curtain=TEAL)
        # bookshelf right
        p.rrect((w * 0.66, h * 0.07, w * 0.95, h * 0.6), 18, fill=lighten(accent, 0.35), outline=INK, width=10)
        for sy in [h * 0.24, h * 0.42]:
            p.line([(w * 0.66, sy), (w * 0.95, sy)], fill=INK, width=9)
        for row_y, cols in [(h * 0.245, [CORAL, BUTTER, MINT, SKY, LILAC]), (h * 0.425, [SKY, CORAL, TEAL, PEACH, BUTTER])]:
            for i, col in enumerate(cols):
                bx = w * 0.69 + i * w * 0.043
                bh = h * (0.1 + (i % 2) * 0.02)
                p.rrect((bx, row_y - bh, bx + w * 0.032, row_y - 4), 6, fill=col, outline=INK, width=6)
        # desk across
        p.rrect((w * 0.08, h * 0.55, w * 0.9, h * 0.62), 18, fill=lighten(accent, 0.1), outline=INK, width=10)
        p.rrect((w * 0.16, h * 0.62, w * 0.22, h * 0.83), 10, fill=lighten(accent, 0.25), outline=INK, width=9)
        p.rrect((w * 0.76, h * 0.62, w * 0.82, h * 0.83), 10, fill=lighten(accent, 0.25), outline=INK, width=9)
        # drawers
        p.rrect((w * 0.6, h * 0.63, w * 0.76, h * 0.8), 12, fill=lighten(accent, 0.25), outline=INK, width=9)
        p.line([(w * 0.6, h * 0.715), (w * 0.76, h * 0.715)], fill=INK, width=7)
        p.circle(w * 0.68, h * 0.675, 8, fill=INK); p.circle(w * 0.68, h * 0.76, 8, fill=INK)
        # desk lamp
        p.line([(w * 0.385, h * 0.55), (w * 0.385, h * 0.43), (w * 0.45, h * 0.37)], fill=INK, width=11)
        p.poly([(w * 0.43, h * 0.34), (w * 0.5, h * 0.38), (w * 0.47, h * 0.45), (w * 0.405, h * 0.4)], fill=GOLD, outline=INK, width=8)
        p.ellipse((w * 0.34, h * 0.535, w * 0.43, h * 0.565), fill=TEAL, outline=INK, width=8)
        # pencil cup + book stack
        p.rrect((w * 0.27, h * 0.46, w * 0.33, h * 0.55), 9, fill=CORAL, outline=INK, width=8)
        for i, col in enumerate([SKY, BUTTER, MINT]):
            p.line([(w * (0.282 + i * 0.018), h * 0.47), (w * (0.275 + i * 0.026), h * 0.4)], fill=col, width=11)
            p.line([(w * (0.282 + i * 0.018), h * 0.47), (w * (0.275 + i * 0.026), h * 0.4)], fill=INK, width=5)
        p.rrect((w * 0.52, h * 0.5, w * 0.61, h * 0.55), 7, fill=CORAL, outline=INK, width=8)
        p.rrect((w * 0.535, h * 0.46, w * 0.62, h * 0.505), 7, fill=SKY, outline=INK, width=8)
        # chair back
        p.rrect((w * 0.42, h * 0.64, w * 0.56, h * 0.84), 22, fill=TEAL, outline=INK, width=9)
        p.rrect((w * 0.44, h * 0.68, w * 0.54, h * 0.8), 14, fill=None, outline=lighten(TEAL, 0.4), width=7)
    elif room == "bathroom":
        # tiles upper
        _window(p, w * 0.07, h * 0.09, w * 0.2, h * 0.24, curtain=SKY_DARK)
        # round mirror
        p.circle(w * 0.68, h * 0.25, h * 0.16, fill="#EAF7FF", outline=INK, width=10)
        p.arc((w * 0.68 - h * 0.13, h * 0.25 - h * 0.13, w * 0.68 + h * 0.13, h * 0.25 + h * 0.13), 200, 260, fill="#FFFFFF", width=11)
        # vanity sink left-centre
        p.rrect((w * 0.42, h * 0.56, w * 0.7, h * 0.82), 20, fill="#FFFDF8", outline=INK, width=10)
        p.ellipse((w * 0.46, h * 0.52, w * 0.66, h * 0.64), fill=SKY, outline=INK, width=9)
        p.line([(w * 0.56, h * 0.52), (w * 0.56, h * 0.46), (w * 0.6, h * 0.46), (w * 0.6, h * 0.5)], fill=INK, width=10)
        p.circle(w * 0.56, h * 0.71, 8, fill=INK); p.circle(w * 0.62, h * 0.71, 8, fill=INK)
        # bathtub right with bubbles
        p.rrect((w * 0.68, h * 0.56, w * 0.97, h * 0.82), 34, fill="#FFFDF8", outline=INK, width=10)
        p.rrect((w * 0.71, h * 0.6, w * 0.94, h * 0.73), 24, fill=SKY, outline=INK, width=7)
        for bx, by, br in [(0.73, 0.6, 26), (0.79, 0.57, 34), (0.86, 0.6, 30), (0.92, 0.61, 22), (0.77, 0.63, 22)]:
            p.circle(w * bx, h * by, br, fill="#FFFFFF", outline=INK, width=7)
        p.line([(w * 0.95, h * 0.56), (w * 0.95, h * 0.48), (w * 0.92, h * 0.48)], fill=INK, width=10)
        # towel rail
        p.line([(w * 0.4, h * 0.16), (w * 0.5, h * 0.16)], fill=INK, width=9)
        p.rrect((w * 0.415, h * 0.16, w * 0.47, h * 0.36), 12, fill=CORAL, outline=INK, width=8)
        p.rrect((w * 0.44, h * 0.16, w * 0.49, h * 0.32), 12, fill=BUTTER, outline=INK, width=8)
        # bath mat
        p.rrect((w * 0.5, h * 0.89, w * 0.78, h * 0.97), 18, fill=MINT, outline=INK, width=8)
    elif room == "storeroom":
        # shelves left & right
        for sx0, sx1 in [(w * 0.06, w * 0.4), (w * 0.6, w * 0.94)]:
            p.rrect((sx0, h * 0.09, sx1, h * 0.74), 12, fill="#F6E2C8", outline=INK, width=10)
            for sy in [h * 0.27, h * 0.46, h * 0.65]:
                p.line([(sx0, sy), (sx1, sy)], fill=INK, width=9)
            for row, sy in enumerate([h * 0.27, h * 0.46, h * 0.65]):
                cols = [PEACH, SKY, CORAL, BUTTER]
                for i in range(3):
                    bx0 = sx0 + (sx1 - sx0) * (0.08 + i * 0.31)
                    bh = h * (0.1 + ((row + i) % 3) * 0.022)
                    p.rrect((bx0, sy - bh, bx0 + (sx1 - sx0) * 0.24, sy - 4), 10, fill=cols[(row + i) % 4], outline=INK, width=7)
                    p.line([(bx0 + (sx1 - sx0) * 0.12, sy - bh), (bx0 + (sx1 - sx0) * 0.12, sy - 4)], fill=INK, width=6)
        # centre stack of boxes
        for i, (col, bw, bh) in enumerate([(PEACH, 250, 140), (MINT, 210, 120), (BUTTER, 160, 100)]):
            y1 = h * 0.84 - i * 0
            y0 = y1 - bh - i * 0
            p.rrect((w * 0.5 - bw / 2, y1 - bh, w * 0.5 + bw / 2, y1), 16, fill=col, outline=INK, width=9)
        # relocate stack vertically
        for i, (col, bw, bh) in enumerate([(SKY, 260, 110), (CORAL, 200, 92), (BUTTER, 140, 76)]):
            cy1 = h * 0.9 - i * 78
            p.rrect((w * 0.5 - bw / 2, cy1 - bh, w * 0.5 + bw / 2, cy1), 16, fill=col, outline=INK, width=9)
            p.line([(w * 0.5, cy1 - bh), (w * 0.5, cy1)], fill=INK, width=7)
            p.rrect((w * 0.5 - 28, cy1 - bh * 0.72, w * 0.5 + 28, cy1 - bh * 0.36), 8, fill=lighten(col, 0.5), outline=INK, width=5)
        # hanging bulb
        p.line([(w * 0.5, 0), (w * 0.5, h * 0.1)], fill=INK, width=7)
        p.circle(w * 0.5, h * 0.14, 30, fill=GOLD, outline=INK, width=8)
    elif room == "yard":
        # fence planks (wall)
        for gx in range(0, int(w), 96):
            p.rrect((gx + 6, 26, gx + 88, floor_y - 18), 16, fill=lighten(accent, 0.34), outline=INK, width=8)
        p.line([(0, 150), (w, 150)], fill=INK, width=12)
        p.line([(0, h * 0.48), (w, h * 0.48)], fill=INK, width=12)
        # sky peeking? keep fence warm
        # pots and plants
        _plant_pot(p, w * 0.16, h * 0.62, 1.0, TEAL, "#F2A97E")
        _plant_pot(p, w * 0.34, h * 0.66, 1.25, LEAF, CORAL)
        _plant_pot(p, w * 0.84, h * 0.64, 1.1, TEAL, "#F2A97E")
        # watering can
        p.rrect((w * 0.55, h * 0.68, w * 0.68, h * 0.83), 20, fill=SKY, outline=INK, width=9)
        p.poly([(w * 0.68, h * 0.73), (w * 0.76, h * 0.64), (w * 0.775, h * 0.67), (w * 0.69, h * 0.78)], fill=SKY, outline=INK, width=8)
        p.arc((w * 0.52, h * 0.64, w * 0.64, h * 0.77), 180, 300, fill=INK, width=10)
        # small table with pots
        p.rrect((w * 0.42, h * 0.46, w * 0.5, h * 0.54), 12, fill=PEACH, outline=INK, width=8)
        p.circle(w * 0.46, h * 0.42, 22, fill=LEAF, outline=INK, width=8)
    elif room == "cafe":
        # awning stripes
        for i in range(10):
            x0 = i * w / 10
            p.rect((x0, 0, x0 + w / 10, 76), fill=ROSE if i % 2 == 0 else "#FFF6EA")
            p.ellipse((x0, 46, x0 + w / 10, 96), fill=ROSE if i % 2 == 0 else "#FFF6EA")
        for i in range(11):
            p.line([(i * w / 10, 0), (i * w / 10, 76)], fill=INK, width=6)
        p.line([(0, 76), (w, 76)], fill=INK, width=8)
        # menu board
        p.rrect((w * 0.08, h * 0.2, w * 0.34, h * 0.52), 18, fill="#4E5B54", outline=INK, width=10)
        p.rrect((w * 0.105, h * 0.23, w * 0.315, h * 0.49), 12, fill="#6B7C71")
        for i in range(3):
            p.line([(w * 0.13, h * (0.29 + i * 0.06)), (w * 0.29, h * (0.29 + i * 0.06))], fill=CREAM, width=8)
        # counter right
        p.rrect((w * 0.5, h * 0.48, w * 0.96, h * 0.86), 22, fill="#FFF3E2", outline=INK, width=10)
        p.rrect((w * 0.48, h * 0.45, w * 0.98, h * 0.52), 16, fill=lighten(accent, 0.15), outline=INK, width=9)
        for i in range(3):
            p.rrect((w * 0.53 + i * w * 0.13, h * 0.57, w * 0.63 + i * w * 0.13, h * 0.68), 16, fill=None, outline=lighten(accent, 0.2), width=7)
        # cake dome on counter
        p.pieslice((w * 0.68, h * 0.28, w * 0.86, h * 0.5), 180, 360, fill=mix(SKY, "#FFFFFF", 0.65), outline=INK, width=10)
        p.rrect((w * 0.67, h * 0.45, w * 0.87, h * 0.48), 12, fill=CORAL, outline=INK, width=8)
        p.rrect((w * 0.73, h * 0.39, w * 0.81, h * 0.46), 8, fill=BUTTER, outline=INK, width=6)
        p.circle(w * 0.77, h * 0.375, 11, fill=CORAL, outline=INK, width=5)
        # coffee machine
        p.rrect((w * 0.53, h * 0.31, w * 0.64, h * 0.46), 14, fill=TEAL, outline=INK, width=8)
        p.rrect((w * 0.555, h * 0.35, w * 0.615, h * 0.4), 8, fill=SKY, outline=INK, width=5)
        p.circle(w * 0.585, h * 0.43, 9, fill=CREAM, outline=INK, width=5)
        # pendant lamps
        for lx, col in [(w * 0.42, BUTTER), (w * 0.55, CORAL), (w * 0.8, SKY)]:
            p.line([(lx, 76), (lx, h * 0.15)], fill=INK, width=7)
            p.pieslice((lx - 42, h * 0.13, lx + 42, h * 0.24), 0, 180, fill=col, outline=INK, width=8)
        # stools
        for sx in (0.56, 0.74, 0.9):
            p.ellipse((w * sx - 44, h * 0.7, w * sx + 44, h * 0.75), fill=CORAL, outline=INK, width=8)
            p.line([(w * sx, h * 0.74), (w * sx, h * 0.88)], fill=INK, width=10)
    elif room == "vanity":
        # curtains left/right
        p.rrect((w * 0.06, h * 0.05, w * 0.3, h * 0.74), 16, fill=None, outline=None)
        # big round mirror with bulbs
        cx0, cy0 = w * 0.5, h * 0.3
        p.circle(cx0, cy0, h * 0.19, fill="#FFFDF8", outline=INK, width=12)
        p.circle(cx0, cy0, h * 0.155, fill="#EAF6FF", outline=INK, width=7)
        p.arc((cx0 - h * 0.12, cy0 - h * 0.12, cx0 + h * 0.12, cy0 + h * 0.12), 205, 255, fill="#FFFFFF", width=11)
        for i in range(9):
            a = math.radians(150 + i * 30)
            bx, by = cx0 + math.cos(a) * h * 0.21, cy0 + math.sin(a) * h * 0.21
            p.circle(bx, by, 18, fill=BUTTER, outline=INK, width=7)
            p.circle(bx - 4, by - 5, 6, fill="#FFFFFF")
        # dressing table
        p.rrect((w * 0.2, h * 0.56, w * 0.8, h * 0.64), 18, fill="#FFF3F7", outline=INK, width=10)
        p.rrect((w * 0.25, h * 0.64, w * 0.32, h * 0.84), 12, fill=ROSE, outline=INK, width=9)
        p.rrect((w * 0.68, h * 0.64, w * 0.75, h * 0.84), 12, fill=ROSE, outline=INK, width=9)
        p.rrect((w * 0.4, h * 0.66, w * 0.6, h * 0.78), 14, fill=lighten(ROSE, 0.2), outline=INK, width=8)
        p.circle(w * 0.5, h * 0.72, 10, fill=BUTTER, outline=INK, width=5)
        # perfume + lipstick + brushes on table
        p.rrect((w * 0.3, h * 0.46, w * 0.345, h * 0.56), 10, fill=LILAC, outline=INK, width=7)
        p.rrect((w * 0.308, h * 0.43, w * 0.337, h * 0.47), 5, fill=GOLD, outline=INK, width=5)
        p.rrect((w * 0.62, h * 0.49, w * 0.645, h * 0.56), 5, fill=CORAL, outline=INK, width=6)
        p.rrect((w * 0.67, h * 0.49, w * 0.695, h * 0.56), 5, fill=CORAL, outline=INK, width=6)
        p.rrect((w * 0.64, h * 0.54, w * 0.675, h * 0.56), 4, fill=BUTTER, outline=INK, width=5)
        # stool
        p.ellipse((w * 0.4, h * 0.83, w * 0.6, h * 0.9), fill=LILAC, outline=INK, width=9)
        p.line([(w * 0.5, h * 0.9), (w * 0.5, h * 0.97)], fill=INK, width=10)
        # picture frames right
        _frame(p, w * 0.82, h * 0.18, w * 0.11, h * 0.14, art="#FFE39A")
        _frame(p, w * 0.84, h * 0.36, w * 0.09, h * 0.11, art=ROSE)
    elif room == "studio":
        _window(p, w * 0.08, h * 0.1, w * 0.24, h * 0.3, curtain=LILAC_DARK)
        p.rrect((w * 0.55, h * 0.5, w * 0.95, h * 0.86), 28, fill=ROSE, outline=INK, width=10)
        p.rrect((w * 0.6, h * 0.42, w * 0.9, h * 0.62), 24, fill=lighten(ROSE, 0.3), outline=INK, width=10)
        _plant_pot(p, w * 0.42, h * 0.62, 1.2, TEAL, BUTTER)
        _frame(p, w * 0.58, h * 0.16, w * 0.12, h * 0.15, art=BUTTER)
        _frame(p, w * 0.74, h * 0.19, w * 0.1, h * 0.12, art=SKY)
        _frame(p, w * 0.86, h * 0.15, w * 0.08, h * 0.11, art=CORAL)
    elif room == "living":
        default_living(p, w, h)
    # label pill (placeholder only)
    if label:
        f = fnt(26, "Bold", "Nunito", p.s)
        txt = f"PLACEHOLDER · {room.title()}"
        tw = p.text_size(txt, f)[0]
        p.rrect((w - tw - 68, h - 62, w - 24, h - 22), 12, fill=CREAM, outline=INK, width=8)
        p.text((w - 46 - tw / 2, h - 43), txt, f, fill=INK, anchor="mm")

ROOM_PAL = {
    "kitchen": {"wall": "#FFE7A8", "floor": "#E8A86B", "accent": MINT, "trim": VANILLA},
    "bedroom": {"wall": "#D9C4FF", "floor": "#B3738F", "accent": BUTTER, "trim": VANILLA},
    "wardrobe": {"wall": "#F5D9B8", "floor": "#B98560", "accent": CORAL, "trim": VANILLA},
    "desk": {"wall": "#B9F0DA", "floor": "#C9925F", "accent": SKY, "trim": VANILLA},
    "bathroom": {"wall": "#B9E2FF", "floor": "#6FBBC9", "accent": VANILLA, "trim": VANILLA},
    "storeroom": {"wall": "#FFD0A6", "floor": "#B8825B", "accent": LEAF, "trim": VANILLA},
    "yard": {"wall": "#BFE6B8", "floor": "#B58A63", "accent": "#F0C68A", "trim": VANILLA},
    "cafe": {"wall": "#FFC4CF", "floor": "#E8C79E", "accent": CORAL, "trim": VANILLA},
    "vanity": {"wall": "#F3D2EC", "floor": "#D9A7C2", "accent": LILAC, "trim": VANILLA},
    "studio": {"wall": "#D4BEFF", "floor": "#7C8FD9", "accent": GOLD, "trim": VANILLA},
    "living": {"wall": "#FFDDB8", "floor": "#E0A877", "accent": MINT, "trim": VANILLA},
}

def hard_pixel_mask(img_low, radius_low):
    """Stepped hard pixel corners (no anti-aliasing) at the low raster size."""
    w, h = img_low.size
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), radius=max(1, int(radius_low)), fill=255)
    out = img_low.copy()
    out.putalpha(ImageChops.multiply(out.getchannel("A"), mask))
    return out

def finish_pixel(p, w, h, corner_low=14):
    low = hard_pixel_mask(p.finish(), corner_low)
    return pixelize(low, w, h)

def default_living(p: Pen, w, h):
    _window(p, w * 0.07, h * 0.1, w * 0.24, h * 0.3, curtain=CORAL)
    # sofa
    p.rrect((w * 0.38, h * 0.44, w * 0.95, h * 0.8), 38, fill=MINT, outline=INK, width=12)
    p.rrect((w * 0.42, h * 0.34, w * 0.91, h * 0.58), 34, fill=lighten(MINT, 0.25), outline=INK, width=11)
    p.rrect((w * 0.62, h * 0.44, w * 0.72, h * 0.59), 20, fill=CORAL, outline=INK, width=9)
    p.rrect((w * 0.76, h * 0.46, w * 0.86, h * 0.6), 20, fill=BUTTER, outline=INK, width=9)
    # cushion seams
    p.line([(w * 0.47, h * 0.38), (w * 0.47, h * 0.56)], fill=TEAL, width=6)
    p.line([(w * 0.66, h * 0.6), (w * 0.9, h * 0.6)], fill=TEAL, width=7)
    # bookshelf
    p.rrect((w * 0.73, h * 0.07, w * 0.95, h * 0.34), 14, fill=BUTTER, outline=INK, width=11)
    p.line([(w * 0.73, h * 0.2), (w * 0.95, h * 0.2)], fill=INK, width=9)
    for i, col in enumerate([CORAL, TEAL, SKY, LILAC, CORAL]):
        p.rrect((w * 0.755 + i * w * 0.034, h * 0.1, w * 0.78 + i * w * 0.034, h * 0.2), 4, fill=col, outline=INK, width=6)
    # second shelf row
    p.rrect((w * 0.76, h * 0.23, w * 0.80, h * 0.32), 4, fill=PEACH, outline=INK, width=5)
    p.rrect((w * 0.82, h * 0.25, w * 0.92, h * 0.32), 5, fill=SKY_DARK, outline=INK, width=5)
    # plants
    _plant_pot(p, w * 0.32, h * 0.62, 1.2, TEAL, "#D97A55")
    # rug and coffee table
    _rug(p, w * 0.5, h * 0.87, w * 0.5, h * 0.16, PEACH, VANILLA)
    p.rrect((w * 0.36, h * 0.69, w * 0.62, h * 0.73), 12, fill=BUTTER, outline=INK, width=11)
    p.line([(w * 0.4, h * 0.73), (w * 0.39, h * 0.84)], fill=INK, width=11)
    p.line([(w * 0.58, h * 0.73), (w * 0.59, h * 0.84)], fill=INK, width=11)

def make_room_bg(rid, w=1008, h=820):
    """Hi-bit pixel room backdrop: 504x410 raster, stepped pixel corners, nearest-upscaled 2x."""
    meta = {"room_kitchen": ("kitchen", "Kitchen"), "room_bedroom": ("bedroom", "Bedroom"), "room_wardrobe": ("wardrobe", "Wardrobe"),
            "room_desk": ("desk", "Study Desk"), "room_bathroom": ("bathroom", "Bathroom"), "room_storeroom": ("storeroom", "Storeroom"),
            "room_yard": ("yard", "Service Yard"), "room_cafe": ("cafe", "Cafe"), "room_vanity": ("vanity", "Vanity")}
    room, label = meta[rid]
    p = Pen(w, h, 1, 0.5)
    draw_room(p, w, h, room=room, label=True)
    return finish_pixel(p, w, h, 18)

def make_hero_room(w=960, h=640):
    """Messy hi-bit living room for the main menu (vector fallback for the Gemini hero background)."""
    p = Pen(w, h, 1, 0.5)
    draw_room(p, w, h, room="living", detail=True, label=False)
    # extra mess: floor cushion, tipped yarn basket, fallen books, mug, toy mouse, paw prints
    p.rrect((58, 470, 196, 556), 32, fill=CORAL, outline=INK, width=12)
    p.circle(126, 512, 22, fill=BUTTER, outline=INK, width=9)
    p.poly([(196, 486), (300, 456), (322, 538), (220, 572)], fill=BUTTER, outline=INK, width=12)
    for yy in (498, 524, 548):
        p.line([(208, yy), (310, yy - 22)], fill=BUTTER_DARK, width=8)
    for bx, by, br, col in [(330, 566, 32, CORAL), (382, 580, 28, TEAL), (446, 584, 22, LILAC)]:
        p.circle(bx, by, br, fill=col, outline=INK, width=11)
        p.arc((bx - br * 0.7, by - br * 0.6, bx + br * 0.7, by + br * 0.6), 200, 320, fill=VANILLA, width=6)
    p.line([(330, 566), (300, 590), (270, 584)], fill=INK, width=11)
    p.line([(330, 566), (300, 590), (270, 584)], fill=CORAL, width=5)
    # fallen books
    p.rrect((646, 556, 800, 590), 8, fill=SKY_DARK, outline=INK, width=11)
    p.rrect((664, 532, 790, 564), 8, fill=CORAL, outline=INK, width=11)
    p.rrect((684, 508, 776, 536), 8, fill=BUTTER, outline=INK, width=11)
    # mug
    p.rrect((702, 598, 758, 632), 12, fill=LILAC, outline=INK, width=11)
    p.arc((752, 602, 782, 630), -80, 90, fill=INK, width=11)
    p.ellipse((716, 608, 744, 624), fill="#5B3A2E")
    # toy mouse
    p.ellipse((540, 590, 620, 624), fill="#8E9AB8", outline=INK, width=10)
    p.circle(622, 600, 16, fill=ROSE, outline=INK, width=8)
    p.arc((594, 576, 632, 606), 180, 330, fill=INK, width=8)
    p.line([(544, 610), (512, 622), (500, 604)], fill=INK, width=8)
    # paw prints on wall
    for px, py in [(330, 112), (382, 88), (300, 74)]:
        draw_glyph(p, px, py, 26, "paw", fill=ROSE, outline=INK, ow=6)
    # motion pixels around the yarn
    for a, b in [((342, 500), (372, 488)), ((406, 522), (432, 530)), ((340, 596), (360, 608))]:
        p.line([a, b], fill=INK, width=8)
    # sparkles
    for x, y, r, c in [(900, 420, 20, GOLD), (62, 380, 18, CORAL), (898, 110, 16, SKY)]:
        p.poly(star_points(x, y, r, r * 0.35, 4), fill=c, outline=INK, width=8)
    return finish_pixel(p, w, h, 26)

def make_celebration(w=960, h=640, cats=None):
    """Hi-bit celebration: 480x320 pixel raster, nearest-upscaled 2x, using the pixel cat sprites."""
    p = Pen(w, h, 1, 0.5)
    low = p.img
    floor_y = h * 0.64
    # wall
    p.rect((0, 0, w, floor_y), fill="#FFDDB8")
    for gy in range(36, int(floor_y) - 16, 68):
        for gx in range(36 + (0 if (gy // 68) % 2 == 0 else 34), w, 68):
            p.rect((gx - 6, gy - 6, gx + 6, gy + 6), fill="#FFE9D2")
    # floor
    p.rect((0, floor_y, w, h), fill="#E0A877")
    for gy in (floor_y + 46, floor_y + 118, floor_y + 198):
        p.line([(0, gy), (w, gy)], fill="#B8825B", width=9)
    p.rect((0, floor_y - 24, w, floor_y + 8), fill=CREAM)
    p.line([(0, floor_y - 24), (w, floor_y - 24)], fill=INK, width=11)
    p.line([(0, floor_y + 8), (w, floor_y + 8)], fill=INK, width=11)
    # window centre back
    _window(p, w * 0.40, h * 0.10, w * 0.21, h * 0.29, curtain=CORAL)
    # tidy shelf left-back
    p.rrect((w * 0.035, h * 0.38, w * 0.22, h * 0.64), 14, fill="#F5D9B8", outline=INK, width=12)
    p.line([(w * 0.035, h * 0.51), (w * 0.22, h * 0.51)], fill=INK, width=10)
    for i, col in enumerate([CORAL, SKY, BUTTER, TEAL]):
        p.rrect((w * 0.055 + i * w * 0.038, h * 0.42, w * 0.082 + i * w * 0.038, h * 0.51), 3, fill=col, outline=INK, width=7)
    p.rrect((w * 0.06, h * 0.56, w * 0.13, h * 0.63), 8, fill=LILAC, outline=INK, width=8)
    p.rrect((w * 0.14, h * 0.57, w * 0.2, h * 0.63), 8, fill=MINT, outline=INK, width=8)
    # tidy sofa right-back
    p.rrect((w * 0.74, h * 0.44, w * 0.985, h * 0.68), 26, fill=MINT, outline=INK, width=12)
    p.rrect((w * 0.765, h * 0.36, w * 0.955, h * 0.55), 22, fill=lighten(MINT, 0.25), outline=INK, width=12)
    p.rrect((w * 0.79, h * 0.43, w * 0.855, h * 0.54), 12, fill=BUTTER, outline=INK, width=8)
    p.rrect((w * 0.87, h * 0.44, w * 0.935, h * 0.55), 12, fill=CORAL, outline=INK, width=8)
    # rug
    _rug(p, w * 0.5, h * 0.88, w * 0.62, h * 0.17, PEACH, VANILLA)
    # bunting behind the Hooray banner
    for i in range(14):
        x0 = w * 0.02 + i * w * 0.071
        y0 = 26 + math.sin(i / 13 * math.pi) * 34
        y1 = 26 + math.sin((i + 1) / 13 * math.pi) * 34
        p.poly([(x0, y0), (x0 + w * 0.066, y1), (x0 + w * 0.033, (y0 + y1) / 2 + 46)], fill=[CORAL, BUTTER, MINT, SKY, LILAC][i % 5], outline=INK, width=9)
    # Hooray pixel text
    f = fnt(92, "Bold", "Pixel", p.s)
    p.text((w / 2 + 8, 106 + 12), "Hooray!", f, fill=LILAC_DARK, anchor="mm", stroke=28, stroke_fill=INK)
    p.text((w / 2, 106), "Hooray!", f, fill=GOLD, anchor="mm", stroke=30, stroke_fill=INK)
    p.text((w / 2, 106), "Hooray!", f, fill=GOLD, anchor="mm", stroke=12, stroke_fill=VANILLA)
    p.text((w / 2, 106), "Hooray!", f, fill=GOLD, anchor="mm")
    # confetti
    rng = random.Random(11)
    cols = [CORAL, GOLD, MINT, SKY, LILAC, ROSE, BUTTER]
    for _ in range(90):
        x = rng.uniform(20, w - 20); y = rng.uniform(20, h - 20)
        if 150 < x < w - 150 and 130 < y < 350: continue
        if 60 < x < w - 60 and 350 < y < 560 and rng.random() < 0.7: continue
        col = rng.choice(cols)
        if rng.random() < 0.5:
            p.poly(star_points(x, y, rng.uniform(9, 18), None, 4, rng.uniform(-30, 30)), fill=col, outline=INK, width=6)
        else:
            ang = rng.uniform(0, math.pi * 2)
            dx, dy = math.cos(ang) * 14, math.sin(ang) * 14
            p.line([(x - dx, y - dy), (x + dx, y + dy)], fill=INK, width=12)
            p.line([(x - dx, y - dy), (x + dx, y + dy)], fill=col, width=6)
    # three pixel cats in front, feet on the floor / rug
    positions = [("kairi", 0.20, 0.655, 0.30), ("flash", 0.50, 0.605, 0.32), ("yoongi", 0.80, 0.66, 0.295)]
    ps = p.s
    if cats:
        for (name, px, py, ph) in positions:
            if name not in cats: continue
            low_px = int(ph * h * ps)
            c = cats[name].resize((low_px, low_px), Image.NEAREST)
            low.alpha_composite(c, (int(px * w * ps - c.width / 2), int(py * h * ps - c.height / 2)))
    else:
        for name, dx, dy in [("kairi", -190, 90), ("flash", 0, 60), ("yoongi", 190, 90)]:
            pass
    # sparkles in front
    for x, y, r, c in [(w * 0.32, h * 0.3, 18, GOLD), (w * 0.67, h * 0.3, 20, CORAL), (w * 0.93, h * 0.24, 15, SKY), (w * 0.07, h * 0.27, 15, MINT)]:
        p.poly(star_points(x, y, r, r * 0.35, 4), fill=c, outline=INK, width=8)
    return finish_pixel(p, w, h, 20)
