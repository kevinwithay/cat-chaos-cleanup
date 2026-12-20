#!/usr/bin/env python3
"""Build assets/prompts.md from the manifest + the exact prompts used for the Gemini-web key art."""
import json, collections, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
man = json.load(open(os.path.join(ROOT, "assets", "asset_manifest.json")))["entries"]

ACTUAL = [
 ("P01 — Kairi hero sprite",
  "Gemini web (gemini.google.com, Kevyn’s Chrome) chat “Kairi Pixel Sprite”, model shown: Hydrogen, 20 Dec 2026; downloaded from Gemini to Downloads then copied to raw + processed.",
  "Create one image: hi-bit 16-bit pixel art character sprite of KAIRI, a chubby blonde British Shorthair cat, cream-gold fur, very round head, chubby cheeks, small round ears, big warm copper-amber eyes, tiny pink nose, coral-pink collar with gold star tag. She sits upright, one paw raised holding a golden feather duster, tail curled around her paws, happy closed-mouth smile. Crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console RPG sprite style, clean readable silhouette. Single cat only, centered, isolated on a solid flat pale cream background. No text, no watermark, no border, no extra cats, no smooth vector, no 3D render.",
  "assets/gemini/raw/cat_kairi_raw.jpg → assets/gemini/cat_kairi.png (768×768 RGBA, background removed, pixel shadow added)"),
 ("P02 — Flash hero sprite",
  "Same Gemini chat (follow-up keeps Kairi as the style reference), 20 Dec 2026.",
  "Now the same series, same style and format: hi-bit 16-bit pixel art character sprite of FLASH, a chaotic black tortoiseshell cat. Charcoal-black fur with bright orange and cream tortoiseshell patches on the face, ears, chest and fluffy tail; bright lime-gold eyes; mouth wide open in a loud happy meow; teal collar with a little silver bell. Dynamic pounce pose: batting a coral-pink ball of yarn with one paw, tail up and fluffy, full of mischief. Crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console RPG sprite style, clean readable silhouette. Single cat only, centered, isolated on a solid flat pale cream background. No text, no watermark, no border, no extra cats, no smooth vector, no 3D render.",
  "assets/gemini/raw/cat_flash_raw.jpg → assets/gemini/cat_flash.png (768×768 RGBA)"),
 ("P03 — Yoongi hero sprite",
  "Same Gemini chat, 20 Dec 2026.",
  "Now the third cat, same series, same style and format: hi-bit 16-bit pixel art character sprite of YOONGI, a calm grey tortoiseshell cat. Soft blue-grey fur with cream and pale peach tortoiseshell patches on the face and chest; sleepy half-lidded lavender eyes; tiny pink nose; gentle little smile; lilac collar with a small crescent-moon tag. Cosy pose: sitting curled around a plump mint-green cushion with a button centre, hugging it, tail wrapped around, one eye half open, content and sleepy. Crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console RPG sprite style, clean readable silhouette. Single cat only, centered, isolated on a solid flat pale cream background. No text, no watermark, no border, no extra cats, no smooth vector, no 3D render.",
  "assets/gemini/raw/cat_yoongi_raw.jpg → assets/gemini/cat_yoongi.png (768×768 RGBA)"),
 ("P04 — Celebration illustration",
  "Same Gemini chat with all three cats as context, 20 Dec 2026.",
  "Now create one landscape 3:2 hi-bit 16-bit pixel art celebration illustration starring the same three cats from this chat, in the same style. Kairi the blonde British Shorthair with coral collar is on the left holding her golden feather duster; Flash the black tortoiseshell with teal collar is in the middle pouncing with a coral yarn ball; Yoongi the grey tortoiseshell with lilac collar sits on the right hugging a mint cushion. They celebrate in a clean, sparkling, tidy cosy living room with a mint sofa, a tidy shelf, big bright window, a round rug, bunting, pixel confetti and gold stars. Warm cream walls, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outlines, crisp visible pixels. The big pixel word \"Hooray!\" in gold with dark outline sits at the top centre. No other text, no watermark, no borders.",
  "assets/gemini/raw/art_celebration_raw.jpg → assets/gemini/art_celebration.png (960×640, stepped pixel corners)"),
 ("P05 — Logo wordmark",
  "Gemini web, new chat “Cat Chaos Cleanup”, 20 Dec 2026.",
  "Create one image: hi-bit 16-bit pixel art game logo wordmark for a cosy tidy-up game, exact text spelled perfectly: \"Cat Chaos\" on the top line and \"Cleanup\" on the bottom line, a two-line stacked lockup. Big chunky playful pixel letters in alternating coral pink, lamp gold, mint green, sky blue and lilac, each with a thick stepped deep-plum outline, cream sticker highlight border and a small hard pixel drop shadow. Cute pixel cat ears peek over the first C of Cat, a small gold pixel paw print at the top right, a few pixel star sparkles in the margins and a tiny golden feather duster at the bottom right corner. Flat pale cream background. Crisp visible pixels, 16-bit console title screen style, super legible. No other text, no watermark, no mockup, no phone frame.",
  "assets/gemini/raw/logo_title_raw.jpg → assets/gemini/logo_title.png (1200×600 RGBA cutout)"),
 ("P06 — Hero living room (menu)",
  "Gemini web, new chat “Cozy Pixel Living Room”, 20 Dec 2026.",
  "Create one landscape 3:2 hi-bit 16-bit pixel art background illustration: a cosy slightly messy living room interior for a tidy-up game, no cats and no people. Big sunny window with curtains, a squishy mint-green sofa with mismatched coral and gold cushions, a low wooden coffee table with a tipped mug and scattered books, a wooden bookshelf with colourful books, two potted plants, a round patterned rug, and playful mess: a floor cushion, a tipped yarn basket with yarn balls rolling out, fallen books, a toy mouse and a few paw prints on the wall. Warm cream walls with pixel dithering, wooden floor, rich 32-colour retro palette, 3-tone shading, stepped deep-plum outlines, crisp visible pixels, 16-bit console RPG interior style, detailed and inviting. No text, no watermark, no UI, no border.",
  "assets/gemini/raw/bg_hero_room_raw.jpg → assets/gemini/bg_hero_room.png (960×640, stepped pixel corners)"),
]

ROOMS = {
 "room_kitchen": ("Kitchen", "sunny yellow-cream wall, mint cabinets, small window with coral curtains, wooden counter, fruit bowl, pendant lamp, checkered tile floor, tidy and empty of loose items"),
 "room_bedroom": ("Bedroom", "lilac wall with bunting, big bed with rose blanket and cream pillows, purple curtains, window, nightstand with lamp, round yellow rug, tidy and empty of loose items"),
 "room_wardrobe": ("Wardrobe", "open wooden wardrobe with hanging colourful clothes, folded stacks, shoes on shelves, tall oval mirror, small chest of drawers, warm beige wall, tidy"),
 "room_desk": ("Study Desk", "mint wall, big wooden desk with drawers, brass desk lamp, bookshelf, cork board, window with teal curtains, wooden chair, tidy and empty of loose stationery"),
 "room_bathroom": ("Bathroom", "sky-blue tiled wall, round mirror, white sink and vanity, claw-foot bathtub with bubbles, towel rail with coral and gold towels, mint bath mat, tidy"),
 "room_storeroom": ("Storeroom", "warm peach wall, two wooden shelving units with labelled boxes, stacked boxes in the middle, hanging bulb, green rug, tidy and organised"),
 "room_yard": ("Service Yard", "sunny wooden fence, potted plants and watering can, small table with flower pots, warm terracotta floor, tidy"),
 "room_cafe": ("Café", "pink-and-cream striped awning, chalk menu board, wooden café counter, cake dome, coffee machine, pendant lamps, round tables and coral stools, tidy"),
 "room_vanity": ("Vanity", "soft pink wall, big round vanity mirror with glowing bulbs, white dressing table, perfume bottles, stool, framed pictures, lilac and rose accents, tidy"),
}

L = []
L.append("# Cat Chaos Cleanup — Gemini prompts + outputs\n")
L.append("_Updated 20 Dec 2026 (Milestone 0). Style: **hi-bit 16-bit pixel art** (see `docs/design/STYLE_GUIDE.md`)._\n")
L.append("## TL;DR status\n")
L.append("- **Generated with Gemini in Kevyn’s Chrome (gemini.google.com) and live in the build:** 3 cat hero sprites, logo wordmark, hero living-room background, celebration illustration (6 key art pieces) + 3 derived reveal pictures composed from the cats (9 active Gemini assets total).")
L.append("- **Why the API fallback happened first:** direct Gemini API image calls returned quota errors in this environment (Google free-tier 0/day, OpenCode API balance empty). Kevyn pointed us at Gemini in Chrome; every image below was generated there, downloaded from Gemini and processed by `tools/process_gemini.py` into the exact manifest sizes. Please approve or request changes before any cat pose/design is regenerated.")
L.append("- **Remaining assets:** the other 198 entries are hand-built hi-bit pixel placeholders (same relative path + exact manifest size). Their prompt templates + per-asset ids are below and in `docs/design/ASSET_MANIFEST.md`. Drop final PNGs into `assets/gemini/...` and run `python3 tools/apply_assets.py` — no game code changes.\n")
L.append("## Part 1 — Prompts used + outputs delivered\n")
for k, src, prompt, out in ACTUAL:
    L.append(f"### {k}\n\n**Where/when:** {src}\n")
    L.append("**Prompt**\n\n```text\n" + prompt + "\n```\n")
    L.append(f"**Output:** `{out}`\n")
L.append("### Derived outputs (no extra generation; composed from P01–P03)\n")
L.append("`tools/process_gemini.py` builds `reveal_kairi.png`, `reveal_yoongi.png`, `reveal_flash.png` (768×768) by placing the approved cat cutout on a 16-bit dither-pattern backdrop with a pixel title ribbon. Re-run it to refresh the reveals if a cat sprite is ever re-approved.\n")
L.append("### Files\n\n- Raw downloads kept untouched for approval: `assets/gemini/raw/*_raw.jpg`\n- Processed game PNGs: `assets/gemini/` (see `assets/asset_manifest.json`)\n- Approval sheet: `docs/design/contact_sheet_M0.png`\n")
L.append("## Part 2 — Global style block (append to every remaining prompt)\n")
L.append("```text\nhi-bit 16-bit pixel art, crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum (#2E2238) outlines, 16-bit console RPG style, clean readable silhouette at small size, no anti-aliased smooth vector, no 3D render, no watermark\n```\n")
L.append("## Part 3 — Room backgrounds to generate next (empty tidy version, 1008×820)\n")
L.append("Template: `Create one image: hi-bit 16-bit pixel art background for a tidy-up game room, [ROOM DESCRIPTION]. No loose clutter items, no cats, no people, no text, no UI, no watermark. {GLOBAL STYLE}`\n")
L.append("| Manifest id | Prompt id | Room | Description | Target |\n|---|---|---|---|---|\n")
for rid, (name, desc) in ROOMS.items():
    e = man[rid]
    L.append(f"| `{rid}` | {e.get('prompt_id','')} | {name} | {desc} | {e['size'][0]}×{e['size'][1]} |\n")
L.append("\nTidy Sort overlays the live sortable items on top of these room backgrounds, so keep the floor/table areas readable and leave breathing room in the centre.\n")
L.append("## Part 4 — Remaining unique pictures\n")
L.append("### Reveals (768×768; hidden picture under Sand Block)\n\n- `reveal_gem` (RV-reveal_gem): “Cute pastel sparkle gem with pixel shine on a mint-to-sky dithered backdrop, centred, thick stepped plum outline, no text.”\n- `reveal_cake` (RV-reveal_cake): “Cute strawberry layer cake with pink icing on a blush-pink dithered backdrop, centred, thick stepped plum outline, no text.”\n")
L.append("### Clean Swipe base objects (900×900, transparent PNG, no dirt; dirt is procedural in-game)\n\n- `clean_helmet` (CL-01): “Hi-bit pixel art pastel bike helmet, sky-blue shell with coral racing stripe, vents, star stickers, strap; clean and sparkling, 3/4 view, centred, transparent background, thick stepped plum outline, soft pixel shadow.”\n- `clean_bathroom` (CL-02): “Hi-bit pixel art bubble bathtub with brass tap, floating foam bubbles and a rubber duck, clean and sparkling, centred in a tiled corner, transparent background, thick stepped plum outline.”\n")
L.append("### Merge Room items (256×256 transparent tiles)\n")
for ch in ["lamp", "plant", "cushion"]:
    arr = [(k, v) for k, v in man.items() if v["kind"] == "merge_item" and v["meta"]["chain"] == ch]
    arr.sort(key=lambda kv: kv[1]["meta"]["tier"])
    desc = "; ".join(f"{v.get('prompt_id','')} tier {v['meta']['tier']} = {v['meta']['label']}" for k, v in arr)
    L.append(f"- **{ch.title()} chain:** {desc}. Prompt: “Hi-bit pixel art merge item, [ITEM], tier [n] of 3, cosy pastel furniture style, thick stepped plum outline, simple readable silhouette, centred on a transparent background, no text.”\n")
L.append("### Merge Room makeover stages (960×460, four stages for chapter 1 “Studio Glow-Up”)\n")
L.append("- `merge_studio_0` (MS-0) Empty Room: bare cosy studio, window with plain curtains, moving boxes, bare bulb.\n- `merge_studio_1` (MS-1) Warm Glow: add rose curtains, bunting, round rug and a glowing floor lamp.\n- `merge_studio_2` (MS-2) Leafy Corner: add a big potted monstera and two framed pictures.\n- `merge_studio_3` (MS-3) Cosy Studio: add a plush rose armchair with gold button, side table with book, extra frame and gold sparkle pixels (happy, finished makeover).\n")
L.append("Template: `Create one landscape hi-bit 16-bit pixel art makeover preview, 2:1 composition, [STAGE DESCRIPTION], lilac walls, warm wooden floor, {GLOBAL STYLE}, no text, no UI, no cats.`\n")
L.append("## Part 5 — Item tiles (140 entries, 256×256 transparent tiles)\n")
L.append("Item prompt template: `Hi-bit 16-bit pixel art item icon for a tidy-up game: [LABEL] from [ZONE/CATEGORY]. One object, centred, 3/4 view, chunky readable shape, rich 3-tone shading, stepped deep-plum outline, transparent PNG, no background, no text. {GLOBAL STYLE}`\n")
L.append("_Note: the current pixel placeholders bake the item name into the tile so Nora can read it. Final Gemini items can be wordless; Tidy Sort does not draw extra labels, so either keep a small pixel label in the generated tile or approve adding label chips._\n")
by_zone = collections.defaultdict(set)
for k, v in man.items():
    if v["kind"] == "item" and not v["meta"].get("shelf"):
        by_zone[v["meta"].get("zone_label", "Other")].add((k, v["meta"].get("label", "")))
for zone in sorted(by_zone):
    items = sorted(by_zone[zone])
    L.append(f"**{zone}** — " + ", ".join(f"`{k}` {lbl}" for k, lbl in items) + "\n")
L.append("**Shelf Sort sets (12 tiles, 256×256):** `shelf_cupcake`, `shelf_donut`, `shelf_cookie`, `shelf_macaron`; `shelf_book_story`, `shelf_book_mystery`, `shelf_book_art`, `shelf_book_travel`; `shelf_lipstick`, `shelf_perfume`, `shelf_compact`, `shelf_nailpolish`. Prompt template: “Hi-bit pixel art match-3 tile, [LABEL] on a rounded pastel tile, thick stepped plum outline, cute readable silhouette, transparent corners, 256×256.”\n")
L.append("## Part 6 — UI icons (optional polish, 128×128)\n")
icons = [k for k, v in man.items() if v["kind"] == "icon"]
L.append("All 26 icons currently use crisp 64px-raster pixel fallbacks upscaled 2× (same filenames/sizes). To replace them, ask for “a single centred [ICON] pixel icon, 2-tone shading, thick stepped plum outline, transparent background, 128×128, no text” for: " + ", ".join(f"`{i}`" for i in sorted(icons)) + ".\n")
L.append("## Part 7 — Future cat poses (only after approving P01–P03; never redesign the locked cats)\n")
L.append("Use the approved hero PNG as a reference image and change only the pose/expression: sitting, knocking an item off a table (Flash), sleeping curled up (Yoongi), guilty wide-eyed “who me?” (Flash), celebrating with paws up (Kairi). Keep coat, eyes, collar and tag identical.\n")

os.makedirs(os.path.join(ROOT, "assets"), exist_ok=True)
open(os.path.join(ROOT, "assets", "prompts.md"), "w").write("\n".join(L))
print("wrote assets/prompts.md", sum(len(x) for x in L), "chars")
