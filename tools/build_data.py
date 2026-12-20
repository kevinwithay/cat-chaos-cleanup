#!/usr/bin/env python3
"""Single source of truth for Cat Chaos Cleanup level data + asset manifest (Milestone 0).

Run: python3 tools/build_data.py
Writes: data/levels.json, assets/asset_manifest.json, docs/design/ASSET_MANIFEST.md
"""
from __future__ import annotations
import json, random, itertools, os, sys, copy
from datetime import datetime, timezone, timedelta

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SGT = timezone(timedelta(hours=8))

# ---------------------------------------------------------------- palette
INK = "#3F3347"
CORAL = "#FF8FA3"
MINT = "#A9E5D1"
SKY = "#B9DFFF"
BUTTER = "#FFE39A"
LILAC = "#D9C4F5"
PEACH = "#FFD0B3"
ROSE = "#FFB7C5"

ZONE = {
    "pantry": ("Pantry", BUTTER), "fridge": ("Fridge", SKY), "sink": ("Sink", MINT),
    "fruit": ("Fruit Bowl", PEACH),
    "toybox": ("Toy Box", MINT), "books": ("Bookshelf", SKY), "laundry": ("Laundry", LILAC),
    "tops": ("Tops", ROSE), "bottoms": ("Bottoms", SKY), "shoes": ("Shoes", BUTTER),
    "accessories": ("Accessories", LILAC),
    "study_books": ("Books", SKY), "art": ("Art", PEACH), "tech": ("Tech", MINT), "snacks": ("Snacks", BUTTER),
    "bath": ("Bathtub", SKY), "vanity": ("Vanity", ROSE), "cabinet": ("Cabinet", BUTTER),
    "holiday": ("Holiday", ROSE), "tools": ("Tools", SKY), "cleaning": ("Cleaning", MINT),
    "garden": ("Garden", BUTTER), "keepsakes": ("Keepsakes", LILAC),
    "plants": ("Plants", BUTTER), "bins": ("Recycling", LILAC),
    "cups": ("Cups", SKY), "bakery": ("Bakery", BUTTER), "coffee": ("Coffee Bar", MINT),
    "cafe_bins": ("Recycling", LILAC),
    "makeup": ("Makeup", ROSE), "hair": ("Hair", LILAC), "skincare": ("Skincare", MINT),
    "nails": ("Nails", SKY), "perfume": ("Perfume", BUTTER),
}

def z(zid):
    label, color = ZONE[zid]
    return {"id": zid, "label": label, "color": color}

def it(art, label, zone):
    return {"art": art, "label": label, "zone": zone}

# ---------------------------------------------------------------- TIDY levels
def tidy(level_id, title, room, bg, zones, items, coach, par_time, theme):
    return {
        "id": level_id, "mode": "tidy", "mode_name": "Tidy Sort", "title": title,
        "room": room, "par_time": par_time, "coach": coach,
        "config": {"bg": bg, "theme": theme, "zones": [z(x) for x in zones], "items": items},
    }

TIDY = [
    tidy("tidy_kitchen_1", "Kitchen Warm-up", "Sunny Kitchen", "room_kitchen",
         ["pantry", "fridge", "sink"], [
             it("item_cereal", "Cereal", "pantry"), it("item_pasta", "Pasta", "pantry"),
             it("item_milk", "Milk", "fridge"), it("item_cheese", "Cheese", "fridge"),
             it("item_mug", "Mug", "sink"), it("item_plate", "Plate", "sink"),
         ], "Drag each thing to its matching spot.", 40, "kitchen"),
    tidy("tidy_kitchen_2", "Fridge Fiesta", "Sunny Kitchen", "room_kitchen",
         ["pantry", "fridge", "fruit"], [
             it("item_rice", "Rice", "pantry"), it("item_beans", "Beans", "pantry"), it("item_crackers", "Crackers", "pantry"),
             it("item_yogurt", "Yogurt", "fridge"), it("item_butter", "Butter", "fridge"), it("item_juice", "Juice", "fridge"),
             it("item_banana", "Banana", "fruit"), it("item_strawberry", "Berry", "fruit"), it("item_orange", "Orange", "fruit"),
         ], "Three snacks, three homes. Easy peasy.", 55, "kitchen"),
    tidy("tidy_bedroom_1", "Bedroom Blitz", "Dreamy Bedroom", "room_bedroom",
         ["toybox", "books", "laundry"], [
             it("item_teddy", "Teddy", "toybox"), it("item_blocks", "Blocks", "toybox"), it("item_ball", "Ball", "toybox"),
             it("item_storybook", "Story", "books"), it("item_comic", "Comic", "books"),
             it("item_sock", "Sock", "laundry"), it("item_hoodie", "Hoodie", "laundry"), it("item_scarf", "Scarf", "laundry"),
         ], "Flash had a pillow party. Let's tidy!", 55, "bedroom"),
    tidy("tidy_wardrobe_1", "Wardrobe Whirl", "Dreamy Bedroom", "room_wardrobe",
         ["tops", "bottoms", "shoes", "accessories"], [
             it("item_tshirt", "T-shirt", "tops"), it("item_sweater", "Sweater", "tops"), it("item_jacket", "Jacket", "tops"),
             it("item_jeans", "Jeans", "bottoms"), it("item_shorts", "Shorts", "bottoms"), it("item_skirt", "Skirt", "bottoms"),
             it("item_sneakers", "Sneakers", "shoes"), it("item_boots", "Boots", "shoes"), it("item_slippers", "Slippers", "shoes"),
             it("item_cap", "Cap", "accessories"), it("item_mittens", "Mittens", "accessories"), it("item_sunglasses", "Shades", "accessories"),
         ], "Sort by kind: tops, bottoms, shoes and extras.", 70, "wardrobe"),
    tidy("tidy_desk_1", "Desk Dash", "Study & Entry", "room_desk",
         ["study_books", "art", "tech", "snacks"], [
             it("item_textbook", "Textbook", "study_books"), it("item_notebook", "Notebook", "study_books"), it("item_dictionary", "Dictionary", "study_books"),
             it("item_pencils", "Pencils", "art"), it("item_sketchpad", "Sketchpad", "art"), it("item_paints", "Paints", "art"),
             it("item_mouse", "Mouse", "tech"), it("item_charger", "Charger", "tech"), it("item_headphones", "Headphones", "tech"),
             it("item_cookie", "Cookie", "snacks"), it("item_granola", "Granola", "snacks"), it("item_cracker_snack", "Crackers", "snacks"),
         ], "Kairi's study is buried. Find every home.", 70, "desk"),
    tidy("tidy_bathroom_1", "Bathroom Bubbles", "Bubble Bathroom", "room_bathroom",
         ["bath", "vanity", "laundry", "cabinet"], [
             it("item_duck", "Rubber Duck", "bath"), it("item_towel", "Towel", "bath"), it("item_brush", "Scrub Brush", "bath"),
             it("item_toothbrush", "Toothbrush", "vanity"), it("item_toothpaste", "Toothpaste", "vanity"), it("item_soap", "Soap", "vanity"),
             it("item_robe", "Robe", "laundry"), it("item_bathmat", "Bath Mat", "laundry"), it("item_loofah", "Loofah", "laundry"),
             it("item_shampoo", "Shampoo", "cabinet"), it("item_lotion", "Lotion", "cabinet"), it("item_comb", "Comb", "cabinet"),
         ], "Bubbles everywhere! Tidy by where each thing lives.", 75, "bathroom"),
    tidy("tidy_storeroom_1", "Storeroom Scramble", "Storeroom & Yard", "room_storeroom",
         ["holiday", "tools", "cleaning", "garden", "keepsakes"], [
             it("item_ornaments", "Ornaments", "holiday"), it("item_lights", "Fairy Lights", "holiday"), it("item_wrapping", "Wrapping", "holiday"),
             it("item_hammer", "Hammer", "tools"), it("item_tape", "Tape", "tools"), it("item_screws", "Screws", "tools"),
             it("item_detergent", "Detergent", "cleaning"), it("item_duster", "Duster", "cleaning"), it("item_bucket", "Bucket", "cleaning"),
             it("item_seeds", "Seeds", "garden"), it("item_trowel", "Trowel", "garden"), it("item_gloves", "Gloves", "garden"),
             it("item_photos", "Photos", "keepsakes"), it("item_trophy", "Trophy", "keepsakes"), it("item_letter", "Letters", "keepsakes"),
         ], "Five boxes, fifteen things. You've got this!", 90, "storeroom"),
    tidy("tidy_yard_1", "Service Yard Shuffle", "Storeroom & Yard", "room_yard",
         ["plants", "tools", "cleaning", "bins"], [
             it("item_wateringcan", "Watering Can", "plants"), it("item_fernpot", "Fern Pot", "plants"), it("item_cactus", "Cactus", "plants"), it("item_fertilizer", "Plant Food", "plants"),
             it("item_rake", "Rake", "tools"), it("item_hose", "Hose", "tools"), it("item_trowel2", "Trowel", "tools"), it("item_gloves2", "Gloves", "tools"),
             it("item_bucket2", "Bucket", "cleaning"), it("item_broom", "Broom", "cleaning"), it("item_dustpan", "Dustpan", "cleaning"), it("item_scrubbie", "Scrubbie", "cleaning"),
             it("item_bottle", "Bottle", "bins"), it("item_cardboard", "Cardboard", "bins"), it("item_can", "Can", "bins"), it("item_paper", "Paper", "bins"),
         ], "Sort the yard: green things, tools, suds and bins.", 95, "yard"),
    tidy("tidy_cafe_1", "Café Closing", "Café & Vanity", "room_cafe",
         ["cups", "bakery", "fruit", "coffee", "cafe_bins"], [
             it("item_latte", "Latte", "cups"), it("item_cappuccino", "Cappuccino", "cups"), it("item_teacup", "Teacup", "cups"), it("item_glass", "Glass", "cups"),
             it("item_croissant", "Croissant", "bakery"), it("item_muffin", "Muffin", "bakery"), it("item_bagel", "Bagel", "bakery"), it("item_tart", "Tart", "bakery"),
             it("item_banana2", "Banana", "fruit"), it("item_lemon", "Lemon", "fruit"), it("item_berries", "Berries", "fruit"), it("item_peach", "Peach", "fruit"),
             it("item_beans2", "Coffee Beans", "coffee"), it("item_grinder", "Grinder", "coffee"), it("item_syrup", "Syrup", "coffee"), it("item_cocoa", "Cocoa", "coffee"),
             it("item_napkin", "Napkins", "cafe_bins"), it("item_straw", "Straws", "cafe_bins"), it("item_lid", "Cup Lids", "cafe_bins"), it("item_takeawaybox", "Takeaway Box", "cafe_bins"),
         ], "Twenty things before the café opens. One at a time!", 110, "cafe"),
    tidy("tidy_vanity_1", "Vanity Vanity", "Café & Vanity", "room_vanity",
         ["makeup", "hair", "skincare", "nails", "perfume"], [
             it("item_lipstick", "Lipstick", "makeup"), it("item_blush", "Blush", "makeup"), it("item_eyeshadow", "Eyeshadow", "makeup"), it("item_mascara", "Mascara", "makeup"),
             it("item_hairbrush", "Hairbrush", "hair"), it("item_hairpins", "Hair Pins", "hair"), it("item_hairdryer", "Hairdryer", "hair"),
             it("item_facemask", "Face Mask", "skincare"), it("item_serum", "Serum", "skincare"), it("item_moisturizer", "Moisturizer", "skincare"), it("item_sunscreen", "Sunscreen", "skincare"),
             it("item_nailpolish", "Nail Polish", "nails"), it("item_nailfile", "Nail File", "nails"), it("item_clippers", "Clippers", "nails"),
             it("item_perfume", "Perfume", "perfume"), it("item_bodymist", "Body Mist", "perfume"), it("item_candle", "Candle", "perfume"), it("item_jewelrybox", "Jewelry Box", "perfume"),
         ], "Glitter, creams and curls. Sort them all by type.", 115, "vanity"),
]
# The duplicate art ids above (item_trowel2, item_banana2, ...) get remapped to their real art ids.
ART_ALIAS = {"item_trowel2": "item_trowel2", "item_gloves2": "item_gloves2", "item_bucket2": "item_bucket2",
             "item_banana2": "item_banana2", "item_beans2": "item_beans2"}
# Keep each with its own placeholder art and label/caption for clean colouring in the final pack.
SPECIAL_ART = {
    "item_trowel2": ("item_trowel_yard", "Trowel", "Tools"),
    "item_gloves2": ("item_gloves_yard", "Gloves", "Tools"),
    "item_bucket2": ("item_bucket_yard", "Bucket", "Cleaning"),
    "item_banana2": ("item_banana_cafe", "Banana", "Fruit Bowl"),
    "item_beans2": ("item_coffee_beans", "Coffee Beans", "Coffee Bar"),
}
for lv in TIDY:
    for item in lv["config"]["items"]:
        if item["art"] in SPECIAL_ART:
            item["art"] = SPECIAL_ART[item["art"]][0]

# Daily pools (use the same item art as the Tidy levels)
def pool(theme, name, bg, items):
    zone_ids = []
    for _, _, zid in items:
        if zid not in zone_ids:
            zone_ids.append(zid)
    return {"theme": theme, "name": name, "bg": bg,
            "zones": [z(x) for x in zone_ids],
            "items": [it(a, l, zid) for a, l, zid in items]}

DAILY_POOLS = [
    pool("kitchen", "Kitchen Dash", "room_kitchen", [
        ("item_cereal", "Cereal", "pantry"), ("item_pasta", "Pasta", "pantry"), ("item_rice", "Rice", "pantry"),
        ("item_milk", "Milk", "fridge"), ("item_cheese", "Cheese", "fridge"), ("item_yogurt", "Yogurt", "fridge"), ("item_juice", "Juice", "fridge"),
        ("item_mug", "Mug", "sink"), ("item_plate", "Plate", "sink"), ("item_teacup", "Teacup", "sink"),
        ("item_banana_cafe", "Banana", "fruit"), ("item_strawberry", "Berry", "fruit"), ("item_orange", "Orange", "fruit"),
    ]),
    pool("bedroom", "Bedroom Dash", "room_bedroom", [
        ("item_teddy", "Teddy", "toybox"), ("item_blocks", "Blocks", "toybox"), ("item_ball", "Ball", "toybox"),
        ("item_storybook", "Story", "books"), ("item_comic", "Comic", "books"), ("item_notebook", "Notebook", "books"),
        ("item_sock", "Sock", "laundry"), ("item_hoodie", "Hoodie", "laundry"), ("item_scarf", "Scarf", "laundry"), ("item_slippers", "Slippers", "laundry"),
    ]),
    pool("desk", "Desk Dash", "room_desk", [
        ("item_textbook", "Textbook", "study_books"), ("item_notebook", "Notebook", "study_books"), ("item_dictionary", "Dictionary", "study_books"),
        ("item_pencils", "Pencils", "art"), ("item_sketchpad", "Sketchpad", "art"), ("item_paints", "Paints", "art"),
        ("item_mouse", "Mouse", "tech"), ("item_charger", "Charger", "tech"), ("item_headphones", "Headphones", "tech"),
        ("item_cookie", "Cookie", "snacks"), ("item_granola", "Granola", "snacks"), ("item_cracker_snack", "Crackers", "snacks"),
    ]),
    pool("vanity", "Vanity Dash", "room_vanity", [
        ("item_lipstick", "Lipstick", "makeup"), ("item_blush", "Blush", "makeup"), ("item_mascara", "Mascara", "makeup"),
        ("item_hairbrush", "Hairbrush", "hair"), ("item_hairpins", "Hair Pins", "hair"), ("item_hairdryer", "Hairdryer", "hair"),
        ("item_facemask", "Face Mask", "skincare"), ("item_serum", "Serum", "skincare"), ("item_moisturizer", "Moisturizer", "skincare"),
        ("item_nailpolish", "Nail Polish", "nails"), ("item_nailfile", "Nail File", "nails"), ("item_clippers", "Clippers", "nails"),
        ("item_perfume", "Perfume", "perfume"), ("item_bodymist", "Body Mist", "perfume"), ("item_candle", "Candle", "perfume"),
    ]),
]

# ---------------------------------------------------------------- SAND levels
def groups_of(g, cols, rows):
    seen = set(); out = []
    for r in range(rows):
        for c in range(cols):
            if (r, c) in seen: continue
            col = g[r][c]; stack = [(r, c)]; seen.add((r, c)); cells = []
            while stack:
                rr, cc = stack.pop(); cells.append((rr, cc))
                for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nr, nc = rr + dr, cc + dc
                    if 0 <= nr < rows and 0 <= nc < cols and (nr, nc) not in seen and g[nr][nc] == col:
                        seen.add((nr, nc)); stack.append((nr, nc))
            out.append((col, cells))
    return out

def gen_sand(seed, cols, rows, colors):
    rng = random.Random(seed)
    best = None
    for attempt in range(3000):
        g = [[rng.randrange(colors) for _ in range(cols)] for _ in range(rows)]
        gs = groups_of(g, cols, rows)
        valid = [len(c) for _, c in gs if len(c) >= 3]
        total = sum(valid)
        present = len({g[r][c] for r in range(rows) for c in range(cols)})
        if present < colors: continue
        score = 0
        if len(valid) >= 4: score += 3
        if total <= 0.42 * cols * rows: score += 2
        if max(valid or [0]) <= 9: score += 2
        if best is None or score > best[0]:
            best = (score, g)
        if score >= 7:
            break
    return best[1]

SAND_DEFS = [
    ("sand_1", "Sock Drawer Dig", 5, 6, 7, 3, "reveal_kairi", 50, "Sock Drawer", "Somebody buried the sock drawer in sand!"),
    ("sand_2", "Bubble Hideout", 10, 7, 8, 4, "reveal_yoongi", 60, "Bubble Hideout", "Tap 3+ touching blocks of the same colour to dig."),
    ("sand_3", "Storeroom Secrets", 14, 7, 9, 4, "reveal_gem", 65, "Storeroom", "Bigger sand piles, four colours. Keep digging!"),
    ("sand_4", "Café Crunch", 19, 8, 9, 5, "reveal_cake", 75, "Café Counter", "Five colours now. Look for big groups first."),
    ("sand_5", "Studio Finale", 21, 9, 10, 6, "reveal_flash", 95, "Dream Studio", "The big dig! Six colours, one very happy Flash."),
]
SAND = []
for i, (sid, title, seed, cols, rows, colors, reveal, par, room, coach) in enumerate(SAND_DEFS):
    g = gen_sand(seed, cols, rows, colors)
    gs = [len(c) for _, c in groups_of(g, cols, rows) if len(c) >= 3]
    print(f"[sand] {sid}: {cols}x{rows} colors={colors} valid_groups={len(gs)} sizes={sorted(gs, reverse=True)[:8]}")
    SAND.append({
        "id": sid, "mode": "sand", "mode_name": "Sand Block", "title": title, "room": room,
        "par_time": par, "coach": coach, "config": {
            "cols": cols, "rows": rows, "colors": colors, "reveal": reveal,
            "grid": ["".join(str(v) for v in row) for row in g],
            "bg": ["#FFE9B8", "#D3EAFF", "#FFE0C7", "#FFD7DE", "#E3D4F7"][i],
        },
    })

# ---------------------------------------------------------------- SHELF levels
def find_matches(grid, R, C):
    m = set()
    for r in range(R):
        c = 0
        while c < C:
            v = grid[r][c]
            if v >= 0:
                c2 = c
                while c2 + 1 < C and grid[r][c2 + 1] == v: c2 += 1
                if c2 - c + 1 >= 3: m.update((r, k) for k in range(c, c2 + 1))
                c = c2 + 1
            else: c += 1
    for c in range(C):
        r = 0
        while r < R:
            v = grid[r][c]
            if v >= 0:
                r2 = r
                while r2 + 1 < R and grid[r2 + 1][c] == v: r2 += 1
                if r2 - r + 1 >= 3: m.update((k, c) for k in range(r, r2 + 1))
                r = r2 + 1
            else: r += 1
    return m

def gravity(grid, R, C):
    g = [row[:] for row in grid]
    for c in range(C):
        vals = [g[r][c] for r in range(R) if g[r][c] >= 0]
        for r in range(R):
            g[r][c] = -1
        for i, v in enumerate(vals):
            g[R - len(vals) + i][c] = v
    return g

def resolve(grid, R, C):
    g = [row[:] for row in grid]; total = 0; cascades = 0
    while True:
        m = find_matches(g, R, C)
        if not m: break
        for r, c in m: g[r][c] = -1
        total += len(m); cascades += 1
        g = gravity(g, R, C)
    return g, total, cascades

def all_swaps(g, R, C):
    cells = [(r, c) for r in range(R) for c in range(C) if g[r][c] >= 0]
    for a, b in itertools.combinations(cells, 2):
        if g[a[0]][a[1]] == g[b[0]][b[1]]: continue
        ng = [row[:] for row in g]
        ng[a[0]][a[1]], ng[b[0]][b[1]] = ng[b[0]][b[1]], ng[a[0]][a[1]]
        if not find_matches(ng, R, C): continue
        res, gain, casc = resolve(ng, R, C)
        yield (a, b, gain, casc, tuple(tuple(row) for row in res))

def can_reach(start, R, C, target, max_nodes=180000):
    start = tuple(tuple(row) for row in start)
    best = {start: 0}; nodes = [0]
    import sys as _s
    sys.setrecursionlimit(10000)
    def dfs(state, cleared):
        nodes[0] += 1
        if cleared >= target: return True
        if nodes[0] > max_nodes: return False
        rem = sum(1 for row in state for v in row if v >= 0)
        if cleared + rem < target: return False
        gl = [list(row) for row in state]
        moves = []
        seen = set()
        for a, b, gain, casc, res in all_swaps(gl, R, C):
            if res in seen: continue
            seen.add(res)
            moves.append((gain, casc, res))
        moves.sort(key=lambda x: (-x[0], -x[1]))
        for gain, casc, res in moves:
            nc = cleared + gain
            if best.get(res, -1) >= nc: continue
            best[res] = nc
            if dfs(res, nc): return True
        return False
    ok = dfs(start, 0)
    return ok, nodes[0]

def gen_shelf(seed, R, C, types, target):
    rng = random.Random(seed)
    for attempt in range(400):
        g = [[rng.randrange(types) for _ in range(C)] for _ in range(R)]
        if find_matches(g, R, C): continue
        # must have a move
        if not any(True for _ in all_swaps(g, R, C)): continue
        ok, nodes = can_reach(g, R, C, target, max_nodes=60000)
        if ok:
            print(f"[shelf] seed={seed} {R}x{C} types={types} target={target} attempt={attempt} nodes={nodes}")
            return g, nodes
    raise RuntimeError(f"could not generate shelf {seed}")

SHELF_DEFS = [
    ("shelf_1", "Pantry Shuffle", 31, 4, 4, 3, 9, 50, "Kitchen", "food", "Sweet treats", "Tap two goodies to swap them. Line up 3!"),
    ("shelf_2", "Bookshelf Boogie", 71, 4, 5, 4, 12, 65, "Study & Entry", "books", "Story shelf", "Swap any two books. Three in a row tidy away!"),
    ("shelf_3", "Vanity Shelf", 161, 4, 5, 4, 12, 70, "Café & Vanity", "cosmetics", "Glow-up shelf", "Lipsticks, perfume, powder, polish — match 3!"),
]
SHELF_META = {
    "food": [("shelf_cupcake", "Cupcake", "#FFB7C5", "cupcake"), ("shelf_donut", "Donut", "#FFD0B3", "donut"),
             ("shelf_cookie", "Cookie", "#FFE39A", "cookie"), ("shelf_macaron", "Macaron", "#D9C4F5", "macaron")],
    "books": [("shelf_book_story", "Story", "#FFB7C5", "book"), ("shelf_book_mystery", "Mystery", "#B9DFFF", "book"),
              ("shelf_book_art", "Art", "#A9E5D1", "book"), ("shelf_book_travel", "Travel", "#FFE39A", "book")],
    "cosmetics": [("shelf_lipstick", "Lipstick", "#FF8FA3", "lipstick"), ("shelf_perfume", "Perfume", "#B9DFFF", "bottle"),
                  ("shelf_compact", "Powder", "#A9E5D1", "compact"), ("shelf_nailpolish", "Polish", "#D9C4F5", "polish")],
}
SHELF = []
for idx, (sid, title, seed, R, C, types, target, par, room, theme, shelf_name, coach) in enumerate(SHELF_DEFS):
    g, nodes = gen_shelf(seed, R, C, types, target)
    SHELF.append({
        "id": sid, "mode": "shelf", "mode_name": "Shelf Sort", "title": title, "room": room,
        "par_time": par, "coach": coach, "config": {
            "rows": R, "cols": C, "theme": theme, "shelf_name": shelf_name, "target_clear": target,
            "seed": seed, "types": [{"art": a, "name": n, "color": col, "symbol": sym} for a, n, col, sym in SHELF_META[theme]],
            "grid": ["".join(str(v) for v in row) for row in g],
            "verified_solution_nodes": nodes,
        },
    })

# ---------------------------------------------------------------- CLEAN levels
CLEAN = [
    {"id": "clean_helmet", "mode": "clean", "mode_name": "Clean Swipe", "title": "Helmet Splash", "room": "Study & Entry",
     "par_time": 45, "coach": "Rub the mud away with your finger. Foam is a good sign!",
     "config": {"object_art": "clean_helmet", "object_name": "Helmet", "blob_count": 34, "seed": 81,
                "target": 0.95, "bg": "#D3EAFF", "blob_kinds": ["mud", "mud", "mud", "leaf"], "rect": [0.24, 0.26, 0.52, 0.46]}},
    {"id": "clean_bathroom", "mode": "clean", "mode_name": "Clean Swipe", "title": "Sparkle Bathroom", "room": "Bubble Bathroom",
     "par_time": 55, "coach": "Scrub every soap cloud until the room sparkles.",
     "config": {"object_art": "clean_bathroom", "object_name": "Bathtub", "blob_count": 42, "seed": 97,
                "target": 0.95, "bg": "#FFE0C7", "blob_kinds": ["soap", "soap", "dust", "mud"], "rect": [0.20, 0.27, 0.60, 0.48]}},
]

# ---------------------------------------------------------------- MERGE chapter
MERGE = [{
    "id": "merge_studio_1", "mode": "merge", "mode_name": "Merge Room", "title": "Studio Glow-Up", "room": "Dream Studio",
    "par_time": 0, "coach": "Tap the Goodie Box, then merge two matching things to level them up!",
    "config": {
        "cols": 5, "rows": 4, "chapter_name": "Chapter 1 · Cosy Studio",
        "stages": ["merge_studio_0", "merge_studio_1", "merge_studio_2", "merge_studio_3"],
        "stage_names": ["Empty Room", "Warm Glow", "Leafy Corner", "Cosy Studio"],
        "chains": [
            {"id": "lamp", "name": "Lamp", "color": "#FFE39A", "tiers": [
                {"name": "Tea Light", "art": "merge_lamp_1"}, {"name": "Table Lamp", "art": "merge_lamp_2"}, {"name": "Floor Lamp", "art": "merge_lamp_3"}]},
            {"id": "plant", "name": "Plant", "color": "#A9E5D1", "tiers": [
                {"name": "Sprout", "art": "merge_plant_1"}, {"name": "Fern", "art": "merge_plant_2"}, {"name": "Monstera", "art": "merge_plant_3"}]},
            {"id": "cushion", "name": "Cushion", "color": "#FFB7C5", "tiers": [
                {"name": "Pillow", "art": "merge_cushion_1"}, {"name": "Cushion", "art": "merge_cushion_2"}, {"name": "Armchair", "art": "merge_cushion_3"}]},
        ],
        "goals": [
            {"chain": "lamp", "tier": 3, "label": "Floor Lamp"},
            {"chain": "plant", "tier": 3, "label": "Monstera"},
            {"chain": "cushion", "tier": 3, "label": "Armchair"},
        ],
        "start_items": [
            {"cell": 5, "chain": "lamp", "tier": 1}, {"cell": 8, "chain": "plant", "tier": 1},
            {"cell": 11, "chain": "cushion", "tier": 1}, {"cell": 14, "chain": "lamp", "tier": 1},
        ],
        "box_cycle": ["plant", "cushion", "lamp", "plant", "cushion", "lamp", "plant", "cushion", "lamp", "lamp", "plant", "cushion"],
    },
}]

# ---------------------------------------------------------------- chapters + order
CHAPTERS = [
    {"id": "kitchen", "name": "Sunny Kitchen", "subtitle": "Cereal bandits struck here.", "color": "#FFE39A", "accent": "#FFB86B", "icon": "ui_mode_tidy", "bg": "#FFF1CF"},
    {"id": "bedroom", "name": "Dreamy Bedroom", "subtitle": "Socks everywhere. Everywhere.", "color": "#D9C4F5", "accent": "#B79BEB", "icon": "ui_mode_sand", "bg": "#F2EAFC"},
    {"id": "study", "name": "Study & Entry", "subtitle": "Books, boots and a muddy helmet.", "color": "#A9E5D1", "accent": "#3E9C8B", "icon": "ui_mode_shelf", "bg": "#E9F8F1"},
    {"id": "bathroom", "name": "Bubble Bathroom", "subtitle": "Foam on the mirror, mud on the mat.", "color": "#B9DFFF", "accent": "#5A9ED6", "icon": "ui_mode_clean", "bg": "#EAF4FF"},
    {"id": "storeroom", "name": "Storeroom & Yard", "subtitle": "Boxes, bikes and balcony plants.", "color": "#FFD0B3", "accent": "#E58C5A", "icon": "ui_mode_tidy", "bg": "#FFF0E5"},
    {"id": "cafe", "name": "Café & Vanity", "subtitle": "Crumbs at the counter, glitter at the mirror.", "color": "#FFB7C5", "accent": "#E06A85", "icon": "ui_mode_merge", "bg": "#FFF0F3"},
    {"id": "studio", "name": "Dream Studio", "subtitle": "The big makeover finale.", "color": "#E3D4F7", "accent": "#8B6BB1", "icon": "ui_mode_merge", "bg": "#F3EDFC"},
]
MODE_CHAPTER = {"tidy_kitchen_1": "kitchen", "tidy_kitchen_2": "kitchen", "shelf_1": "kitchen",
                "tidy_bedroom_1": "bedroom", "sand_1": "bedroom", "tidy_wardrobe_1": "bedroom",
                "shelf_2": "study", "clean_helmet": "study", "tidy_desk_1": "study",
                "sand_2": "bathroom", "tidy_bathroom_1": "bathroom", "clean_bathroom": "bathroom",
                "tidy_storeroom_1": "storeroom", "sand_3": "storeroom", "tidy_yard_1": "storeroom",
                "shelf_3": "cafe", "tidy_cafe_1": "cafe", "tidy_vanity_1": "cafe",
                "sand_4": "studio", "merge_studio_1": "studio", "sand_5": "studio"}

ALL_BY_ID = {lv["id"]: lv for lv in (TIDY + SAND + SHELF + CLEAN + MERGE)}
# True player path: chapter by chapter, 3 stops per room, levels numbered 1..21 in this order.
ORDER = [
    "tidy_kitchen_1", "tidy_kitchen_2", "shelf_1",
    "tidy_bedroom_1", "sand_1", "tidy_wardrobe_1",
    "shelf_2", "clean_helmet", "tidy_desk_1",
    "sand_2", "tidy_bathroom_1", "clean_bathroom",
    "tidy_storeroom_1", "sand_3", "tidy_yard_1",
    "shelf_3", "tidy_cafe_1", "tidy_vanity_1",
    "sand_4", "merge_studio_1", "sand_5",
]
assert len(ORDER) == 21
assert set(ORDER) == set(ALL_BY_ID.keys())
ALL = [ALL_BY_ID[x] for x in ORDER]
assert len(TIDY) == 10 and len(SAND) == 5 and len(SHELF) == 3 and len(CLEAN) == 2 and len(MERGE) == 1
for i, lv in enumerate(ALL, 1):
    lv["index"] = i
    lv["chapter"] = MODE_CHAPTER[lv["id"]]
    lv["unlock_prev"] = ALL[i - 2]["id"] if i > 1 else None
    lv["next"] = ALL[i]["id"] if i < len(ALL) else None

# Countdown timers: every level and Daily Tidy must be finished before time_limit runs out.
# par_time is the faster target for the 3rd star (finish under par, with no hints).
TIME_LIMITS = {
    # (3-star par time, hard countdown limit) — tuned so dawdling loses, but a focused run is fair.
    "tidy_kitchen_1": (24, 34), "tidy_kitchen_2": (32, 44), "shelf_1": (34, 48),
    "tidy_bedroom_1": (28, 40), "sand_1": (32, 45), "tidy_wardrobe_1": (40, 55),
    "shelf_2": (44, 60), "clean_helmet": (30, 42), "tidy_desk_1": (40, 55),
    "sand_2": (44, 60), "tidy_bathroom_1": (40, 55), "clean_bathroom": (38, 52),
    "tidy_storeroom_1": (48, 65), "sand_3": (55, 75), "tidy_yard_1": (52, 70),
    "shelf_3": (48, 65), "tidy_cafe_1": (64, 85), "tidy_vanity_1": (58, 78),
    "sand_4": (66, 90), "merge_studio_1": (85, 120), "sand_5": (80, 110),
}
for lv in ALL:
    par, limit = TIME_LIMITS[lv["id"]]
    lv["par_time"] = par
    lv["time_limit"] = limit

LEVELS_DOC = {
    "version": 2, "milestone": 0, "title": "Cat Chaos Cleanup",
    "generated_at": datetime.now(SGT).isoformat(timespec="seconds"),
    "chapters": CHAPTERS, "levels": ALL, "daily_pools": DAILY_POOLS,
    "star_rules": {"fail": "timer reaches zero before the level is finished", "base": 1, "no_hint_bonus": 1, "speed_bonus": "finish within par_time", "three_stars": "no hints AND finish within par_time", "pause": "the countdown keeps running under the pause menu; backgrounding the app pauses it"},
    "milestone_content": {"tidy": 10, "sand": 5, "shelf": 3, "clean": 2, "merge_chapters": 1, "total_levels": 21},
}

# ---------------------------------------------------------------- ASSET MANIFEST
ENTRIES = {}
def P(rel): return "res://assets/placeholders/" + rel
def G(rel): return "res://assets/gemini/" + rel

def add_asset(aid, kind, size, rel, *, status="placeholder", key=False, prompt_id=None, notes="", **meta):
    active = P(rel)
    entries = ENTRIES
    if aid in entries:
        # merge metadata if needed (first wins for art colour)
        return entries[aid]
    entries[aid] = {
        "id": aid, "kind": kind, "size": list(size), "key_art": key, "status": status,
        "active": active, "placeholder": P(rel), "gemini": G(rel),
        "prompt_id": prompt_id, "notes": notes, "meta": meta,
    }
    return entries[aid]

def vec_fallback(aid, kind, size, rel, prompt_id, notes, **meta):
    return add_asset(aid, kind, size, rel, status="vector_fallback", key=True, prompt_id=prompt_id,
                     notes=("Gemini image generation was unavailable (quota) at build time. Vector fallback is active; "
                            "replace via tools/apply_assets.py after generating from assets/prompts.md. ") + notes, **meta)

# 1) Key art — Gemini targets with vector fallbacks active
vec_fallback("cat_kairi", "character", (768, 768), "cat_kairi.png", "P01",
             "Hero pose: sitting, holding feather duster. Locked design once approved.", name="Kairi", pal="kairi")
vec_fallback("cat_flash", "character", (768, 768), "cat_flash.png", "P02",
             "Hero pose: pouncing on yarn, meowing. Locked design once approved.", name="Flash", pal="flash")
vec_fallback("cat_yoongi", "character", (768, 768), "cat_yoongi.png", "P03",
             "Hero pose: hugging cushion, sleepy. Locked design once approved.", name="Yoongi", pal="yoongi")
vec_fallback("logo_title", "logo", (1200, 600), "logo_title.png", "P04",
             "Two-line wordmark: Cat Chaos / Cleanup. Exact spelling.", line1="Cat Chaos", line2="Cleanup")
vec_fallback("bg_hero_room", "hero_bg", (960, 640), "bg_hero_room.png", "P05",
             "Messy cosy living room, landscape, no cats, no text.", room="living")
vec_fallback("art_celebration", "celebration", (960, 640), "art_celebration.png", "P06",
             "All three cats celebrating in a tidy room with confetti.", cats=["Kairi", "Flash", "Yoongi"])

# 2) Room backgrounds for Tidy Sort levels
ROOMS = {
    "room_kitchen": ("Kitchen", "#FFE9B8", "#F3C49C", "#A9E5D1", "kitchen"),
    "room_bedroom": ("Bedroom", "#E5D7F7", "#E8B7C4", "#FFE39A", "bedroom"),
    "room_wardrobe": ("Wardrobe", "#F3E3D3", "#D9B48F", "#FFB7C5", "wardrobe"),
    "room_desk": ("Study Desk", "#CFEFE2", "#E3BF97", "#B9DFFF", "desk"),
    "room_bathroom": ("Bathroom", "#D3EAFF", "#B7E3E8", "#FFFDF8", "bathroom"),
    "room_storeroom": ("Storeroom", "#FFE0C7", "#D8B48F", "#A9D8A0", "storeroom"),
    "room_yard": ("Service Yard", "#DDEED8", "#C9B79C", "#FFE39A", "yard"),
    "room_cafe": ("Café", "#FFD7DE", "#F4E3C8", "#FF8FA3", "cafe"),
    "room_vanity": ("Vanity", "#F6E0F0", "#EBC9D9", "#D9C4F5", "vanity"),
}
for rid, (label, wall, floor, accent, motif) in ROOMS.items():
    add_asset(rid, "room_bg", (1008, 820), f"rooms/{rid}.png", key=False, prompt_id="R-" + rid,
              notes="Tidy Sort room background, empty tidy version (game items overlay live).",
              label=label, wall=wall, floor=floor, accent=accent, motif=motif)

# 3) Tidy items (unique art ids)
seen_art = {}
def art_meta_from_levels():
    for lv in TIDY:
        zmap = {zz["id"]: zz for zz in lv["config"]["zones"]}
        for item in lv["config"]["items"]:
            a = item["art"]
            if a in seen_art: continue
            zz = zmap[item["zone"]]
            seen_art[a] = {"label": item["label"], "zone_label": zz["label"], "color": zz["color"]}
    # aliases that only appear in pools / specials
    for extra, (label, zone_label, color) in {
        "item_trowel_yard": ("Trowel", "Tools", SKY), "item_gloves_yard": ("Gloves", "Tools", SKY),
        "item_bucket_yard": ("Bucket", "Cleaning", MINT), "item_banana_cafe": ("Banana", "Fruit Bowl", PEACH),
        "item_coffee_beans": ("Coffee Beans", "Coffee Bar", MINT),
    }.items():
        seen_art.setdefault(extra, {"label": label, "zone_label": zone_label, "color": color})
art_meta_from_levels()
for lv in DAILY_POOLS:
    zmap = {zz["id"]: zz for zz in lv["zones"]}
    for item in lv["items"]:
        if item["art"] not in seen_art:
            zz = zmap[item["zone"]]
            seen_art[item["art"]] = {"label": item["label"], "zone_label": zz["label"], "color": zz["color"]}
for art, m in sorted(seen_art.items()):
    add_asset(art, "item", (256, 256), f"items/{art}.png", prompt_id="IT-" + art,
              notes=f"Tidy Sort item: {m['label']} ({m['zone_label']}). Final: transparent PNG, 3/4 view, thick outline.",
              **m)

# 4) Sand blocks + reveals
SAND_BLOCKS = [
    ("sand_0", "Coral", "#FF8FA3", "circle"), ("sand_1", "Sky", "#7CC4F5", "drop"),
    ("sand_2", "Mint", "#7ED9BC", "leaf"), ("sand_3", "Butter", "#FFD15C", "star"),
    ("sand_4", "Lilac", "#B79BEB", "diamond"), ("sand_5", "Tangerine", "#FF9F68", "heart"),
]
for sid, name, color, sym in SAND_BLOCKS:
    add_asset(sid, "sand_block", (160, 160), f"sand/{sid}.png", prompt_id="SB-" + sid,
              notes="Coloured sand block tile. Final: rich sand grain texture inside the pastel block, white symbol, thick outline.",
              name=name, color=color, symbol=sym)
for rid, title, art, pal, kind, motif in [
    ("reveal_kairi", "Kairi's Sock Stash", "cat_kairi", "kairi", "gemini_derived", "cat"),
    ("reveal_yoongi", "Yoongi's Bubble Nap", "cat_yoongi", "yoongi", "gemini_derived", "cat"),
    ("reveal_flash", "Flash's Studio Party", "cat_flash", "flash", "gemini_derived", "cat"),
    ("reveal_gem", "Sparkle Gem", None, "gem", "placeholder", "gem"),
    ("reveal_cake", "Strawberry Cake", None, "cake", "placeholder", "cake"),
]:
    add_asset(rid, "reveal", (768, 768), f"reveals/{rid}.png", prompt_id="RV-" + rid,
              notes=("Compose from approved cat art on a pastel background." if kind == "gemini_derived" else "Hidden picture reveal: cute object illustration."),
              title=title, palette=pal, reveal_kind=motif, derived_from=art or "")

# 5) Clean swipe objects
add_asset("clean_helmet", "clean_object", (900, 900), "clean/clean_helmet.png", prompt_id="CL-01",
          notes="Clean base illustration: pastel bike helmet, 3/4 view, no dirt (dirt is procedural).", object="helmet", label="Helmet", pal="#B9DFFF")
add_asset("clean_bathroom", "clean_object", (900, 900), "clean/clean_bathroom.png", prompt_id="CL-02",
          notes="Clean base illustration: bubble bathtub with tap and bubbles, no dirt (dirt is procedural).", object="bathroom", label="Bathroom", pal="#FFD0B3")

# 6) Shelf items
for theme, arr in SHELF_META.items():
    for art, name, color, sym in arr:
        add_asset(art, "item", (256, 256), f"items/{art}.png", prompt_id="SH-" + art,
                  notes=f"Shelf Sort item: {name} ({theme}). Final: transparent PNG, thick outline.",
                  label=name, zone_label="Shelf Sort", color=color, symbol=sym, shelf=True)

# 7) Merge items + stages
for ch in MERGE[0]["config"]["chains"]:
    for i, tier in enumerate(ch["tiers"], 1):
        add_asset(tier["art"], "merge_item", (256, 256), f"merge/{tier['art']}.png", prompt_id="MG-" + tier["art"],
                  notes=f"Merge Room item: {tier['name']} ({ch['name']} tier {i}). Transparent PNG.",
                  label=tier["name"], chain=ch["id"], chain_name=ch["name"], tier=i, color=ch["color"])
for i, name in enumerate(MERGE[0]["config"]["stage_names"]):
    add_asset(f"merge_studio_{i}", "merge_stage", (960, 460), f"merge/merge_studio_{i}.png", prompt_id=f"MS-{i}",
              notes=f"Merge Room makeover preview stage {i}: {name}.", stage=i, label=name,
              colors=["#EFE7F7", "#F7E8D8", "#E3F4EA", "#F5E6FA"])

# 8) UI icons — shared placeholder/vector symbols
ICONS = [
    ("ui_hint", "hint", BUTTER), ("ui_undo", "undo", SKY), ("ui_restart", "restart", LILAC),
    ("ui_pause", "pause", PEACH), ("ui_play", "play", MINT), ("ui_settings", "settings", SKY),
    ("ui_home", "home", BUTTER), ("ui_back", "back", PEACH), ("ui_sound", "sound", MINT),
    ("ui_music", "music", LILAC), ("ui_haptics", "haptics", PEACH), ("ui_timer", "timer", SKY),
    ("ui_hand", "hand", BUTTER), ("ui_box", "box", ROSE), ("ui_star", "star", BUTTER),
    ("ui_star_empty", "star_empty", "#E7DFEA"), ("ui_lock", "lock", "#E7DFEA"), ("ui_check", "check", MINT),
    ("ui_paw", "paw", PEACH), ("ui_close", "close", ROSE), ("ui_info", "info", SKY),
    ("ui_mode_tidy", "mode_tidy", MINT), ("ui_mode_sand", "mode_sand", PEACH),
    ("ui_mode_shelf", "mode_shelf", BUTTER), ("ui_mode_clean", "mode_clean", SKY), ("ui_mode_merge", "mode_merge", LILAC),
]
for iid, icon, fill in ICONS:
    add_asset(iid, "icon", (128, 128), f"ui/{iid}.png", prompt_id="UI-" + icon,
              notes="UI icon placeholder (vector). Final: same name/size.", icon=icon, fill=fill)

# write manifest + data
manifest = {
    "version": 1, "milestone": 0, "generated_by": "tools/build_data.py",
    "generated_at": datetime.now(SGT).isoformat(timespec="seconds"),
    "gemini_status": "UNAVAILABLE_QUOTA — all key art uses vector_fallback until images are generated from assets/prompts.md",
    "how_to_swap": "Put final PNGs in assets/gemini/<same relative path>, then run: python3 tools/apply_assets.py",
    "counts": {},
    "entries": ENTRIES,
}
counts = {}
for e in ENTRIES.values():
    counts[e["kind"]] = counts.get(e["kind"], 0) + 1
manifest["counts"] = counts

os.makedirs(os.path.join(ROOT, "data"), exist_ok=True)
os.makedirs(os.path.join(ROOT, "assets"), exist_ok=True)
os.makedirs(os.path.join(ROOT, "docs", "design"), exist_ok=True)
with open(os.path.join(ROOT, "data", "levels.json"), "w") as f:
    json.dump(LEVELS_DOC, f, indent=1, ensure_ascii=False)
with open(os.path.join(ROOT, "assets", "asset_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1, ensure_ascii=False)

# markdown manifest
lines = ["# Asset Manifest — Milestone 0", "",
         f"Generated {manifest['generated_at']} by `tools/build_data.py`. Machine-readable copy: `assets/asset_manifest.json` (the game reads `active` from it).", "",
         "**Gemini status at build time:** quota exhausted (free-tier 0/day) for `google/gemini-3-pro-image`, unavailable billing for `opencode/gemini-nano-banana-3`. Per the brief, the build did not block: every key art slot has a hand-built vector fallback active at its placeholder path, and the exact Gemini prompts are saved in `assets/prompts.md`.", "",
         "## How to swap in Gemini art", "",
         "1. Generate each image with the prompt id from `assets/prompts.md` (contact sheet approval first for cats/logo).",
         "2. Crop/resize to the `size` below and save as PNG at the `assets/gemini/...` path (same relative path as the placeholder).",
         "3. Run `python3 tools/apply_assets.py` — it validates sizes, copies nothing if the file is already there, and flips `active` + `status` in the manifest.",
         "4. Re-export. No code or level-data changes needed.", "",
         f"Totals: " + ", ".join(f"**{v}** {k}" for k, v in sorted(counts.items())) + f" ({len(ENTRIES)} assets).", "",
         "## Entries", "",
         "| id | kind | key | size | status | active path | gemini target | prompt | notes |",
         "|---|---|---|---|---|---|---|---|---|"]
for e in ENTRIES.values():
    active = e["active"].replace("res://", "")
    target = e["gemini"].replace("res://", "")
    notes = e["notes"].replace("|", "/")
    lines.append(f"| `{e['id']}` | {e['kind']} | {'yes' if e['key_art'] else 'no'} | {e['size'][0]}×{e['size'][1]} | {e['status']} | `{active}` | `{target}` | {e['prompt_id'] or ''} | {notes} |")
with open(os.path.join(ROOT, "docs", "design", "ASSET_MANIFEST.md"), "w") as f:
    f.write("\n".join(lines) + "\n")

print("levels:", len(ALL), "chapters:", len(CHAPTERS), "assets:", len(ENTRIES), counts)
print("wrote data/levels.json, assets/asset_manifest.json, docs/design/ASSET_MANIFEST.md")
