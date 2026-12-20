# Cat Chaos Cleanup — Style Guide (v0.2.0 + UI polish pass) — HI-BIT ART, SOFT STORYBOOK UI

**Art direction locked after Kevyn's feedback:** hi-bit 16-bit pixel art for everything in the game world (rooms, items, cats, story illustrations). Rich colour, crisp visible pixels, 3-tone shading, selective dithering. Not flat vector, not chibi clip-art, not low-bit 8-bit blocks.
**Approved cat designs must never be regenerated without Kevyn's explicit approval.**

**UI direction (UI polish pass, 20 Dec 2026):** the interface layer is now a warm rounded **storybook UI** sitting over the hi-bit art — Fredoka + Nunito type, cream cards with gloss, coloured lips and soft shadows, pill toggles, animated ambient backdrops, springy short animations, and one live 3D diorama on the main menu. The old "chunky pixel windows + pixel fonts everywhere" UI rule is retired because it read as cheap; the pixel-art assets and the cat designs did not change. See `docs/design/UI_3D_RESEARCH.md`.

**Canon:** Kairi, Flash and Yoongi are **all girls**. Every story line and UI string refers to each of them as she/her. Flash is the black tortoiseshell chaos agent; Yoongi is the grey tortoiseshell sleepyhead; Kairi is the blonde British Shorthair tidy one. Nora is their human.

## 1. Look in one line
A 16-bit-era console tidy-up game with a modern hi-bit palette: hand-built pixel sprites at 2×–3× pixel scale, deep plum stepped outlines, warm lamplit rooms and pastel dithered backdrops — wrapped in a soft rounded storybook UI with a live 3D diorama on the main menu.

## 2. Reference feel (mood only, never copy)
16-bit console RPG interiors and menu windows, modern hi-bit pixel indies: saturated jewel-and-pastel palette, detailed rooms, shaded sprites, tight limited palette, windows with stepped corners, bevels and hard shadows.

## 3. Palette (locked, 32-colour core + tints)

| Role | Name | Hex |
|---|---|---|
| Outline / ink | Plum Ink | `#2E2238` |
| Deep outline shadow | Aubergine | `#453454` |
| Canvas / UI cream | Warm Cream | `#FFF3D6` |
| Card highlight | Vanilla | `#FFFBE9` |
| Secondary text | Dusty Violet | `#7B6A8F` |
| Primary accent | Coral Pop | `#FF7A8A` |
| Coral shadow | Brick Rose | `#C94F6D` |
| Secondary accent | Pixel Mint | `#7FE3C0` |
| Mint shadow | Deep Teal | `#2F9E8F` |
| Sky | Sky Blue | `#7CC7FF` |
| Sky shadow | Dusk Blue | `#3F7BC4` |
| Butter | Lamp Gold | `#FFD45C` |
| Butter shadow | Amber | `#D98A2B` |
| Lilac | Twilight Lilac | `#B79BFF` |
| Lilac shadow | Grape | `#7455B8` |
| Peach | Warm Peach | `#FFB98A` |
| Peach shadow | Terracotta | `#D97A55` |
| Success / leaf | Leaf Green | `#6ED47C` |
| Star gold | Star Gold | `#FFC83D` |
| Star shadow | Honey | `#B8741A` |
| Locked / fog | Fog Lilac | `#D9D0E3` |
| Sea green (room) | Deep Mint | `#3A8F85` |

**Room accents**

| Room | Wall top → bottom (dither) | Floor | Accent |
|---|---|---|---|
| Kitchen | `#FFE7A8` → `#FFC987` | `#E8A86B` | Mint `#7FE3C0` |
| Bedroom | `#D9C4FF` → `#B79BFF` | `#B3738F` | Lamp Gold `#FFD45C` |
| Wardrobe | `#F5D9B8` → `#E5B98C` | `#B98560` | Coral `#FF7A8A` |
| Study & Entry | `#B9F0DA` → `#7FD8C4` | `#C9925F` | Sky `#7CC7FF` |
| Bathroom | `#B9E2FF` → `#7CC7FF` | `#6FBBC9` | Vanilla `#FFFBE9` |
| Storeroom & Yard | `#FFD0A6` → `#FFA878` | `#B8825B` | Leaf `#6ED47C` |
| Café & Vanity | `#FFC4CF` → `#FF93A8` | `#E8C79E` | Coral `#FF7A8A` |
| Dream Studio | `#D4BEFF` → `#A98CFF` | `#7C8FD9` | Lamp Gold `#FFD45C` |

## 4. Pixel rules
- **Pixel scale:** big art is authored at half or one-third resolution then hard-upscaled (nearest neighbour) to its manifest size. No anti-aliased edges, no blurred gradients, no floating-point vector gloss.
- **Outline:** plum `#2E2238`, 2–3 low-res pixels (4–9 px at 1080 wide), stepped. Inner secondary outline in Aubergine for deep shadow sides.
- **Shading:** 3 tones per material — base, highlight (top-left, lamp side), shadow (bottom-right). Add small pixel highlight clusters on eyes, metal, glass and ceramic. Use checker/dither only on walls, skies and big fabric areas.
- **Texture:** brick/tile lines, wood grain pixels, fabric weave dots, rug motifs, star glints. Every room should have at least 6–8 readable props even when empty.
- **Characters:** stay on-model with the locked descriptions below. Pixel sprites keep big expressive eyes (4–5 low-res pixels wide), round cheeks, clean stepped silhouette, collar + tag always visible.
- **No smooth gradients** in sprites; lamplight may use a small 2-step glow halo with dithering.

## 5. Typography (rounded storybook type, OFL)
- **Display / titles / buttons / numbers:** **Fredoka** variable (`assets/fonts/Fredoka.ttf`), weight 600 mostly, 700 for emphasis. Titles 40–66 px, buttons 38–64 px, big counters 31–46 px.
- **Body / subtitles / hints / story prose:** **Nunito** variable (`assets/fonts/Nunito.ttf`), weight 700 for body and subtitles, 800–900 for tiny labels. Body 23–31 px; story prose 32 px with 16% extra line spacing. Minimum readable 22 px for secondary micro-copy.
- **Caps micro-labels** (`UI.caps`, family `"Caps"`): Nunito 800–900, all-caps short tags only, +2 px glyph tracking.
- In code, `UI.font(size, weight, "Display" | "Body" | "Caps")` is the explicit API. Legacy `"Pixel"` maps to Fredoka and `"Press"` maps to Caps so older calls keep working.
- **Pixelify Sans** and **Press Start 2P** stay in `assets/fonts/` with their OFL licences as archive only; they are no longer used by the UI.
- Never set body copy in a display face or caps micro-labels in sentence case.

## 6. UI language (soft rounded storybook windows over hi-bit art)
- **Cards and buttons:** 23–25 px corner radius, 3.4 px plum outline, vertical face gradient (light top, base middle, slightly darker bottom), white top gloss rim and oval glint, 5–7 px darker lip, soft offset shadow. Normal / hover / pressed / disabled states are generated per colour by `UI.panel_style(color, mode, kind)`.
- **Buttons:** raised face on a lip; pressed state drops onto the lip and darkens; hover lifts 2.5% with a light sweep; touch press squashes to ~0.92–0.95 and springs back. Icon buttons use the same face with a centred icon that bounces on release.
- **Backgrounds:** smooth three-stop gradient with warm radial glows, a subtle dot grid, drifting bokeh, twinkling four-point sparkles, and motif accents (floating paw prints on the menu, gold stars on the splash, sparkles everywhere else). No harsh banded stripes.
- **Icons** stay hi-bit pixel sprites at 112–128 px; UI symbols (star, timer, locks, toggles) are rounded and glossy.
- **Shadows** are soft and short (5–10 px), never heavy hard boxes. Avoid flat single-colour cards with a single 8 px outline.
- **Animation budget:** entrances settle within ~0.42 s (`UI.pop_in` / `UI.fade_in` cap delay at 0.12 s and duration at 0.30 s); idle floats/sways are slow (1.5–5 s periods) and never block taps. No long blocking transitions.
- **Scrapbook chapters:** each of the 10 story beats has its own tint, accent, deep colour, soft colour, motif and sticker. Keep new story art on-palette with that chapter's theme.
- **Safe areas:** every screen calls `UI.fit_safe(self)` after centring. Full-screen dims/backdrops opt out with `set_meta("safe_cover", true)`; all HUD/title/card content shifts below camera cutouts/status bar. Test with `--safe-top=110 --safe-bottom=48`.
- **3D overlay:** the only 3D element is the live menu diorama (`scripts/ui/hero_diorama.gd`) rendered in a 960×640 SubViewport on GL Compatibility. New 3D overlays must keep to the same budget: one small viewport, no realtime shadows, no post-processing, low-poly/procedural meshes, freed with their screen. UI/menu 3D must reuse palette colours and sit inside a rounded storybook frame.

## 7. The three cats — LOCKED DESCRIPTIONS

### Kairi — the tidy one (she/her)
- **Coat:** chubby blonde British Shorthair, cream-gold (`#F2C777`) with highlight `#FFE3A8`, shadow `#C9924A`, pale muzzle/chest `#FFF0CE`.
- **Face:** very round head, chubby cheeks, small round ears with pink inner (`#FF9BAA`), big copper-amber eyes (`#B8622A`, highlight `#FFD27A`), tiny pink nose `#E87288`.
- **Collar:** coral `#FF7A8A` with gold star tag `#FFD45C`.
- **Hero pose:** sitting upright, one paw raised holding a gold feather duster, tail curled, happy closed-mouth smile.

### Flash — the chaos agent (she/her)
- **Coat:** black tortoiseshell, charcoal `#3A2F47` with highlight `#57476A`, bright orange `#F28A3C` and cream `#FFE0A8` patches on face, ear, chest, tail.
- **Face:** bright lime-gold eyes (`#B8E05A`, highlight `#F0FFA8`), mouth wide open in a loud meow (`#FF7A8A` tongue).
- **Collar:** teal `#2F9E8F` with silver bell `#D7E1EA`.
- **Hero pose:** pouncing after a coral yarn ball, tail up and fluffy, little motion spark.

### Yoongi — the sleepy sweetheart (she/her)
- **Coat:** grey tortoiseshell, blue-grey `#8E9AB8` with highlight `#B8C4DC`, cream `#F2E0C8` and peach `#E8AE92` patches.
- **Face:** half-lidded lavender eyes (`#6A5E92`, highlight `#B7A6F0`), tiny pink nose, tiny content smile.
- **Collar:** lilac `#B79BFF` with crescent-moon tag `#FFE38A`.
- **Hero pose:** curled around a plump mint cushion with seam and corner tufts, tail wrapped, floating pixel “z z z”.

## 8. Gemini prompt formula (hi-bit pixel art)
`[Character + locked description (use she/her for all three cats)] + [pose] + "hi-bit 16-bit pixel art, crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console sprite style, clean readable silhouette at small size" + [background] + "no text, no watermark, no extra characters, no smooth vector, no 3D render"`.

2D asset prompts still say "no 3D render" so sprites stay on-model with the pixel art. The UI's 3D diorama uses those approved sprites as textured planes; it is not a replacement art pass.

## 9. Milestone 0 status
- Gemini image generation was unavailable at build time (free-tier quota 0/day). Every manifest entry therefore has a **hand-built hi-bit pixel fallback** rendered by `tools/gen_placeholders.py` (pixel-grid rasterised, nearest-neighbour upscaled, pixel fonts). Exact Gemini prompts and swap instructions live in `assets/prompts.md` and `docs/design/ASSET_MANIFEST.md`.
- Replacing any fallback with Gemini output is a file swap + `python3 tools/apply_assets.py`; game code and level data do not change.
- `docs/design/contact_sheet_M0.png` is the approval sheet. Do not generate full packs until Kevyn signs off the cat designs.


## 10. UI polish pass (20 Dec 2026)
- **Fonts live:** Fredoka (Display) + Nunito (Body/Caps). Pixel fonts retired from active UI.
- **New kit files:** `scripts/ui/cozy_backdrop.gd` (animated ambient background), `scripts/ui/hero_diorama.gd` (3D menu diorama), updated `card.gd`, `toggle_switch.gd`, `level_node.gd`, `ba_slider.gd`, `effects_layer.gd`, `scripts/autoload/ui.gd`.
- **Story variety:** 10 chapter themes in `data/story.json` (`theme`: tint / accent / soft / deep / motif / sticker / kicker), scrapbook layout in `story_overlay.gd`; map chapter cards reuse the theme.
- **Safe areas:** `UI.safe_top` / `UI.safe_bottom` from `DisplayServer.get_display_safe_area()` on mobile; `UI.fit_safe()` on all screens and overlays.
- **Research + 3D notes:** `docs/design/UI_3D_RESEARCH.md`.
