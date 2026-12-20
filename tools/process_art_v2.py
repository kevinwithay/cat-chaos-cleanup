#!/usr/bin/env python3
"""Process v0.2 Gemini raw outputs (base64 PNGs from gemini_run.py) into manifest-ready hi-bit pixel art.

Usage: python3 tools/process_art_v2.py [all|items|sheets|sand|icons|clean|rooms|merge|story|reveals]
Reads  <browse temp>/<name>.b64, decodes to /tmp/cc_art/raw/<name>.png, then writes final PNGs to
the exact asset path/size in assets/asset_manifest.json (assets/gemini/...). Run tools/apply_assets.py after.
Sheets:
  items_01..08  : 4x4 cells, 128 Tidy Sort item icons (manifest item_* order)
  shelf_01      : 4x3 cells, 12 Shelf Sort tiles
  merge_items_01: 3x3 cells, 9 Merge Room items
  sand_01       : 3x2 cells, 6 sand block tiles
  icons_01/02   : 4x4 / 4x3 cells, 27 UI icons (manifest icon order)
"""
from __future__ import annotations
import base64, json, os, sys
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAN = json.load(open(os.path.join(ROOT, "assets", "asset_manifest.json")))["entries"]
TMP = "/private/var/folders/hv/2lpb4rtj629980lj7fcy92040000gn/T"
RAW = "/tmp/cc_art/raw"
PREV = "/tmp/cc_preview"
os.makedirs(RAW, exist_ok=True)
os.makedirs(PREV, exist_ok=True)


def load_raw(name: str) -> Image.Image:
    out = os.path.join(RAW, name + ".png")
    b64p = os.path.join(TMP, name + ".b64")
    if os.path.exists(b64p):
        try:
            data = base64.b64decode(open(b64p).read().strip())
            with open(out, "wb") as f:
                f.write(data)
        except Exception as e:
            print("  ! cannot decode", name, e)
    if not os.path.exists(out):
        return None
    return Image.open(out).convert("RGB")


def save_asset(aid: str, im: Image.Image, preview: bool = True):
    rel = MAN[aid]["gemini"].replace("res://", "")
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if im.size != tuple(MAN[aid]["size"]):
        im = im.resize(tuple(MAN[aid]["size"]), Image.NEAREST)
    im.save(path, "PNG")
    if preview:
        pv = im.convert("RGB").copy()
        pv.thumbnail((640, 640), Image.LANCZOS)
        pv.save(os.path.join(PREV, "art_" + aid + ".png"))
    print(f"  -> {rel} {im.size} ({MAN[aid]['kind']})")


def cover_crop(im: Image.Image, aspect: float) -> Image.Image:
    w, h = im.size
    if w / h > aspect:
        nw = int(round(h * aspect))
        x = (w - nw) // 2
        return im.crop((x, 0, x + nw, h))
    nh = int(round(w / aspect))
    y = (h - nh) // 2
    return im.crop((0, y, w, y + nh))


def quant(im: Image.Image, colors: int) -> Image.Image:
    return im.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).convert("RGB")


def pixel_from_rgb(im: Image.Image, out_wh, logical_wh, colors=32) -> Image.Image:
    low = im.resize(logical_wh, Image.LANCZOS)
    low = quant(low, colors)
    return low.resize(out_wh, Image.NEAREST).convert("RGBA")


def _key_magenta(arr: np.ndarray) -> np.ndarray:
    """Near-pure flat magenta background only; pink/purple artwork is preserved. Evaluated on the RAW cell."""
    r = arr[..., 0].astype(int); g = arr[..., 1].astype(int); b = arr[..., 2].astype(int)
    return (r > 222) & (b > 222) & (g < 72) & (np.abs(r - b) < 45)


def _erode(mask: np.ndarray, times: int = 1) -> np.ndarray:
    # mask True = opaque
    m = mask.copy()
    for _ in range(times):
        p = np.pad(m, 1, mode="constant", constant_values=False)
        m = m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return m


def sprite_from_cell(cell: Image.Image, out_size: int, logical: int, colors=31, erode=1) -> Image.Image:
    # Step 1: find pink-free flat magenta on the raw cell only (preserves pink/lilac details)
    raw = np.array(cell)
    key = _key_magenta(raw)
    opaque_raw = (~key).astype(np.uint8) * 255
    # Step 2: downsample colour + coverage mask separately to the logical pixel grid
    low = cell.resize((logical, logical), Image.LANCZOS)
    am = np.array(Image.fromarray(opaque_raw, "L").resize((logical, logical), Image.LANCZOS))
    opaque = _erode(am > 130, erode)
    q = quant(low, colors)
    qa = np.array(q)
    if (~opaque).any() and opaque.any():
        fill = qa[opaque].mean(axis=0).astype(np.uint8)
        qa = qa.copy(); qa[~opaque] = fill
    rgba = np.dstack([qa, opaque.astype(np.uint8) * 255])
    return Image.fromarray(rgba, "RGBA").resize((out_size, out_size), Image.NEAREST)


def cells(im: Image.Image, cols: int, rows: int):
    w, h = im.size
    cw, ch = w // cols, h // rows
    for r in range(rows):
        for c in range(cols):
            yield im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))


# ------------------------------------------------------------------ category processors
def process_items():
    items = [k for k, e in MAN.items() if e["kind"] == "item" and k.startswith("item_")]
    idx = 0
    for si in range(1, 9):
        name = f"items_{si:02d}"
        im = load_raw(name)
        if im is None:
            print("  (missing raw)", name); continue
        for cell in cells(im, 4, 4):
            if idx >= len(items): break
            aid = items[idx]; idx += 1
            save_asset(aid, sprite_from_cell(cell, 256, 64, 31, erode=1))
    print("items processed:", idx, "/", len(items))


def process_sheets():
    # shelf tiles 4x3
    shelf = [k for k, e in MAN.items() if k.startswith("shelf_")]
    im = load_raw("shelf_01")
    if im is not None:
        it = cells(im, 4, 3); ok = 0
        for aid in shelf:
            try: cell = next(it)
            except StopIteration: break
            save_asset(aid, sprite_from_cell(cell, 256, 64, 31, erode=1)); ok += 1
        print("shelf tiles processed:", ok, "/", len(shelf))
    else:
        print("  (missing raw) shelf_01")
    # merge items 3x3
    mitems = [k for k, e in MAN.items() if e["kind"] == "merge_item"]
    im = load_raw("merge_items_01")
    if im is not None:
        it = cells(im, 3, 3); ok = 0
        for aid in mitems:
            try: cell = next(it)
            except StopIteration: break
            save_asset(aid, sprite_from_cell(cell, 256, 64, 31, erode=1)); ok += 1
        print("merge items processed:", ok, "/", len(mitems))
    else:
        print("  (missing raw) merge_items_01")


def process_sand():
    im = load_raw("sand_01")
    ids = ["sand_0", "sand_1", "sand_2", "sand_3", "sand_4", "sand_5"]
    if im is None:
        print("  (missing raw) sand_01"); return
    it = cells(im, 3, 2); ok = 0
    for aid in ids:
        try: cell = next(it)
        except StopIteration: break
        save_asset(aid, sprite_from_cell(cell, 160, 40, 31, erode=1)); ok += 1
    print("sand processed:", ok, "/", len(ids))


def process_icons():
    icons = [k for k, e in MAN.items() if e["kind"] == "icon"]
    idx = 0
    for name, cols, rows in (("icons_01", 4, 4), ("icons_02", 4, 3)):
        im = load_raw(name)
        if im is None:
            print("  (missing raw)", name); continue
        for cell in cells(im, cols, rows):
            if idx >= len(icons): break
            aid = icons[idx]; idx += 1
            save_asset(aid, sprite_from_cell(cell, 128, 64, 31, erode=2))
    print("icons processed:", idx, "/", len(icons))


def process_clean():
    ids = ["clean_helmet", "clean_bathroom", "clean_bike", "clean_boots", "clean_window", "clean_sink"]
    done = 0
    for aid in ids:
        name = "art_" + aid
        im = load_raw(name)
        if im is None:
            print("  (missing raw)", name); continue
        save_asset(aid, sprite_from_cell(cover_crop(im, 1.0), 900, 225, 31, erode=1)); done += 1
    print("clean objects processed:", done, "/", len(ids))


def process_rooms():
    ids = [k for k, e in MAN.items() if e["kind"] == "room_bg"]
    done = 0
    for aid in ids:
        name = aid + "_raw"   # e.g. room_bedroom_raw (kitchen: room_kitchen_raw)
        im = load_raw(name)
        if im is None:
            print("  (missing raw)", name); continue
        w, h = im.size
        im = im.crop((int(w * 0.065), int(h * 0.06), int(w * 0.935), int(h * 0.93)))  # trim Gemini's outer dark frame
        out = pixel_from_rgb(cover_crop(im, 1008 / 820), (1008, 820), (336, 273), 40)
        save_asset(aid, out); done += 1
    print("rooms processed:", done, "/", len(ids))


def process_merge():
    ids = [k for k, e in MAN.items() if e["kind"] == "merge_stage" and k.endswith("_3")]
    done = 0
    for aid in ids:
        name = "art_" + aid
        im = load_raw(name)
        if im is None:
            print("  (missing raw)", name); continue
        out = pixel_from_rgb(cover_crop(im, 960 / 460), (960, 460), (480, 230), 40)
        save_asset(aid, out); done += 1
    print("merge final stages processed:", done, "/", len(ids))


def process_story():
    ids = [k for k, e in MAN.items() if e["kind"] == "story_art"]
    done = 0
    for aid in ids:
        name = "art_" + aid
        im = load_raw(name)
        if im is None:
            print("  (missing raw)", name); continue
        if aid == "story_cover":
            out = pixel_from_rgb(cover_crop(im, 2.0), (1200, 600), (400, 200), 40)
        else:
            out = pixel_from_rgb(cover_crop(im, 16 / 9), (960, 540), (320, 180), 40)
        save_asset(aid, out); done += 1
    print("story art processed:", done, "/", len(ids))


def process_reveals():
    ids = ["reveal_gem", "reveal_cake"]
    done = 0
    for aid in ids:
        name = "art_" + aid
        im = load_raw(name)
        if im is None:
            print("  (missing raw)", name); continue
        out = pixel_from_rgb(cover_crop(im, 1.0), (768, 768), (256, 256), 40)
        save_asset(aid, out); done += 1
    print("reveals processed:", done, "/", len(ids))


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    fn = {"items": process_items, "sheets": process_sheets, "sand": process_sand, "icons": process_icons,
          "clean": process_clean, "rooms": process_rooms, "merge": process_merge, "story": process_story, "reveals": process_reveals}
    if what == "all":
        for k in ("items", "sheets", "sand", "icons", "clean", "reveals", "rooms", "merge", "story"):
            print("==", k); fn[k]()
    else:
        fn[what]()

if __name__ == "__main__":
    main()
