#!/usr/bin/env python3
"""Compose docs/design/contact_sheet_M0.png for Kevyn/Nora approval."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = lambda *a: os.path.join(ROOT, *a)
INK = (46, 34, 56); CREAM = (255, 243, 214); GOLD = (255, 200, 61); MINT = (127, 227, 192); CORAL = (255, 122, 138); SKY = (124, 199, 255); VANILLA = (255, 251, 233); DUSTY = (123, 106, 143)

def font(sz, w=700, press=False):
    if press:
        return ImageFont.truetype(P("assets/fonts/PressStart2P.ttf"), sz)
    f = ImageFont.truetype(P("assets/fonts/PixelifySans.ttf"), sz)
    try: f.set_variation_by_axes([w])
    except Exception: pass
    return f

W, H = 1600, 1260
im = Image.new("RGB", (W, H), CREAM)
d = ImageDraw.Draw(im)
for i in range(8):
    c = tuple(int(CREAM[k] + (SKY[k] - CREAM[k]) * (i / 7)) for k in range(3))
    d.rectangle((0, i * 18, W, i * 18 + 18), fill=c)
d.rectangle((0, 144, W, H), fill=(255, 248, 229))

def plate(x, y, w, h, fill=VANILLA, border=5):
    d.rectangle((x + 8, y + 8, x + w + 8, y + h + 8), fill=(213, 200, 224))
    d.rectangle((x, y, x + w, y + h), fill=INK)
    d.rectangle((x + border, y + border, x + w - border, y + h - border), fill=fill)
    d.rectangle((x + border, y + border, x + w - border, y + border + 4), fill=tuple(min(255, c + 35) for c in fill))

def paste(path, box):
    x, y, w, h = box
    img = Image.open(path).convert("RGBA")
    img.thumbnail((w, h), Image.LANCZOS)
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    base.alpha_composite(img, ((w - img.width) // 2, (h - img.height) // 2))
    im.paste(base, (x, y), base)

def text(xy, txt, f, fill=INK, anchor="la", stroke=0, stroke_fill=INK):
    d.text(xy, txt, font=f, fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=stroke_fill)

# header
text((40, 26), "CAT CHAOS CLEANUP", font(58, 700), INK, "la", 5, (255, 255, 255))
text((44, 96), "Milestone 0 contact sheet  ·  hi-bit pixel art  ·  for Kevyn + Nora approval", font(28, 600), INK)
text((W - 36, 36), "GEMINI KEY ART ×6  +  DERIVED REVEALS ×3", font(19, 400, press=True), INK, "ra")
text((W - 36, 72), "198 hi-bit placeholders remain  ·  prompts ready in assets/prompts.md", font(26, 600), INK, "ra")

# row 1: logo + hero room
plate(36, 160, 690, 352)
text((58, 174), "LOGO WORDMARK  ·  P05  ·  assets/gemini/logo_title.png", font(22, 700), DUSTY)
paste(P("assets/gemini/logo_title.png"), (66, 214, 630, 278))

plate(752, 160, 812, 352)
text((772, 174), "HERO LIVING ROOM  ·  P06  ·  assets/gemini/bg_hero_room.png", font(22, 700), DUSTY)
paste(P("assets/gemini/bg_hero_room.png"), (798, 212, 720, 280))

# row 2: cats
cat_info = [("cat_kairi", "KAIRI  ·  P01", "blonde British Shorthair · the tidy one", CORAL, 306),
            ("cat_flash", "FLASH  ·  P02", "black tortoiseshell · chaos agent", MINT, 322),
            ("cat_yoongi", "YOONGI  ·  P03", "grey tortoiseshell · sleepy sweetheart", SKY, 304)]
for i, (aid, name, sub, col, cw) in enumerate(cat_info):
    x = 36 + i * 516
    y = 528
    plate(x, y, 500, 376, fill=(255, 248, 229))
    text((x + 250, y + 14), name, font(32, 700), INK, "ma")
    d.rectangle((x + 6, y + 62, x + 494, y + 326), fill=col)
    # dither strip at the bottom of the coloured band
    for gx in range(x + 12, x + 490, 16):
        d.rectangle((gx, y + 318, gx + 8, y + 326), fill=tuple(max(0, c - 24) for c in col))
    paste(P("assets/gemini", aid + ".png"), (x + 250 - cw // 2, y + 58, cw, 270))
    text((x + 250, y + 336), sub, font(24, 600), INK, "ma")

# row 3: celebration + reveals + placeholders sample
y3 = 922
plate(36, y3, 700, 284)
text((56, y3 + 12), "CELEBRATION  ·  P04  ·  assets/gemini/art_celebration.png", font(22, 700), DUSTY)
paste(P("assets/gemini/art_celebration.png"), (66, y3 + 46, 640, 222))

plate(752, y3, 406, 284)
text((770, y3 + 12), "DERIVED REVEALS  ·  from P01–P03", font(22, 700), DUSTY)
for i, rid in enumerate(["reveal_kairi", "reveal_yoongi", "reveal_flash"]):
    paste(P("assets/gemini/reveals", rid + ".png"), (768 + i * 126, y3 + 48, 120, 150))
    text((768 + i * 126 + 60, y3 + 212), ["Kairi", "Yoongi", "Flash"][i], font(26, 700), INK, "ma")

plate(1174, y3, 390, 284, fill=(240, 232, 248))
text((1190, y3 + 12), "STILL PLACEHOLDER  ·  sample", font(22, 700), DUSTY)
paste(P("assets/placeholders/rooms/room_kitchen.png"), (1190, y3 + 48, 174, 122))
paste(P("assets/placeholders/items/item_cereal.png"), (1374, y3 + 48, 80, 80))
paste(P("assets/placeholders/items/item_cupcake.png") if os.path.exists(P("assets/placeholders/items/item_cupcake.png")) else P("assets/placeholders/items/shelf_cupcake.png"), (1464, y3 + 48, 80, 80))
paste(P("assets/placeholders/items/item_mug.png"), (1374, y3 + 128, 80, 80))
paste(P("assets/placeholders/items/item_pasta.png"), (1464, y3 + 128, 80, 80))
paste(P("assets/placeholders/merge/merge_studio_3.png"), (1190, y3 + 180, 174, 84))
text((1190, y3 + 262), "Rooms · items · clean · merge stages", font(19, 600), DUSTY)

text((W // 2, 1232), "Approve the cat designs + logo before further packs are generated  ·  style guide: docs/design/STYLE_GUIDE.md", font(23, 600), DUSTY, "ma")
os.makedirs(P("docs/design"), exist_ok=True)
im.save(P("docs/design/contact_sheet_M0.png"))
print("wrote docs/design/contact_sheet_M0.png", im.size)
