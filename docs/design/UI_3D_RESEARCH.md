# UI polish & 3D elements — research notes and decisions

Date: 20 Dec 2026 · Build: `0.2.0-m0` working tree (UI polish pass) · Engine: Godot 4.8.stable, GL Compatibility.

Kevyn's feedback: the game is fun and the art looks good, but the UI feels cheap and plain — it needs better fonts, more animation, fewer flat boxes, more story variety, camera-notch safe areas, and (if possible) real 3D elements.

This note records what other cosy apps do, what was borrowed, and what is technically possible for 3D inside this Godot project.

---

## 1. What other apps do

| App / reference | What works there | What we borrowed |
|---|---|---|
| **Cats & Soup** (Neowiz / HIDEA) — [UI/UX case study](https://www.behance.net/gallery/191192783/UIUX-Case-study-Cats-and-Soup), [DEV write-up](https://dev.to/jpdengler/exploring-the-charming-uiux-design-of-catssoup-3l9a), [UI screens](https://www.flomob.com/discover-games/catssoup-117) | One warm pastel language across every screen; big tappable icon buttons; craft/upgrade menus stay legible because colour means the same thing everywhere; feedback on every tap (soft pop, coin/progress reaction) so the forest feels alive without being loud. | One palette and one rounded card/button shape everywhere (cream cards, coral/mint/sky/butter/lilac accents). Coloured icon buttons at 112–128 px, icon-in-disc headers, progress bars inside cards, press/release feedback on every control. |
| **Animal Restaurant** (Baitian / 卓杭) — [UI screens](https://www.gameui.net/images/1883410) | Hand-made scrapbook warmth: paper tints, taped-on photos, stickers, handwritten headings and little corner doodles make menus feel like a journal rather than a spreadsheet. | The Story Book scrapbook: warm paper tint per chapter, washi-tape corners, chapter sticker discs, corner motifs (paws, stars, moons, raindrops, hearts, leaves, confetti), collectible "keepsake" cards. |
| **Neko Atsume** — [usability teardown](https://medium.com/@laurielepham/neko-atsume-a-lesson-in-universal-usability-4c54a1507a84), [another UX note](https://medium.com/interactive-mind/a-ui-so-good-it-breaks-language-barriers-83b6e11ae4d2) | Icon-first buttons are understood before any label; touch targets are generous; destructive/important actions take two comfortable taps so nobody can mis-tap; almost no dead ends. | Large rounded icon buttons, **Play** with a bright icon + clear primary colour, confirmation dialog before Restart/Reset, disabled states that visibly recede instead of looking broken, short plain-language subtitles under every title. |
| **Royal Match / casual match-3 polish** — [The Experimentation Group field notes](https://www.theexperimentation.group/our-work/field-notes), [Galaxy Swap breakdown](https://www.sara-ryder.com/galaxy-swap) | Polish is the product: feedback is layered (sound + particle + counter + bounce); good animations resolve quickly and never make the player wait; state changes get at least two cues. | Pressed buttons squash to 0.92–0.95 and spring back; icons bounce on release; all entrances are capped at about 0.42 s; confetti, star pops, collectible bob and progress glints run alongside the existing SFX. |
| **Monopoly Go colour wheel** — [60fps.design breakdown](https://60fpsdesign.substack.com/p/making-color-wheel-spins-exciting) | Rewards are staged: title drops in with a spring, stars/confetti pop around the wordmark, the prize lands with a scale bounce instead of simply appearing. | Win overlay: panel/art/title/stars arrive in sequence, star pops overshoot and settle, Story Page reward uses a spring **NEW!** ribbon, sticker pop, page-turn art settle and collectible bounce. |
| **Cozy UI kits** (e.g. [Cosy UI Kit — Soft Pixel Interface](https://leckie1989.itch.io/cosy-ui-kit-soft-pixel-interface)) | Cheap-looking UI usually comes from flat fills and one-size rectangular boxes. Even pixel kits get their charm from consistent 9-slice panels, hover/pressed states, soft knobs and a clear type scale. | Nine-slice panels with top-light gradient, inner gloss, bottom lip and drop shadow; pill toggles with springy knobs; three clear type levels (display, body, caps micro-labels). |
| **Letter Flow / casual puzzle menus** — [60fps.design](https://60fps.design/apps/letter-flow) | Menus use staggered scale/bounce entrances; the first screen feels like a title sequence, not a static form. | Logo pop + idle bob/sway, staggered pop-in for menu buttons/cards, levels and overlay rows, and a breathing gold halo behind PLAY. |

### Takeaways

1. **Cheap comes from repetition of flat boxes, not from pixel art.** The fix is not more pixels; it is hierarchy, warm light, rounded depth and a consistent type scale.
2. **Fonts carry most of the perceived quality.** Pixel fonts at body sizes made sentences hard to read and made every screen look like a prototype. A rounded display face (Fredoka) plus a friendly, sturdy body face (Nunito) reads cleanly and still sits comfortably next to hi-bit art.
3. **Motion should be short and layered.** 0.2–0.45 s entrances, springy press states, no long delays before the player can act.
4. **Rewards and story deserve the most theatre.** The map is for orientation; the win/story screens are where delight is remembered.

---

## 2. What changed in this pass

### Type
- **Fredoka** (rounded display: titles, buttons, big numbers, level digits) and **Nunito** (body, subtitles, micro-labels, story prose) now drive every UI text node.
- `UI.font()` still accepts the old `"Pixel"` and `"Press"` family names as aliases so existing screens do not break; `"Display"`, `"Body"` and `"Caps"` are the new explicit names.
- Micro-labels use Nunito 800/900 with extra tracking; story prose is Nunito 700 at 32 px inside a paper card instead of 29 px Pixelify.
- Pixelify Sans / Press Start 2P stay in `assets/fonts/` as archive, not as active UI type.

### UI kit (`scripts/autoload/ui.gd`, `card.gd`, `cozy_backdrop.gd`, `effects_layer.gd`, `toggle_switch.gd`, `level_node.gd`, `ba_slider.gd`)
- **Dimensional 9-slice panels and buttons**, generated at runtime per colour: 4 px plum outline, vertical face gradient, top gloss rim and oval glint, darker 5–7 px lip, soft offset shadow. Normal / hover / pressed / disabled states. Pressed buttons drop onto their lip.
- **Rounded pill toggles** with a tweened, back-eased knob and shaded track.
- **Rounded level nodes** with coloured ring, warm glow on unlocked nodes, glass highlight, rounded badge, smooth level digits and star row.
- **Animated ambient backdrop** on Menu, Splash, Map and all five play modes: three-stop gradient, warm radial glows, dot grid, slowly drifting bokeh, twinkling sparkles, and floating paw prints on the menu.
- **Better confetti**: foil ribbons that flip, dots and glossy four-point stars with soft glow; no more heavy outlined rectangles. Sparkle bursts now glow.
- **Animation helpers**: `pop_in`, `fade_in`, `bob`, `breathe`, `wiggle`, plus press/hover spring and a light sweep across buttons on hover/press.
- **Type scale** used across screens: display titles 40–66, buttons 38–64, body 23–31, micro caps 20–26.

### Screens
- **Main menu**: live 3D hero diorama (see §3), rounded frame with soft shadow, pulsing PLAY halo, staggered arrivals, strip-bob logo with tiny sway, floating paw/stars background.
- **Level map**: scrapbook chapter cards tinted by each story beat's theme, accent icon tiles, chapter progress bars, pill star counters, card/pop entrances, animated backdrop.
- **Gameplay HUD**: pill progress bar with gloss and a moving highlight glint, coral urgency ring in the last 10 seconds, smoother title/subtitle hierarchy, icon buttons with press feedback. All gameplay boards/logic are untouched.
- **Story Page / Story Book**: 10 chapter themes — each has its own paper tint, accent, deep text colour, soft card colour, motif, sticker and kicker. Washi tape, polaroid-style art frame, sticker disc, rounded text paper, collectible keepsake card, Prev/Next/Close with a page-turn settle, chapter dot strip + overall book bar, and a "NEW!" ribbon only on reward cards. Story Book layers above a reward card at `z_index = 60` so reward children cannot bleed through.
- **Overlays**: pause, settings, how-to, confirm, time-up, update and debug all use the new kit, staggered entrances and body fonts.
- **Win overlay**: rounded panel, staged arrivals, overshooting star pop with rotation, foil confetti, rounded before/after frame with pill labels and a glossy sliding handle.

### Story variety + canon
- `tools/build_story.py` now emits a `theme` block per chapter (`tint`, `accent`, `soft`, `deep`, `motif`, `sticker`, `kicker`), rendered by `story_overlay.gd` and reused by the map chapter cards.
- **All three cats are girls.** Story copy now uses she/her for Kairi, Flash and Yoongi consistently across all 100 pages (source and generated `data/story.json`); a smoke check guards against he/him/his regressions.

### Camera-notch safe areas
- `UI.refresh_layout()` reads `DisplayServer.get_display_safe_area()` against the real screen height on Android/iOS, converts the top/bottom inset into logical 1080-wide canvas units, and stores `UI.safe_top` / `UI.safe_bottom`.
- `UI.fit_safe(root)` shifts every content child below the top cutout while leaving full-screen dims and backdrops (`meta "safe_cover"` or full-screen `ColorRect`s) in place. `UI.v_extra()` now measures only the usable height between insets, so tall-phone centring happens inside the safe region instead of underneath the notch.
- Applied to splash, menu, map, gameplay HUD (including before/after capture rects), story overlay and every overlay; toasts also use `safe_top`.
- Desktop QA override: `--safe-top=110 --safe-bottom=48` simulates a notched 1080×2340 phone; captures are stored in `docs/design/notch_layout/`.

---

## 3. Is 3D possible here? Yes — and it is now in the menu

### Technical answer
Godot's **GL Compatibility** renderer supports core 3D (Node3D, Camera3D, MeshInstance3D, DirectionalLight3D, WorldEnvironment, StandardMaterial3D and ShaderMaterial, MSAA). A 3D scene is shown inside the 2D UI with the standard **SubViewport + SubViewportContainer** pattern:

```
HeroDiorama3D (SubViewportContainer, 960×640, stretch=true)
└─ SubViewport (own_world_3d=true, MSAA 2D/3D x2, update ALWAYS)
   ├─ WorldEnvironment (warm ambient light)
   ├─ Camera3D (35.4° FOV, z = 1000)
   ├─ DirectionalLight3D key + fill
   └─ Stage (Node3D, swayed/tilted by input)
      ├─ hero room QuadMesh (z = 0) + 3 cat cutout QuadMeshes (z = 42…58)
      ├─ YarnBall (SphereMesh + stripe ShaderMaterial + 16-bead strand)
      └─ 4 extruded gold stars + 2 glossy extruded hearts (SurfaceTool meshes)
```

- `own_world_3d = true` isolates the diorama from any other 3D; the rest of the game stays pure 2D.
- The pixel art planes use unshaded materials with alpha-scissor cutouts (`cat_*` PNGs) and linear+mipmap filtering because they rotate in 3D. Real 3D props use lit PBR materials and a small stripe shader for the yarn ball, so they catch the key/fill light and read as genuinely dimensional.
- Extruded stars/hearts are built once in code with `SurfaceTool` (front/back fans + side quads) — no extra model import or asset pipeline.
- Input: `HeroDiorama3D._gui_input` handles mouse and touch drag, updating clamped yaw/pitch offsets. When released, the stage eases back to its gentle automatic sway so the menu is never left looking crooked.
- Depth works: on top of the camera sway, the art plane, the three cats, the yarn ball and the token meshes sit at different z values, so tilting produces real parallax between layers.

### Performance notes (and what we did)
Godot's docs and community reports agree on the rules for SubViewports: each extra render target costs draw time; keep the viewport small, avoid `ALWAYS` where `WHEN_VISIBLE` works, disable 3D rendering for 2D-only viewports, and turn off shadows/advanced effects on GL Compatibility.
- One viewport only, **960×640**, no realtime shadow maps, no post-processing, no SSAO/SSR/volumetric fog. Those are not needed and several are unavailable or expensive on GL Compatibility.
- ~35 low-poly objects (quads, one 36×18 sphere, small beads, 6 extruded tokens). MSAA 2× keeps the 3D prop edges clean without a supersampled viewport.
- The diorama exists only while the menu exists; leaving the menu frees the SubViewport and its 3D world completely.
- Compatibility is the broadest-reach renderer (OpenGL ES 3 / WebGL 2 class hardware) so this does not force a renderer upgrade to Mobile/Forward+.

### What was verified vs. what still needs a device pass
- Verified on this Mac with the project's GL Compatibility renderer: menu builds the 3D world, camera, yarn ball and six tokens; drag input, sway, scene transitions and the full screenshot suite run with zero script errors.
- Built as an arm64 APK with the existing export preset (debug-signed, temp path; digest in `docs/TEST_REPORT.md` §9) and installed on the Android 16 Pixel 5 AVD. Logcat shows `OpenGL API OpenGL ES 3.1 … Compatibility` (ANGLE on SwiftShader), and the 3D menu diorama, themed map and chapter-themed Story Book all rendered on the emulator with no script errors or fatals (`docs/design/android/18_ui_polish_menu_android.png`, `19_ui_polish_story_android.png`).
- Still to confirm on a physical notched phone: sustained frame time on real mobile GPUs and real camera-cutout geometry. The emulator has no cutout and software-renders GL; notch handling is verified by the desktop inset simulation (`docs/design/notch_layout/`). The fallback is trivial: replace the `HeroDiorama3D` node in `main_menu.gd` with the previous 960×640 `bg_hero_room` + three cat `TextureRect`s; no other code depends on the 3D node.

### Where more 3D would pay off next
1. **Merge Room** — a small 3D isometric room diorama that visibly fills up as wishes are delivered (the existing 2D stage art can stay as the base texture on a tilted plane with 3D lamps/plants/cushions popping in).
2. **Story Book collectibles** — a rotatable 3D keepsake shelf; tapping a collectible spins a simple extruded 3D token (yarn ball, bowl, tag, key) on a little pedestal.
3. **Win screen** — the three cats as layered 3D standees around a spinning 3D star or the Goodie Box, replacing the flat celebration card on reward moments.
4. **Level map** — the current-node badge as a slowly turning 3D gold star token.

All four reuse the same SubViewport pattern and procedural mesh helpers already in `hero_diorama.gd`, so they add no new engine requirements.

### Primary references
- Godot docs — Using Viewports (3D in 2D, SubViewportContainer): <https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html>
- Godot docs — SubViewport class (`own_world_3d`, `UPDATE_WHEN_VISIBLE`, size): <https://docs.godotengine.org/en/stable/classes/class_subviewport.html>
- Godot docs — Overview of renderers (Compatibility vs Mobile vs Forward+, 3D support): <https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html>
- Godot forum — SubViewport/ViewportTexture performance guidance: <https://forum.godotengine.org/t/how-performant-are-subviewports-viewporttextures/78671>
- Godot issue #94264 — draw-call notes on Compatibility vs Mobile/Forward+: <https://github.com/godotengine/godot/issues/94264>
- SubViewport techniques (3D preview / inventory use case, mobile cost): <https://uhiyama-lab.com/en/notes/godot/subviewport-techniques/>
- Supersonic — UX in hybrid-casual puzzles (feedback, coherent theme, clarity): <https://supersonic.com/learn/blog/how-ux-design-drives-player-engagement-in-eogames-hit-hybrid-puzzles/>
