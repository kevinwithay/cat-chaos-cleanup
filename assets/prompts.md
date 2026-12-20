# Cat Chaos Cleanup — Gemini prompts + outputs

_Updated 20 Dec 2026 (v0.2.0-m0: The Adventures of a Street Cat). Style: **hi-bit 16-bit pixel art** (see `docs/design/STYLE_GUIDE.md`)._

## TL;DR status

- **Generated with Gemini in Kevyn's Chrome (gemini.google.com, default signed-in profile) and live in the build: 223 of 239 manifest assets** — the 3 locked cat hero sprites, logo wordmark, menu hero room, celebration illustration, 3 derived reveal pictures, **9 Tidy room backgrounds, 140 item/tile icons (128 Tidy + 12 Shelf), 6 sand blocks, 9 Merge items, 6 Clean Swipe objects, 5 final Merge makeovers, 2 new reveals (gem, cake), 26 of 27 UI icons, and 11 story illustrations (cover + 10 chapters)**.
- **How the v0.2.0 pass ran:** `tools/gemini_run.py` drove the signed-in Gemini web chat through the local `browse` relay (prompt → wait for generated image → capture the PNG from the page into base64). Story illustrations were generated in a chat where the 3 approved cat PNGs were uploaded as references, so Kairi, Flash and Yoongi stay on-model. `tools/process_art_v2.py` then cropped/chroma-keyed, 32-colour quantised and pixel-grid down/upscaled every image to its manifest target size; `tools/apply_assets.py` flipped the active paths.
- **Why the API fallback is not used:** direct Gemini API image calls returned quota errors in this environment; the web app through Kevyn's Chrome is the working path.
- **Still on intentional hi-bit pixel vector fallbacks (16 entries):** 15 earlier Merge makeover stage previews (`merge_*_0`, `_1`, `_2`) and `ui_mode_shelf` (Gemini's thin pink books broke under chroma key; the vector shelf icon is clean and complete). Prompts for all entries remain below.

## Part 1 — Prompts used + outputs delivered

### P01 — Kairi hero sprite

**Where/when:** Gemini web (gemini.google.com, Kevyn’s Chrome) chat “Kairi Pixel Sprite”, model shown: Hydrogen, 20 Dec 2026; downloaded from Gemini to Downloads then copied to raw + processed.

**Prompt**

```text
Create one image: hi-bit 16-bit pixel art character sprite of KAIRI, a chubby blonde British Shorthair cat, cream-gold fur, very round head, chubby cheeks, small round ears, big warm copper-amber eyes, tiny pink nose, coral-pink collar with gold star tag. She sits upright, one paw raised holding a golden feather duster, tail curled around her paws, happy closed-mouth smile. Crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console RPG sprite style, clean readable silhouette. Single cat only, centered, isolated on a solid flat pale cream background. No text, no watermark, no border, no extra cats, no smooth vector, no 3D render.
```

**Output:** `assets/gemini/raw/cat_kairi_raw.jpg → assets/gemini/cat_kairi.png (768×768 RGBA, background removed, pixel shadow added)`

### P02 — Flash hero sprite

**Where/when:** Same Gemini chat (follow-up keeps Kairi as the style reference), 20 Dec 2026.

**Prompt**

```text
Now the same series, same style and format: hi-bit 16-bit pixel art character sprite of FLASH, a chaotic black tortoiseshell cat. Charcoal-black fur with bright orange and cream tortoiseshell patches on the face, ears, chest and fluffy tail; bright lime-gold eyes; mouth wide open in a loud happy meow; teal collar with a little silver bell. Dynamic pounce pose: batting a coral-pink ball of yarn with one paw, tail up and fluffy, full of mischief. Crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console RPG sprite style, clean readable silhouette. Single cat only, centered, isolated on a solid flat pale cream background. No text, no watermark, no border, no extra cats, no smooth vector, no 3D render.
```

**Output:** `assets/gemini/raw/cat_flash_raw.jpg → assets/gemini/cat_flash.png (768×768 RGBA)`

### P03 — Yoongi hero sprite

**Where/when:** Same Gemini chat, 20 Dec 2026.

**Prompt**

```text
Now the third cat, same series, same style and format: hi-bit 16-bit pixel art character sprite of YOONGI, a calm grey tortoiseshell cat. Soft blue-grey fur with cream and pale peach tortoiseshell patches on the face and chest; sleepy half-lidded lavender eyes; tiny pink nose; gentle little smile; lilac collar with a small crescent-moon tag. Cosy pose: sitting curled around a plump mint-green cushion with a button centre, hugging it, tail wrapped around, one eye half open, content and sleepy. Crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console RPG sprite style, clean readable silhouette. Single cat only, centered, isolated on a solid flat pale cream background. No text, no watermark, no border, no extra cats, no smooth vector, no 3D render.
```

**Output:** `assets/gemini/raw/cat_yoongi_raw.jpg → assets/gemini/cat_yoongi.png (768×768 RGBA)`

### P04 — Celebration illustration

**Where/when:** Same Gemini chat with all three cats as context, 20 Dec 2026.

**Prompt**

```text
Now create one landscape 3:2 hi-bit 16-bit pixel art celebration illustration starring the same three cats from this chat, in the same style. Kairi the blonde British Shorthair with coral collar is on the left holding her golden feather duster; Flash the black tortoiseshell with teal collar is in the middle pouncing with a coral yarn ball; Yoongi the grey tortoiseshell with lilac collar sits on the right hugging a mint cushion. They celebrate in a clean, sparkling, tidy cosy living room with a mint sofa, a tidy shelf, big bright window, a round rug, bunting, pixel confetti and gold stars. Warm cream walls, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outlines, crisp visible pixels. The big pixel word "Hooray!" in gold with dark outline sits at the top centre. No other text, no watermark, no borders.
```

**Output:** `assets/gemini/raw/art_celebration_raw.jpg → assets/gemini/art_celebration.png (960×640, stepped pixel corners)`

### P05 — Logo wordmark

**Where/when:** Gemini web, new chat “Cat Chaos Cleanup”, 20 Dec 2026.

**Prompt**

```text
Create one image: hi-bit 16-bit pixel art game logo wordmark for a cosy tidy-up game, exact text spelled perfectly: "Cat Chaos" on the top line and "Cleanup" on the bottom line, a two-line stacked lockup. Big chunky playful pixel letters in alternating coral pink, lamp gold, mint green, sky blue and lilac, each with a thick stepped deep-plum outline, cream sticker highlight border and a small hard pixel drop shadow. Cute pixel cat ears peek over the first C of Cat, a small gold pixel paw print at the top right, a few pixel star sparkles in the margins and a tiny golden feather duster at the bottom right corner. Flat pale cream background. Crisp visible pixels, 16-bit console title screen style, super legible. No other text, no watermark, no mockup, no phone frame.
```

**Output:** `assets/gemini/raw/logo_title_raw.jpg → assets/gemini/logo_title.png (1200×600 RGBA cutout)`

### P06 — Hero living room (menu)

**Where/when:** Gemini web, new chat “Cozy Pixel Living Room”, 20 Dec 2026.

**Prompt**

```text
Create one landscape 3:2 hi-bit 16-bit pixel art background illustration: a cosy slightly messy living room interior for a tidy-up game, no cats and no people. Big sunny window with curtains, a squishy mint-green sofa with mismatched coral and gold cushions, a low wooden coffee table with a tipped mug and scattered books, a wooden bookshelf with colourful books, two potted plants, a round patterned rug, and playful mess: a floor cushion, a tipped yarn basket with yarn balls rolling out, fallen books, a toy mouse and a few paw prints on the wall. Warm cream walls with pixel dithering, wooden floor, rich 32-colour retro palette, 3-tone shading, stepped deep-plum outlines, crisp visible pixels, 16-bit console RPG interior style, detailed and inviting. No text, no watermark, no UI, no border.
```

**Output:** `assets/gemini/raw/bg_hero_room_raw.jpg → assets/gemini/bg_hero_room.png (960×640, stepped pixel corners)`

### Derived outputs (no extra generation; composed from P01–P03)

`tools/process_gemini.py` builds `reveal_kairi.png`, `reveal_yoongi.png`, `reveal_flash.png` (768×768) by placing the approved cat cutout on a 16-bit dither-pattern backdrop with a pixel title ribbon. Re-run it to refresh the reveals if a cat sprite is ever re-approved.

### Files

- Raw downloads kept untouched for approval: `assets/gemini/raw/*_raw.jpg`
- Processed game PNGs: `assets/gemini/` (see `assets/asset_manifest.json`)
- Approval sheet: `docs/design/contact_sheet_M0.png`

## Part 2 — Global style block (append to every remaining prompt)

```text
hi-bit 16-bit pixel art, crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum (#2E2238) outlines, 16-bit console RPG style, clean readable silhouette at small size, no anti-aliased smooth vector, no 3D render, no watermark
```

## Part 3 — Room backgrounds to generate next (empty tidy version, 1008×820)

Template: `Create one image: hi-bit 16-bit pixel art background for a tidy-up game room, [ROOM DESCRIPTION]. No loose clutter items, no cats, no people, no text, no UI, no watermark. {GLOBAL STYLE}`

| Manifest id | Prompt id | Room | Description | Target |
|---|---|---|---|---|

| `room_kitchen` | R-room_kitchen | Kitchen | sunny yellow-cream wall, mint cabinets, small window with coral curtains, wooden counter, fruit bowl, pendant lamp, checkered tile floor, tidy and empty of loose items | 1008×820 |

| `room_bedroom` | R-room_bedroom | Bedroom | lilac wall with bunting, big bed with rose blanket and cream pillows, purple curtains, window, nightstand with lamp, round yellow rug, tidy and empty of loose items | 1008×820 |

| `room_wardrobe` | R-room_wardrobe | Wardrobe | open wooden wardrobe with hanging colourful clothes, folded stacks, shoes on shelves, tall oval mirror, small chest of drawers, warm beige wall, tidy | 1008×820 |

| `room_desk` | R-room_desk | Study Desk | mint wall, big wooden desk with drawers, brass desk lamp, bookshelf, cork board, window with teal curtains, wooden chair, tidy and empty of loose stationery | 1008×820 |

| `room_bathroom` | R-room_bathroom | Bathroom | sky-blue tiled wall, round mirror, white sink and vanity, claw-foot bathtub with bubbles, towel rail with coral and gold towels, mint bath mat, tidy | 1008×820 |

| `room_storeroom` | R-room_storeroom | Storeroom | warm peach wall, two wooden shelving units with labelled boxes, stacked boxes in the middle, hanging bulb, green rug, tidy and organised | 1008×820 |

| `room_yard` | R-room_yard | Service Yard | sunny wooden fence, potted plants and watering can, small table with flower pots, warm terracotta floor, tidy | 1008×820 |

| `room_cafe` | R-room_cafe | Café | pink-and-cream striped awning, chalk menu board, wooden café counter, cake dome, coffee machine, pendant lamps, round tables and coral stools, tidy | 1008×820 |

| `room_vanity` | R-room_vanity | Vanity | soft pink wall, big round vanity mirror with glowing bulbs, white dressing table, perfume bottles, stool, framed pictures, lilac and rose accents, tidy | 1008×820 |


Tidy Sort overlays the live sortable items on top of these room backgrounds, so keep the floor/table areas readable and leave breathing room in the centre.

## Part 4 — Remaining unique pictures

### Reveals (768×768; hidden picture under Sand Block)

- `reveal_gem` (RV-reveal_gem): “Cute pastel sparkle gem with pixel shine on a mint-to-sky dithered backdrop, centred, thick stepped plum outline, no text.”
- `reveal_cake` (RV-reveal_cake): “Cute strawberry layer cake with pink icing on a blush-pink dithered backdrop, centred, thick stepped plum outline, no text.”

### Clean Swipe base objects (900×900, transparent PNG, no dirt; dirt is procedural in-game)

- `clean_helmet` (CL-01): “Hi-bit pixel art pastel bike helmet, sky-blue shell with coral racing stripe, vents, star stickers, strap; clean and sparkling, 3/4 view, centred, transparent background, thick stepped plum outline, soft pixel shadow.”
- `clean_bathroom` (CL-02): “Hi-bit pixel art bubble bathtub with brass tap, floating foam bubbles and a rubber duck, clean and sparkling, centred in a tiled corner, transparent background, thick stepped plum outline.”

### Merge Room items (256×256 transparent tiles)

- **Lamp chain:** MG-merge_lamp_1 tier 1 = Tea Light; MG-merge_lamp_2 tier 2 = Table Lamp; MG-merge_lamp_3 tier 3 = Floor Lamp. Prompt: “Hi-bit pixel art merge item, [ITEM], tier [n] of 3, cosy pastel furniture style, thick stepped plum outline, simple readable silhouette, centred on a transparent background, no text.”

- **Plant chain:** MG-merge_plant_1 tier 1 = Sprout; MG-merge_plant_2 tier 2 = Fern; MG-merge_plant_3 tier 3 = Monstera. Prompt: “Hi-bit pixel art merge item, [ITEM], tier [n] of 3, cosy pastel furniture style, thick stepped plum outline, simple readable silhouette, centred on a transparent background, no text.”

- **Cushion chain:** MG-merge_cushion_1 tier 1 = Pillow; MG-merge_cushion_2 tier 2 = Cushion; MG-merge_cushion_3 tier 3 = Armchair. Prompt: “Hi-bit pixel art merge item, [ITEM], tier [n] of 3, cosy pastel furniture style, thick stepped plum outline, simple readable silhouette, centred on a transparent background, no text.”

### Merge Room makeover stages (960×460, four stages for chapter 1 “Studio Glow-Up”)

- `merge_studio_0` (MS-0) Empty Room: bare cosy studio, window with plain curtains, moving boxes, bare bulb.
- `merge_studio_1` (MS-1) Warm Glow: add rose curtains, bunting, round rug and a glowing floor lamp.
- `merge_studio_2` (MS-2) Leafy Corner: add a big potted monstera and two framed pictures.
- `merge_studio_3` (MS-3) Cosy Studio: add a plush rose armchair with gold button, side table with book, extra frame and gold sparkle pixels (happy, finished makeover).

Template: `Create one landscape hi-bit 16-bit pixel art makeover preview, 2:1 composition, [STAGE DESCRIPTION], lilac walls, warm wooden floor, {GLOBAL STYLE}, no text, no UI, no cats.`

## Part 5 — Item tiles (140 entries, 256×256 transparent tiles)

Item prompt template: `Hi-bit 16-bit pixel art item icon for a tidy-up game: [LABEL] from [ZONE/CATEGORY]. One object, centred, 3/4 view, chunky readable shape, rich 3-tone shading, stepped deep-plum outline, transparent PNG, no background, no text. {GLOBAL STYLE}`

_Note: the current pixel placeholders bake the item name into the tile so Nora can read it. Final Gemini items can be wordless; Tidy Sort does not draw extra labels, so either keep a small pixel label in the generated tile or approve adding label chips._

**Accessories** — `item_cap` Cap, `item_mittens` Mittens, `item_sunglasses` Shades

**Art** — `item_paints` Paints, `item_pencils` Pencils, `item_sketchpad` Sketchpad

**Bakery** — `item_bagel` Bagel, `item_croissant` Croissant, `item_muffin` Muffin, `item_tart` Tart

**Bathtub** — `item_brush` Scrub Brush, `item_duck` Rubber Duck, `item_towel` Towel

**Books** — `item_dictionary` Dictionary, `item_notebook` Notebook, `item_textbook` Textbook

**Bookshelf** — `item_comic` Comic, `item_storybook` Story

**Bottoms** — `item_jeans` Jeans, `item_shorts` Shorts, `item_skirt` Skirt

**Cabinet** — `item_comb` Comb, `item_lotion` Lotion, `item_shampoo` Shampoo

**Cleaning** — `item_broom` Broom, `item_bucket` Bucket, `item_bucket_yard` Bucket, `item_detergent` Detergent, `item_duster` Duster, `item_dustpan` Dustpan, `item_scrubbie` Scrubbie

**Coffee Bar** — `item_cocoa` Cocoa, `item_coffee_beans` Coffee Beans, `item_grinder` Grinder, `item_syrup` Syrup

**Cups** — `item_cappuccino` Cappuccino, `item_glass` Glass, `item_latte` Latte, `item_teacup` Teacup

**Fridge** — `item_butter` Butter, `item_cheese` Cheese, `item_juice` Juice, `item_milk` Milk, `item_yogurt` Yogurt

**Fruit Bowl** — `item_banana` Banana, `item_banana_cafe` Banana, `item_berries` Berries, `item_lemon` Lemon, `item_orange` Orange, `item_peach` Peach, `item_strawberry` Berry

**Garden** — `item_gloves` Gloves, `item_seeds` Seeds, `item_trowel` Trowel

**Hair** — `item_hairbrush` Hairbrush, `item_hairdryer` Hairdryer, `item_hairpins` Hair Pins

**Holiday** — `item_lights` Fairy Lights, `item_ornaments` Ornaments, `item_wrapping` Wrapping

**Keepsakes** — `item_letter` Letters, `item_photos` Photos, `item_trophy` Trophy

**Laundry** — `item_bathmat` Bath Mat, `item_hoodie` Hoodie, `item_loofah` Loofah, `item_robe` Robe, `item_scarf` Scarf, `item_sock` Sock

**Makeup** — `item_blush` Blush, `item_eyeshadow` Eyeshadow, `item_lipstick` Lipstick, `item_mascara` Mascara

**Nails** — `item_clippers` Clippers, `item_nailfile` Nail File, `item_nailpolish` Nail Polish

**Pantry** — `item_beans` Beans, `item_cereal` Cereal, `item_crackers` Crackers, `item_pasta` Pasta, `item_rice` Rice

**Perfume** — `item_bodymist` Body Mist, `item_candle` Candle, `item_jewelrybox` Jewelry Box, `item_perfume` Perfume

**Plants** — `item_cactus` Cactus, `item_fernpot` Fern Pot, `item_fertilizer` Plant Food, `item_wateringcan` Watering Can

**Recycling** — `item_bottle` Bottle, `item_can` Can, `item_cardboard` Cardboard, `item_lid` Cup Lids, `item_napkin` Napkins, `item_paper` Paper, `item_straw` Straws, `item_takeawaybox` Takeaway Box

**Shoes** — `item_boots` Boots, `item_slippers` Slippers, `item_sneakers` Sneakers

**Sink** — `item_mug` Mug, `item_plate` Plate

**Skincare** — `item_facemask` Face Mask, `item_moisturizer` Moisturizer, `item_serum` Serum, `item_sunscreen` Sunscreen

**Snacks** — `item_cookie` Cookie, `item_cracker_snack` Crackers, `item_granola` Granola

**Tech** — `item_charger` Charger, `item_headphones` Headphones, `item_mouse` Mouse

**Tools** — `item_gloves_yard` Gloves, `item_hammer` Hammer, `item_hose` Hose, `item_rake` Rake, `item_screws` Screws, `item_tape` Tape, `item_trowel_yard` Trowel

**Tops** — `item_jacket` Jacket, `item_sweater` Sweater, `item_tshirt` T-shirt

**Toy Box** — `item_ball` Ball, `item_blocks` Blocks, `item_teddy` Teddy

**Vanity** — `item_soap` Soap, `item_toothbrush` Toothbrush, `item_toothpaste` Toothpaste

**Shelf Sort sets (12 tiles, 256×256):** `shelf_cupcake`, `shelf_donut`, `shelf_cookie`, `shelf_macaron`; `shelf_book_story`, `shelf_book_mystery`, `shelf_book_art`, `shelf_book_travel`; `shelf_lipstick`, `shelf_perfume`, `shelf_compact`, `shelf_nailpolish`. Prompt template: “Hi-bit pixel art match-3 tile, [LABEL] on a rounded pastel tile, thick stepped plum outline, cute readable silhouette, transparent corners, 256×256.”

## Part 6 — UI icons (optional polish, 128×128)

All 26 icons currently use crisp 64px-raster pixel fallbacks upscaled 2× (same filenames/sizes). To replace them, ask for “a single centred [ICON] pixel icon, 2-tone shading, thick stepped plum outline, transparent background, 128×128, no text” for: `ui_back`, `ui_box`, `ui_check`, `ui_close`, `ui_hand`, `ui_haptics`, `ui_hint`, `ui_home`, `ui_info`, `ui_lock`, `ui_mode_clean`, `ui_mode_merge`, `ui_mode_sand`, `ui_mode_shelf`, `ui_mode_tidy`, `ui_music`, `ui_pause`, `ui_paw`, `ui_play`, `ui_restart`, `ui_settings`, `ui_sound`, `ui_star`, `ui_star_empty`, `ui_timer`, `ui_undo`.

## Part 7 — Future cat poses (only after approving P01–P03; never redesign the locked cats)

Use the approved hero PNG as a reference image and change only the pose/expression: sitting, knocking an item off a table (Flash), sleeping curled up (Yoongi), guilty wide-eyed “who me?” (Flash), celebrating with paws up (Kairi). Keep coat, eyes, collar and tag identical.


## Part 8 — v0.2.0 art pass batch prompts

The full job lists and processing live in code:

- `tools/gemini_run.py` runs a JSON list of `{name, prompt}` jobs through `browse execute`/`browse fill` and saves `<name>.b64` PNGs in the browse temp root.
- `tools/process_art_v2.py` decodes those, applies the sheet layouts, chroma key and pixel-grid quantisation, and writes the final manifest PNGs under `assets/gemini/`.

Batch prompt summary (all appended the same 16-bit global style block from Part 2):

- **Tidy items** — 8 square 4×4 sheets (16 icons each, 128 items) on solid flat bright magenta `#FF00FF`, icons centred per cell, 3/4 view, no labels. → `items_01..08`.
- **Shelf Sort tiles** — one 4:3 4×3 sheet of 12 rounded pastel match-3 tiles (cupcake, donut, cookie, macaron, four books, lipstick, perfume, compact, nail polish). → `shelf_01`.
- **Merge items** — one square 3×3 sheet (tea light, table lamp, floor lamp, sprout, fern, monstera, pillow, cushion, armchair). → `merge_items_01`.
- **Sand block tiles** — one 3:2 3×2 sheet of six rounded textured sand tiles (coral, sky, mint, butter, lilac, tangerine). → `sand_01`.
- **UI icons** — two sheets on magenta (16 in 4×4 + 11 in 4×3). 26 became crisp icons; `ui_mode_shelf` remains on the vector fallback.
- **Room backgrounds** — 9 individual 4:3 generations using the Part 3 room descriptions, with the prompt phrase "clear open floor and open table/counter space in the centre where game items will be placed later"; outer dark frames trimmed in processing. → `room_*_raw`.
- **Clean Swipe objects** — 6 individual square magenta-background objects (helmet, bubble bath, bike, rain boots, window, sink). → `art_clean_*`.
- **Merge final makeovers** — 5 individual 2:1 images for `merge_*_3` (finished studio, kitchen, bedroom, garden, forever home). → `art_merge_*_3`.
- **Story illustrations** — 11 images generated in one chat with the 3 approved cat sprites uploaded (2 copies each): `story_cover` (2:1) + `story_ch0..ch9` (16:9), each prompt naming Kairi, Flash and Yoongi by design and describing that chapter's scene. → `art_story_*`.
- **Sand reveals** — 2 individual square images (pastel sparkle gem on mint-sky dithered backdrop; strawberry layer cake on blush dithered backdrop). → `art_reveal_gem`, `art_reveal_cake`.
