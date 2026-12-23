#!/usr/bin/env python3
"""Build the v0.2 100-level story campaign ("The Adventures of a Street Cat") on top of the M0 data.

Run: python3 tools/build_campaign.py
Steps: regenerate M0 base via build_data.py -> apply_assets -> expand to 100 levels (10 chapters x 10),
add the new manifest slots (story art, 4 clean objects, 16 makeover stages, story icon), write
data/levels.json + assets/asset_manifest.json, then re-run apply_assets.
"""
from __future__ import annotations
import os, sys, json, copy, random, itertools, subprocess, datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SGT = datetime.timezone(datetime.timedelta(hours=8))

def run(script, *args):
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", script), *args], cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout[-1500:]); print(r.stderr[-1500:]); raise SystemExit(f"{script} failed")
    return r.stdout

# 1) rebuild clean M0 base + activate existing Gemini art
run("build_data.py")
run("apply_assets.py")
base_levels = json.load(open(os.path.join(ROOT, "data", "levels.json")))
man = json.load(open(os.path.join(ROOT, "assets", "asset_manifest.json")))
legacy = {lv["id"]: lv for lv in base_levels["levels"]}
legacy_daily = base_levels["daily_pools"]

# ---------------------------------------------------------------- story chapters
CHAPTERS = [
    ("The Back-Alley Trio", "Three street cats, one cardboard box.", "#FFD45C", "#D98A2B", "ui_mode_sand", "#FFF1CF"),
    ("A Window Full of Warmth", "A golden light and a kind pair of hands.", "#FFD0B3", "#E58C5A", "ui_mode_tidy", "#FFF0E5"),
    ("The Kitchen Heist", "Flash meets a cereal box. Chaos follows.", "#A9E5D1", "#3E9C8B", "ui_mode_shelf", "#E9F8F1"),
    ("Bedroom Whiskers", "Yoongi tries every cushion in the house.", "#D9C4F5", "#8B6BB1", "ui_mode_sand", "#F2EAFC"),
    ("Rain on the Roof", "A storm, a storeroom and three dry blankets.", "#B9DFFF", "#5A9ED6", "ui_mode_clean", "#EAF4FF"),
    ("Café Crumbs", "The trio becomes the talk of the café.", "#FFB7C5", "#E06A85", "ui_mode_merge", "#FFF0F3"),
    ("The Little Garden", "Muddy paws, new sprouts, fresh starts.", "#B9F0DA", "#3E9C8B", "ui_mode_shelf", "#E9F8F1"),
    ("A Door Left Open", "Nobody says stay. Nobody leaves.", "#FFD9A0", "#D98A2B", "ui_mode_tidy", "#FFF4DE"),
    ("The Night Before Home", "One last mess before the big day.", "#D4BEFF", "#7455B8", "ui_mode_sand", "#F3EDFC"),
    ("Forever Home", "Three bowls, three beds, one family.", "#FFC4CF", "#C94F6D", "ui_mode_merge", "#FFF0F3"),
]
CHAPTERS_DOC = []
for i, (name, sub, color, accent, icon, bg) in enumerate(CHAPTERS):
    CHAPTERS_DOC.append({
        "id": f"ch{i+1:02d}", "index": i + 1, "name": name, "subtitle": sub, "color": color, "accent": accent,
        "icon": icon, "bg": bg, "story_art": f"story_ch{i}",
    })

# ---------------------------------------------------------------- helpers
def clone(lv):
    return copy.deepcopy(lv)

def set_time(lv, par, limit):
    lv["par_time"] = int(par); lv["time_limit"] = int(limit)
    return lv

def tidy_times(n):
    limit = 34 if n <= 6 else 44 if n <= 9 else 46 if n <= 10 else 55 if n <= 12 else 60 if n <= 14 else 68 if n <= 16 else 74 if n <= 18 else 82 if n <= 20 else 98 if n <= 24 else 116
    return int(round(limit * 0.72)), limit

# ---------------------------------------------------------------- Tidy packs from legacy configs
def build_pack(ids, name, bg=None):
    zones, items, seen_z = [], [], set()
    bg_id = bg
    for lid in ids:
        cfg = legacy[lid]["config"]
        bg_id = bg_id or cfg["bg"]
        for z in cfg["zones"]:
            if z["id"] not in seen_z:
                seen_z.add(z["id"]); zones.append(copy.deepcopy(z))
        items.extend(copy.deepcopy(cfg["items"]))
    return {"label": name, "bg": bg_id, "theme": legacy[ids[0]]["config"].get("theme", "kitchen"), "zones": zones, "items": items}

PACKS = {
    "kitchen": build_pack(["tidy_kitchen_1", "tidy_kitchen_2"], "Kitchen"),
    "bedroom": build_pack(["tidy_bedroom_1"], "Bedroom"),
    "wardrobe": build_pack(["tidy_wardrobe_1"], "Wardrobe"),
    "desk": build_pack(["tidy_desk_1"], "Study Desk"),
    "bathroom": build_pack(["tidy_bathroom_1"], "Bathroom"),
    "storeroom": build_pack(["tidy_storeroom_1"], "Storeroom"),
    "yard": build_pack(["tidy_yard_1"], "Service Yard"),
    "cafe": build_pack(["tidy_cafe_1"], "Café"),
    "vanity": build_pack(["tidy_vanity_1"], "Vanity"),
    "toyroom": build_pack(["tidy_bedroom_1"], "Toy Room"),
}

def pick_zones(pack, count):
    zones = pack["zones"]
    if count <= 8:
        want = 3
    elif count <= 20:
        want = min(4, len(zones))
    else:
        want = min(4, len(zones))
    return zones[:max(3, want)]

def make_tidy(pack_key, n, seed, title, coach):
    pack = PACKS[pack_key]
    rng = random.Random(seed)
    zones = pick_zones(pack, n)
    zids = [z["id"] for z in zones]
    # even split across zones
    base = n // len(zones); extra = n % len(zones)
    items = []
    for i, z in enumerate(zones):
        cnt = base + (1 if i < extra else 0)
        pool = [it for it in pack["items"] if it["zone"] == z["id"]]
        if not pool:
            pool = pack["items"]
        for k in range(cnt):
            src = pool[k % len(pool)]
            items.append({"art": src["art"], "label": src["label"], "zone": z["id"]})
    rng.shuffle(items)
    par, limit = tidy_times(n)
    return {
        "id": "", "mode": "tidy", "mode_name": "Tidy Sort", "title": title,
        "room": pack["label"], "par_time": par, "time_limit": limit, "coach": coach,
        "config": {"bg": pack["bg"], "theme": pack["theme"], "zones": copy.deepcopy(zones), "items": items},
    }

PACK_ORDER = ["kitchen", "bedroom", "wardrobe", "desk", "bathroom", "storeroom", "yard", "cafe", "vanity", "toyroom"]
PACK_TITLES = {"kitchen": "Kitchen", "bedroom": "Bedroom", "wardrobe": "Wardrobe", "desk": "Study Desk", "bathroom": "Bathroom",
               "storeroom": "Storeroom", "yard": "Service Yard", "cafe": "Café", "vanity": "Vanity", "toyroom": "Toy Room"}
COUNTS_A = {"kitchen": 10, "bedroom": 12, "wardrobe": 8, "desk": 10, "bathroom": 12, "storeroom": 10, "yard": 14, "cafe": 12, "vanity": 10, "toyroom": 12}
COUNTS_B = {"kitchen": 16, "bedroom": 18, "wardrobe": 16, "desk": 14, "bathroom": 18, "storeroom": 16, "yard": 20, "cafe": 16, "vanity": 18, "toyroom": 16}
COUNTS_C = {"kitchen": 24, "bedroom": 28, "wardrobe": 30, "desk": 26, "bathroom": 30, "storeroom": 24, "yard": 28, "cafe": 30, "vanity": 24, "toyroom": 26}
COACH_TIDY = ["Drag each thing to its matching home.", "A bigger mess, the same simple rule: one thing at a time.", "Deep breaths. Find each thing's home."]
tidy_new = []
for tier, (counts, suffix) in enumerate([(COUNTS_A, "Sort Sprint"), (COUNTS_B, "Big Tidy"), (COUNTS_C, "Mega Mess")]):
    for k, pk in enumerate(PACK_ORDER):
        lv = make_tidy(pk, counts[pk], 500 + tier * 100 + k, f"{PACK_TITLES[pk]} {suffix}", COACH_TIDY[tier])
        tidy_new.append(lv)
# tidy_new ordered A(0-9), B(10-19), C(20-29)

# ---------------------------------------------------------------- Shelf solver + generator
SHELF_META = {
    "food": [("shelf_cupcake", "Cupcake", "#FFB7C5", "cupcake"), ("shelf_donut", "Donut", "#FFD0B3", "donut"),
             ("shelf_cookie", "Cookie", "#FFE39A", "cookie"), ("shelf_macaron", "Macaron", "#D9C4F5", "macaron")],
    "books": [("shelf_book_story", "Story", "#FFB7C5", "book"), ("shelf_book_mystery", "Mystery", "#B9DFFF", "book"),
              ("shelf_book_art", "Art", "#A9E5D1", "book"), ("shelf_book_travel", "Travel", "#FFE39A", "book")],
    "cosmetics": [("shelf_lipstick", "Lipstick", "#FF8FA3", "lipstick"), ("shelf_perfume", "Perfume", "#B9DFFF", "bottle"),
                  ("shelf_compact", "Powder", "#A9E5D1", "compact"), ("shelf_nailpolish", "Polish", "#D9C4F5", "polish")],
}
SHELF_COACH = {"food": "Tap two goodies to swap them. Line up 3!", "books": "Swap any two books. Three in a row tidy away!", "cosmetics": "Lipsticks, perfume, powder, polish — match 3!"}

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
        for r in range(R): g[r][c] = -1
        for i, v in enumerate(vals): g[R - len(vals) + i][c] = v
    return g

def resolve(grid, R, C):
    g = [row[:] for row in grid]; total = 0; casc = 0
    while True:
        m = find_matches(g, R, C)
        if not m: break
        for r, c in m: g[r][c] = -1
        total += len(m); casc += 1
        g = gravity(g, R, C)
    return g, total, casc

def all_swaps(g, R, C):
    cells = [(r, c) for r in range(R) for c in range(C) if g[r][c] >= 0]
    for a, b in itertools.combinations(cells, 2):
        if g[a[0]][a[1]] == g[b[0]][b[1]]: continue
        ng = [row[:] for row in g]
        ng[a[0]][a[1]], ng[b[0]][b[1]] = ng[b[0]][b[1]], ng[a[0]][a[1]]
        if not find_matches(ng, R, C): continue
        res, gain, casc = resolve(ng, R, C)
        yield (a, b, gain, casc, tuple(tuple(row) for row in res))

def can_reach(start, R, C, target, max_nodes=120000):
    start = tuple(tuple(row) for row in start)
    best = {start: 0}; nodes = [0]
    sys.setrecursionlimit(10000)
    def dfs(state, cleared):
        nodes[0] += 1
        if cleared >= target: return True
        if nodes[0] > max_nodes: return False
        rem = sum(1 for row in state for v in row if v >= 0)
        if cleared + rem < target: return False
        gl = [list(row) for row in state]
        moves = []; seen = set()
        for a, b, gain, casc, res in all_swaps(gl, R, C):
            if res in seen: continue
            seen.add(res); moves.append((gain, casc, res))
        moves.sort(key=lambda x: (-x[0], -x[1]))
        for gain, casc, res in moves:
            nc = cleared + gain
            if best.get(res, -1) >= nc: continue
            best[res] = nc
            if dfs(res, nc): return True
        return False
    return dfs(start, 0)

def gen_shelf_board(seed, R, C, types, target):
    rng = random.Random(seed)
    for attempt in range(600):
        g = [[rng.randrange(types) for _ in range(C)] for _ in range(R)]
        if find_matches(g, R, C): continue
        if not any(True for _ in all_swaps(g, R, C)): continue
        if can_reach(g, R, C, target, max_nodes=90000):
            return g, attempt
    raise RuntimeError(f"shelf board failed seed={seed} {R}x{C} t={types} target={target}")

SHELF_TITLES = ["Snack Stack", "Sweet Shop Sort", "Cupcake Row", "Story Time Sort", "Novel Ideas", "Page Turner", "Bookworm Bounce",
                "Glow-Up Row", "Lipstick Lineup", "Perfume Parade", "Makeup Match", "Shelf Showdown", "Cosy Collection",
                "Sweet & Neat", "Paperback Parade", "Glamour Grid", "Shelf Sparkle"]
# theme must match the title above it (checked by the smoke suite)
SHELF_SPECS = [
    (4, 4, 3, 9, "food"), (4, 4, 3, 9, "food"), (4, 4, 3, 9, "food"),
    (4, 5, 4, 12, "books"), (4, 5, 4, 12, "books"), (4, 5, 4, 12, "books"), (4, 5, 4, 12, "books"), (4, 5, 4, 12, "cosmetics"),
    (5, 4, 4, 12, "cosmetics"), (5, 4, 4, 12, "cosmetics"), (5, 4, 4, 12, "cosmetics"), (5, 4, 4, 12, "cosmetics"),
    (5, 5, 4, 15, "food"), (5, 5, 4, 15, "food"), (5, 5, 4, 15, "books"), (5, 5, 4, 15, "cosmetics"), (5, 5, 4, 15, "books"),
]
shelf_new = []
for i, (R, C, types, target, theme) in enumerate(SHELF_SPECS):
    g, attempts = gen_shelf_board(230 + i * 17, R, C, types, target)
    par, limit = round((50 + i * 0.9) * 0.72), int(round(50 + i * 0.9))
    shelf_new.append({
        "id": f"shelf_new_{i+1:02d}", "mode": "shelf", "mode_name": "Shelf Sort", "title": SHELF_TITLES[i],
        "room": {"food": "Kitchen", "books": "Study & Entry", "cosmetics": "Vanity"}[theme],
        "par_time": par, "time_limit": limit, "coach": SHELF_COACH[theme],
        "config": {"rows": R, "cols": C, "theme": theme, "shelf_name": SHELF_TITLES[i], "target_clear": target,
                   "seed": 230 + i * 17, "types": [{"art": a, "name": n, "color": col, "symbol": sym} for a, n, col, sym in SHELF_META[theme]],
                   "grid": ["".join(str(v) for v in row) for row in g], "verified_solution_nodes": 0},
    })
    print(f"  [shelf_new {i+1:02d}] {R}x{C} t={types} target={target} attempt={attempts}")

# ---------------------------------------------------------------- Sand generator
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

def gen_sand_v2(seed, cols, rows, colors):
    rng = random.Random(seed); best = None
    for attempt in range(4000):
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
        if best is None or score > best[0]: best = (score, g)
        if score >= 7: break
    return best[1]

SAND_TITLES = ["Alley Dust", "Box Spring Dig", "Puddle Sand", "Window Box Dig", "Kitchen Crumb Dig", "Cereal Dust",
               "Cushion Crumbs", "Under-Bed Sand", "Pillow Drift", "Sock Sand", "Dry Blanket Dig", "Storeroom Sandfall",
               "Crate Crumbs", "Café Sugar Sand", "Pastry Dust", "Garden Sandbox", "Mud Pie Dig", "Sprout Sand",
               "Doorstep Sand", "Homecoming Dig"]
SAND_PARAMS = []
# 20 levels = 5 bands x 4: (cols, rows, colors, limit base)
BANDS = [(6, 7, 3, 46), (6, 8, 3, 52), (7, 8, 4, 60), (7, 9, 4, 68), (7, 9, 4, 68), (7, 9, 4, 68), (7, 9, 4, 68),
         (8, 9, 5, 80), (8, 9, 5, 80), (8, 9, 5, 80), (8, 9, 5, 80), (8, 10, 5, 88), (8, 10, 5, 88), (8, 10, 5, 88),
         (8, 10, 5, 88), (9, 10, 5, 100), (9, 10, 5, 100), (9, 10, 6, 108), (9, 10, 6, 108), (9, 10, 6, 108)]
REVEALS = ["reveal_kairi", "reveal_yoongi", "reveal_flash", "reveal_gem", "reveal_cake"]
SAND_BGS = ["#FFE9B8", "#FFF1D6", "#D3EAFF", "#E6F1FF", "#FFE0C7", "#FFE8D2", "#F3E8FF", "#FFE0C7", "#FFD7DE", "#FFE6EA"]
sand_new = []
for i, (cols, rows, colors, lim) in enumerate(SAND_PARAMS if SAND_PARAMS else BANDS):
    g = gen_sand_v2(3300 + i * 29, cols, rows, colors)
    gs = [len(c) for _, c in groups_of(g, cols, rows) if len(c) >= 3]
    limit = lim + (i % 4) * 2
    par = int(round(limit * 0.72))
    sand_new.append({
        "id": f"sand_new_{i+1:02d}", "mode": "sand", "mode_name": "Sand Block", "title": SAND_TITLES[i],
        "room": "Sand Pit", "par_time": par, "time_limit": limit,
        "coach": "Tap 3+ touching blocks of the same colour to dig." if i % 2 == 0 else "Bigger sand piles! Look for the biggest groups first.",
        "config": {"cols": cols, "rows": rows, "colors": colors, "reveal": REVEALS[i % len(REVEALS)],
                   "grid": ["".join(str(v) for v in row) for row in g], "bg": SAND_BGS[i % len(SAND_BGS)]},
    })
    print(f"  [sand_new {i+1:02d}] {cols}x{rows} c={colors} groups={len(gs)} max={max(gs) if gs else 0}")

# ---------------------------------------------------------------- Clean new levels
CLEAN_NEW_SPECS = [
    ("clean_bike", "Bike Bell Shine", "Bike", 46, 33, 401, 36, ["mud", "mud", "dust", "leaf"], "#D3EAFF"),
    ("clean_boots", "Boot Buddy Scrub", "Boots", 50, 36, 412, 38, ["mud", "mud", "mud", "leaf"], "#FFE0C7"),
    ("clean_window", "Window Wonder", "Window", 48, 35, 423, 36, ["dust", "dust", "soap", "leaf"], "#FFF1D6"),
    ("clean_sink", "Sink Sparkle", "Sink", 50, 36, 434, 40, ["soap", "soap", "dust", "mud"], "#E6F1FA"),
    ("clean_helmet", "Bike Helmet Scrub", "Helmet", 50, 36, 445, 38, ["mud", "mud", "dust", "leaf"], "#D9F2C8"),
    ("clean_bathroom", "Bubble Bath Blitz", "Bathroom", 52, 38, 456, 42, ["soap", "soap", "mud", "dust"], "#FFE6EA"),
    ("clean_bike", "Muddy Trail Tidy", "Bike", 52, 38, 467, 40, ["mud", "mud", "mud", "leaf"], "#FFE9B8"),
    ("clean_boots", "Puddle Pups", "Boots", 54, 39, 478, 40, ["mud", "mud", "soap", "leaf"], "#EAF4FF"),
]
clean_new = []
for i, (art, title, obj_name, limit, par, seed, blobs, kinds, bg) in enumerate(CLEAN_NEW_SPECS):
    clean_new.append({
        "id": f"clean_new_{i+1:02d}", "mode": "clean", "mode_name": "Clean Swipe", "title": title, "room": "Clean Corner",
        "par_time": par, "time_limit": limit,
        "coach": "Rub the dirt away with your finger. Foam is a good sign!" if i % 2 == 0 else "Scrub every speck until it sparkles. Watch the clock!",
        "config": {"object_art": art, "object_name": obj_name, "blob_count": blobs, "seed": seed,
                   "target": 0.95, "bg": bg, "blob_kinds": kinds, "rect": [0.22, 0.26, 0.56, 0.48]},
    })

# ---------------------------------------------------------------- Merge new chapters
MERGE_CHAINS = copy.deepcopy(legacy["merge_studio_1"]["config"]["chains"])
MERGE_GOALS = copy.deepcopy(legacy["merge_studio_1"]["config"]["goals"])
MERGE_BOX = ["lamp", "plant", "cushion", "plant", "lamp", "cushion", "lamp", "plant", "cushion", "cushion", "lamp", "plant"]
MERGE_NEW_SPECS = [
    ("kitchen", "Kitchen Nook", "merge_kitchen_1", 4, 86, 124, ["Empty Nook", "Warm Shelf", "Plant & Pots", "Kitchen Nook"]),
    ("bedroom", "Bedroom Snug", "merge_bedroom_1", 6, 88, 128, ["Bare Corner", "Soft Rug", "Story Lamp", "Bedroom Snug"]),
    ("garden", "Garden Corner", "merge_garden_1", 8, 94, 134, ["Empty Patio", "Potting Bench", "Green Arch", "Garden Corner"]),
    ("home", "Forever Home", "merge_home_1", 10, 104, 146, ["Empty Living Room", "First Cushion", "Lamp & Leaves", "Forever Home"]),
]
merge_new = []
for i, (prefix, title, mid, chnum, par, limit, names) in enumerate(MERGE_NEW_SPECS):
    merge_new.append({
        "id": mid, "mode": "merge", "mode_name": "Merge Room", "title": title, "room": title,
        "par_time": par, "time_limit": limit, "coach": "Tap the Goodie Box, then merge two matching things to level them up!",
        "config": {
            "cols": 5, "rows": 4, "chapter_name": f"Makeover · {title}",
            "stages": [f"merge_{prefix}_{k}" for k in range(4)], "stage_names": names,
            "chains": copy.deepcopy(MERGE_CHAINS), "goals": copy.deepcopy(MERGE_GOALS),
            "start_items": [{"cell": 5, "chain": "lamp", "tier": 1}, {"cell": 8, "chain": "plant", "tier": 1},
                            {"cell": 11, "chain": "cushion", "tier": 1}, {"cell": 14, "chain": "lamp", "tier": 1}],
            "box_cycle": MERGE_BOX[0:12],
        },
    })

# ---------------------------------------------------------------- assemble 100 levels, chapter by chapter
def leg(lid):
    return clone(legacy[lid])

def new_at(lst, i):
    lv = copy.deepcopy(lst[i]); lv["id"] = lv["id"]; return lv

plan = []
# ch1 (odd style: 4 Tidy, 2 Shelf, 3 Sand, 1 Clean)
plan.append([leg("tidy_kitchen_1"), leg("tidy_kitchen_2"), leg("tidy_bedroom_1"), leg("tidy_wardrobe_1"), leg("shelf_1"), leg("shelf_2"), leg("sand_1"), leg("sand_2"), leg("sand_3"), leg("clean_helmet")])
# ch2 (even style: 4 Tidy, 2 Shelf, 2 Sand, 1 Clean, 1 Merge)
o2 = copy.deepcopy(shelf_new[0]); o2["id"] = "shelf_c02_2"; o2["title"] = "Pantry Shuffle II"
plan.append([leg("tidy_desk_1"), leg("tidy_bathroom_1"), leg("tidy_storeroom_1"), leg("tidy_yard_1"), leg("shelf_3"), o2, leg("sand_4"), leg("sand_5"), leg("clean_bathroom"), leg("merge_studio_1")])
# ch3..ch10 consume new pools
ti = [0]; si = [1]; sdi = [0]; ci = [0]; mi = [0]
def take_new_tidy(n, legacy_first=None):
    out = []
    if legacy_first:
        out.extend([leg(x) for x in legacy_first])
    while len(out) < n:
        out.append(copy.deepcopy(tidy_new[ti[0]])); ti[0] += 1
    return out[:n]
def take_shelf(n):
    out = []
    while len(out) < n:
        out.append(copy.deepcopy(shelf_new[si[0]])); si[0] += 1
    return out
def take_sand(n):
    out = []
    while len(out) < n:
        out.append(copy.deepcopy(sand_new[sdi[0]])); sdi[0] += 1
    return out
def take_clean():
    lv = copy.deepcopy(clean_new[ci[0]]); ci[0] += 1; return lv
def take_merge():
    lv = copy.deepcopy(merge_new[mi[0]]); mi[0] += 1; return lv

plan.append(take_new_tidy(4, ["tidy_cafe_1", "tidy_vanity_1"]) + take_shelf(2) + take_sand(3) + [take_clean()])       # ch3
plan.append(take_new_tidy(4) + take_shelf(2) + take_sand(2) + [take_clean(), take_merge()])                         # ch4
plan.append(take_new_tidy(4) + take_shelf(2) + take_sand(3) + [take_clean()])                                      # ch5
plan.append(take_new_tidy(4) + take_shelf(2) + take_sand(2) + [take_clean(), take_merge()])                         # ch6
plan.append(take_new_tidy(4) + take_shelf(2) + take_sand(3) + [take_clean()])                                      # ch7
plan.append(take_new_tidy(4) + take_shelf(2) + take_sand(2) + [take_clean(), take_merge()])                         # ch8
plan.append(take_new_tidy(4) + take_shelf(2) + take_sand(3) + [take_clean()])                                      # ch9
plan.append(take_new_tidy(4) + take_shelf(2) + take_sand(2) + [take_clean(), take_merge()])                         # ch10

ALL = []
for ch_i, ch_levels in enumerate(plan):
    assert len(ch_levels) == 10, (ch_i, len(ch_levels))
    for k, lv in enumerate(ch_levels):
        lv = copy.deepcopy(lv)
        lv["id"] = f"ch{ch_i+1:02d}_l{k+1:02d}_" + str(lv["id"]) if not str(lv["id"]).startswith(("tidy_", "shelf_", "sand_", "clean_", "merge_")) else lv["id"]
        # keep stable legacy ids, give new ones readable ids
        if lv["id"].startswith("shelf_new_"):
            lv["id"] = lv["id"].replace("shelf_new_", "shelf_")
        elif lv["id"].startswith("sand_new_"):
            lv["id"] = lv["id"].replace("sand_new_", "sand_")
        elif lv["id"].startswith("clean_new_"):
            lv["id"] = lv["id"].replace("clean_new_", "clean_")
        elif lv["id"].startswith("shelf_c02_2"):
            lv["id"] = "shelf_c02_2"
        # generated new tidy ids: temporarily held title string in id field -> rebuild properly
        if lv["mode"] == "tidy" and not lv["id"].startswith("tidy_"):
            lv["id"] = f"tidy_c{ch_i+1:02d}_{k+1:02d}"
        lv["chapter"] = f"ch{ch_i+1:02d}"
        lv["index"] = len(ALL) + 1
        lv["story_page"] = lv["index"]
        ALL.append(lv)

assert len(ALL) == 100, len(ALL)
# unique ids check
ids = [lv["id"] for lv in ALL]
assert len(set(ids)) == 100, [x for x in set(ids) if ids.count(x) > 1]
counts = {}
for lv in ALL:
    counts[lv["mode"]] = counts.get(lv["mode"], 0) + 1
assert counts == {"tidy": 40, "shelf": 20, "sand": 25, "clean": 10, "merge": 5}, counts
for i, lv in enumerate(ALL):
    lv["next"] = ALL[i + 1]["id"] if i + 1 < len(ALL) else ""
    lv["unlock_prev"] = ALL[i - 1]["id"] if i > 0 else ""

# chapter list with level ids
for ci, ch in enumerate(CHAPTERS_DOC):
    ch["level_ids"] = [lv["id"] for lv in ALL if lv["chapter"] == ch["id"]]

LEVELS_DOC = {
    "version": 3, "milestone": 1, "title": "Cat Chaos Cleanup",
    "story_title": "The Adventures of a Street Cat",
    "generated_at": datetime.datetime.now(SGT).isoformat(timespec="seconds"),
    "chapters": CHAPTERS_DOC, "levels": ALL, "daily_pools": legacy_daily,
    "star_rules": {"fail": "timer reaches zero before the level is finished", "base": 1, "no_hint_bonus": 1,
                   "speed_bonus": "finish within par_time", "three_stars": "no hints AND finish within par_time",
                   "pause": "the countdown keeps running under the pause menu; backgrounding the app pauses it"},
    "story_rules": {"per_puzzle_reward": "first clear unlocks one story page + one collectible (saved locally)",
                    "title": "The Adventures of a Street Cat", "pages": 100, "chapters": 10},
    "milestone_content": {"tidy": 40, "sand": 25, "shelf": 20, "clean": 10, "merge_chapters": 5, "total_levels": 100},
}
with open(os.path.join(ROOT, "data", "levels.json"), "w") as f:
    json.dump(LEVELS_DOC, f, indent=1, ensure_ascii=False)

# ---------------------------------------------------------------- manifest additions (preserve existing entries/status)
out_man = man
T = datetime.datetime.now(SGT).isoformat(timespec="seconds")
out_man["generated_at"] = T
out_man["version"] = 2
E = out_man["entries"]
def P(rel): return "res://assets/placeholders/" + rel
def G(rel): return "res://assets/gemini/" + rel
def add(aid, kind, size, rel, prompt_id, notes, **meta):
    if aid in E: return
    E[aid] = {"id": aid, "kind": kind, "size": list(size), "key_art": False, "status": "placeholder",
              "active": P(rel), "placeholder": P(rel), "gemini": G(rel), "prompt_id": prompt_id, "notes": notes, "meta": meta}

add("ui_story", "icon", (128, 128), "ui/ui_story.png", "UI-story", "Open book icon for the Story Book buttons.", icon="story", fill="#FFD45C")
for cid, label, pal, prompt in [("clean_bike", "Bike", "#C7E7FF", "CL-03"), ("clean_boots", "Boots", "#FFE0C7", "CL-04"),
                                ("clean_window", "Window", "#FFF1D6", "CL-05"), ("clean_sink", "Sink", "#E6F1FA", "CL-06")]:
    add(cid, "clean_object", (900, 900), f"clean/{cid}.png", prompt,
        f"Clean base illustration: pastel {label.lower()}, 3/4 view, no dirt (dirt is procedural).", object=label.lower(), label=label, pal=pal)
for prefix, title, names in [("kitchen", "Kitchen Nook", ["Empty Nook", "Warm Shelf", "Plant & Pots", "Kitchen Nook"]),
                             ("bedroom", "Bedroom Snug", ["Bare Corner", "Soft Rug", "Story Lamp", "Bedroom Snug"]),
                             ("garden", "Garden Corner", ["Empty Patio", "Potting Bench", "Green Arch", "Garden Corner"]),
                             ("home", "Forever Home", ["Empty Living Room", "First Cushion", "Lamp & Leaves", "Forever Home"])]:
    for k, nm in enumerate(names):
        add(f"merge_{prefix}_{k}", "merge_stage", (960, 460), f"merge/merge_{prefix}_{k}.png", f"MS-{prefix}-{k}",
            f"Makeover preview {title} stage {k}: {nm}.", stage=k, label=nm, prefix=prefix)
for ci, ch in enumerate(CHAPTERS_DOC):
    add(f"story_ch{ci}", "story_art", (960, 540), f"story/story_ch{ci}.png", f"ST-{ci}",
        f"Story illustration, chapter {ci+1}: {ch['name']}. Hi-bit pixel art, 16:9.", chapter=ci, title=ch["name"], subtitle=ch["subtitle"])
add("story_cover", "story_art", (1200, 600), "story/story_cover.png", "ST-cover",
    "Story Book title art: 'The Adventures of a Street Cat' with the three cats.", cover=True, title="The Adventures of a Street Cat")

cc = {}
for e in out_man["entries"].values():
    cc[e["kind"]] = cc.get(e["kind"], 0) + 1
out_man["counts"] = cc
out_man["story_title"] = "The Adventures of a Street Cat"
with open(os.path.join(ROOT, "assets", "asset_manifest.json"), "w") as f:
    json.dump(out_man, f, indent=1, ensure_ascii=False)

print("campaign levels:", len(ALL), "modes:", counts, "chapters:", len(CHAPTERS_DOC))
print("new manifest entries added:", len([k for k in E if k in ("ui_story", "story_cover") or k.startswith(("story_ch", "merge_kitchen", "merge_bedroom", "merge_garden", "merge_home", "clean_bike", "clean_boots", "clean_window", "clean_sink"))]))
# re-run apply_assets so any Gemini files are active and docs markdown is refreshed
print(run("apply_assets.py"))
