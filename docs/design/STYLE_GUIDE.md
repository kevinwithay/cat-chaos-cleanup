# Cat Chaos Cleanup — Style Guide (Milestone 0) — HI-BIT PIXEL ART

**Art direction locked after Kevyn's feedback:** hi-bit 16-bit pixel art. Rich colour, crisp visible pixels, 3-tone shading, selective dithering, chunky pixel UI, pixel fonts. Not flat vector, not chibi clip-art, not low-bit 8-bit blocks.
**Approved cat designs must never be regenerated without Kevyn's explicit approval.**

## 1. Look in one line
A 16-bit-era console tidy-up game with a modern hi-bit palette: hand-built pixel sprites at 2×–3× pixel scale, deep plum stepped outlines, warm lamplit rooms, dithered pastel gradients, and chunky pixel-window UI.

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

## 5. Typography (pixel fonts, OFL)
- Display / buttons / numbers: **Pixelify Sans** Bold (`assets/fonts/PixelifySans.ttf`). Big sizes (46–96 px), tight shadow offset 4 px down in Aubergine, optional 3 px highlight.
- Micro-labels / badges / tags: **Press Start 2P** (`assets/fonts/PressStart2P.ttf`) at 22–30 px, all caps short words only.
- Body / hints: **Pixelify Sans** SemiBold at 34–38 px. Minimum readable 30 px.
- Never use smooth rounded fonts (Fredoka/Nunito are retired from the UI).

## 6. UI language (hi-bit pixel windows)
- Cards and buttons: stepped/chamfered corners (4–8 px pixel steps), 8 px plum outline, 4 px inner bevel (top-left highlight, bottom-right shadow), hard offset shadow 8 px down at 25% Aubergine.
- Buttons have a raised face with a 2-step lip; pressed state moves the face down 4 px and darkens it.
- Backgrounds use 16-bit style ordered-dither gradients between two or three palette colours.
- Icons are pixel sprites at 128 px (2× of 64 px source) with 2-tone shading; stars are chunky gold pixels with a highlight.
- No smooth CSS-style gradients, glassmorphism, soft blurry shadows or thin hairlines.

## 7. The three cats — LOCKED DESCRIPTIONS

### Kairi — the tidy one
- **Coat:** chubby blonde British Shorthair, cream-gold (`#F2C777`) with highlight `#FFE3A8`, shadow `#C9924A`, pale muzzle/chest `#FFF0CE`.
- **Face:** very round head, chubby cheeks, small round ears with pink inner (`#FF9BAA`), big copper-amber eyes (`#B8622A`, highlight `#FFD27A`), tiny pink nose `#E87288`.
- **Collar:** coral `#FF7A8A` with gold star tag `#FFD45C`.
- **Hero pose:** sitting upright, one paw raised holding a gold feather duster, tail curled, happy closed-mouth smile.

### Flash — the chaos agent
- **Coat:** black tortoiseshell, charcoal `#3A2F47` with highlight `#57476A`, bright orange `#F28A3C` and cream `#FFE0A8` patches on face, ear, chest, tail.
- **Face:** bright lime-gold eyes (`#B8E05A`, highlight `#F0FFA8`), mouth wide open in a loud meow (`#FF7A8A` tongue).
- **Collar:** teal `#2F9E8F` with silver bell `#D7E1EA`.
- **Hero pose:** pouncing after a coral yarn ball, tail up and fluffy, little motion spark.

### Yoongi — the sleepy sweetheart
- **Coat:** grey tortoiseshell, blue-grey `#8E9AB8` with highlight `#B8C4DC`, cream `#F2E0C8` and peach `#E8AE92` patches.
- **Face:** half-lidded lavender eyes (`#6A5E92`, highlight `#B7A6F0`), tiny pink nose, tiny content smile.
- **Collar:** lilac `#B79BFF` with crescent-moon tag `#FFE38A`.
- **Hero pose:** curled around a plump mint cushion with seam and corner tufts, tail wrapped, floating pixel “z z z”.

## 8. Gemini prompt formula (hi-bit pixel art)
`[Character + locked description] + [pose] + "hi-bit 16-bit pixel art, crisp visible pixels, rich 32-colour retro palette, 3-tone shading with dithering, stepped deep-plum outline, 16-bit console sprite style, clean readable silhouette at small size" + [background] + "no text, no watermark, no extra characters, no smooth vector, no 3D render"`.

## 9. Milestone 0 status
- Gemini image generation was unavailable at build time (free-tier quota 0/day). Every manifest entry therefore has a **hand-built hi-bit pixel fallback** rendered by `tools/gen_placeholders.py` (pixel-grid rasterised, nearest-neighbour upscaled, pixel fonts). Exact Gemini prompts and swap instructions live in `assets/prompts.md` and `docs/design/ASSET_MANIFEST.md`.
- Replacing any fallback with Gemini output is a file swap + `python3 tools/apply_assets.py`; game code and level data do not change.
- `docs/design/contact_sheet_M0.png` is the approval sheet. Do not generate full packs until Kevyn signs off the cat designs.
