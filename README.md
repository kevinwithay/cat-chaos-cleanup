# Cat Chaos Cleanup — The Adventures of a Street Cat (v0.3.0-m0)

A cosy hi-bit pixel-art tidy-up **story adventure** for Nora. Three street cats — **Kairi** (blonde British Shorthair, the tidy one), **Flash** (black tortoiseshell chaos agent) and **Yoongi** (grey tortoiseshell sleepyhead) — are looking for a home. **All three cats are girls** (she/her everywhere in the story). Nora tidies the house with one thumb; every puzzle she helps them with moves their story forward.

- **Platform:** Android (portrait), Godot 4.8 stable + GDScript, GL Compatibility renderer.
- **Current APK (v0.3.0-m0 — Storybook UI + 3D Menu):** [`release/CatChaosCleanup-M0.apk`](release/CatChaosCleanup-M0.apk) (32,619,642 bytes / ~32.6 MB, arm64-v8a, versionCode 5, signed with the same debug key so older installs update in place). SHA-256 `3590e1cab4b57fe09c2fe93cd2714f09e6649f077b4f6985ab9a63d3ec365c93`.
- **What's new in v0.3.0-m0:** storybook UI redesign — Fredoka + Nunito typography, dimensional rounded cards/buttons, springy short animations, animated ambient backdrops, a live **3D hero diorama** on the main menu, 10 chapter scrapbook themes for the Story Book, stronger reward/win staging, camera-notch **safe-area** handling, and all three cats written as girls (she/her) across all 100 story pages. Release notes: [`docs/releases/v0.3.0-m0.md`](docs/releases/v0.3.0-m0.md); research notes: [`docs/design/UI_3D_RESEARCH.md`](docs/design/UI_3D_RESEARCH.md).
- **Screenshots:** [`screenshots/`](screenshots) — 29 numbered 1080×1920 captures, 5 `story_theme_*` scrapbook captures, tall 1080×2340 layout in `docs/design/tall_layout/`, simulated camera-notch captures in `docs/design/notch_layout/`, and Android emulator captures in `docs/design/android/`.
- **GitHub:** <https://github.com/kevinwithay/cat-chaos-cleanup> (public) — releases `v0.3.0-m0` (current), `v0.2.0-m0`, `v0.1.1-m0`, `v0.1.0-m0`.
- **Playtest status:** Full 100-level story version + art pass + storybook UI pass (v0.3.0-m0) ready for Nora. Existing v0.2.0-m0 / v0.1.x installs update in-app and keep stars, story pages, collectibles and settings.

---

## 1. How to play (controls)

One thumb, a countdown on every challenge, no energy, no paywalls, no forced ads.

| Action | Touch |
|---|---|
| Drag an item to its bin (Tidy Sort) | Touch and drag the item onto the matching bin; release. Wrong bin = gentle bounce back + soft thud. |
| Dig sand (Sand Block) | Tap a block that touches 2+ same-colour blocks (3+ group) to clear them; blocks above fall down. Tap a group under 3 = gentle wiggle. |
| Swap shelf items (Shelf Sort) | Tap one item, tap another. Match 3+ in a row/column to clear them. Cascades fall automatically. |
| Scrub clean (Clean Swipe) | Rub a finger over mud/soap/dust blobs. Foam bursts when a blob pops. Reach 95% and the rest rinses itself. |
| Merge room (Merge Room) | Tap **Open Goodie Box** for new tier-1 items, tap two identical items to merge them up a tier, deliver the three wishes to finish the room makeover. |
| Hint (💡) | Top HUD. Unlimited; plays one helpful move. |
| Undo (↶) | Top HUD. Reverts the last placement / clear / swap / scrub stroke / merge. |
| Restart (↻) | Top HUD. Asks before restarting; stars are safe. |
| Pause | Top-left button or Android Back. Resume / Restart / Settings / Quit to Map / Debug. The countdown keeps running while Pause is open, so pausing is not a free break. |
| Story Book | Book button on the Main Menu and Map (and on the Story Page reward card). Read every unlocked page + collectible. |
| Settings | Menu gear or pause → Settings. |

### Story & rewards

- **The Adventures of a Street Cat** is told across **10 chapters (story beats) × 10 levels**. Each 10 levels is a new story beat, shown as its own chapter card on the map.
- **First clear of any level unlocks its Story Page + a collectible keepsake** (100 pages, 100 collectibles; saved locally). The Win screen becomes **Story Page** on a first clear: tap it to read the illustrated page and see the collectible, then **Next Level** or **Map**. Replays earn no duplicate reward and go straight back to **Next Level**.
- **Story Book** opens at the latest unlocked page on the menu/map and lets you page backward/forward through unlocked pages only. With no pages yet it shows a friendly locked cover.
- Old saves from `v0.1.x` keep their stars, and every level with saved stars gets its matching Story Page + collectible automatically on first load.

### Timed challenges (always on)

- **Every level and Daily Tidy starts with a countdown.** The HUD leads with `time left · progress`; the title line shows the 3★ par (`Level 01 · Tidy Sort · 3★ par 0:24`). Last 10 seconds turn coral and tick once per second.
- **Run out of time and the round ends:** a gentle **Time’s up!** screen gives **Try Again** (fresh countdown) or **Map**. No stars are awarded for that attempt, and saved best stars are never removed.
- **Pause is not a free break:** the clock keeps running while Pause / Settings / Debug opened from Pause are on screen. Leaving the app with Home/backgrounding pauses the clock with the game.
- **No timer-off switch.** Settings shows a locked **Timed challenges — ON** row.

**Stars**

- **1★** finish before the countdown reaches zero.
- **2★** finish before time runs out without using any hints.
- **3★** finish before time runs out, with no hints, **and** within the level's par time.
- Daily Tidy stars are recorded per date; repeats never lower your best. A timeout awards nothing and never lowers your best.

**Daily Tidy Challenge** — seeded from the date, 3 zones from a theme pool and 9 surprise items, 50s countdown / 35s par. Completing it on consecutive days grows a streak (`last_completed`, `streak`, `best_streak`, last 90 days of history).

**Debug menu** (Settings → Debug menu, or Pause → Debug menu): Skip current level (grants 3★ and opens the win screen), Unlock all levels, Give 3★ to all, Lock all levels. Changes save immediately.

**Settings:** Sound, Music, Haptics, **Timed challenges — always ON (info row)**, Left-hand layout (mirrors the top HUD buttons on the next level), Auto-update check, Check now, Reset progress, Debug menu.

---

## 2. What is in v0.3.0

| Mode | Levels | Features |
|---|---|---|
| Tidy Sort | 40 | 6 → 30 items, 3 → 5 zones, 10 room themes (Kitchen, Bedroom, Wardrobe, Study Desk, Bathroom, Storeroom, Service Yard, Café, Vanity, Toy Room). Drag & drop, gentle bounce, slot snap, per-bin progress, hint, undo, before/after reveal. |
| Sand Block | 25 | 6×7 → 9×10 grids, 3 → 6 colours, flood-fill groups of 3+, gravity, procedural sand cover, magic sweep on deadlock (always finishable), undo, hidden reveal artwork. |
| Shelf Sort | 20 | 4×4, 4×5, 5×4 and 5×5 shelves, 3–4 types (food, books, cosmetics), verify-by-solver boards, tap-swap, match-3+, cascades, auto-shuffle + sweep deadlock protection, undo, hint, target count to win. |
| Clean Swipe | 10 | 34 → 42 procedural weighted blobs, four grime kinds, six clean base objects (helmet, bathroom, bike, boots, window, sink), brush ring + foam bursts, live % clean, rubber-stamp undo snapshots, magic sponge hint, auto-rinse final 5%. |
| Merge Room | 5 chapters (3 wishes each) | Studio, Kitchen, Bedroom, Garden and Forever Home makeovers. 5×4 board, 3 chains × 3 tiers (lamp, plant, cushion), unlimited Goodie Box (no energy/cooldowns; the level countdown still applies), merge → deliver wishes → 4-stage makeover preview, undo, hint. |

**Total: 100 levels, 10 chapters (story beats) × 10 nodes, 300 stars, 100 story pages + 100 collectibles.** All 100 levels are reachable and finishable from a fresh save in real order; every mode is reachable from the map. Every level and Daily Tidy runs on a countdown (`time_limit`) with a faster 3★ par target (`par_time`): Tidy Sort 34–116s (par 24–84s), Sand Block 45–114s (par 32–82s), Shelf Sort 48–65s (par 34–48s), Clean Swipe 42–54s (par 30–39s), Merge Room 120–146s (par 85–104s), Daily Tidy 50s (par 35s).

**v0.3.0 UI polish:** soft rounded storybook UI over the hi-bit art (Fredoka + Nunito, glossy cards/buttons, pill toggles, springy short animations, animated ambient backdrops), a live 3D hero diorama on the main menu, 10 chapter scrapbook themes for the Story Book, camera-notch safe areas, foil confetti and staged win/reward reveals. All three cats are girls; story copy uses she/her throughout.

**Flow:** Splash → Main Menu (live 3D hero diorama you can drag to tilt) → House Map (10 themed scrapbook chapter cards, 10 level nodes each) → Play → Win overlay (celebration, star pops, foil confetti, before/after slider) → **Story Page reward** on first clear (chapter-themed scrapbook page, illustration, prose, collectible keepsake) → Next Level / Story Book / Map → save/load → settings → daily → debug.

**Save data:** `user://cat_chaos_save.json` (local only, with `.backup.json` fallback). Contains `stars`, `settings`, `daily`, `story_pages`, `collectibles`, `intro_seen`. Writes on every change and on pause/close. No account, chat, analytics, ads, or tracking. The only network use is the GitHub update check/download described below.

---

## 3. Art direction + asset status

Hi-bit 16-bit pixel art for the game world: crisp visible pixels, rich 32-colour palette, stepped deep-plum outlines, warm lamplit rooms. **UI layer (UI polish pass):** soft rounded storybook design — **Fredoka** display type + **Nunito** body type, cream cards and buttons with gloss, lip and soft shadows, pill toggles, animated backdrops (drifting bokeh, sparkles, floating paws), springy 0.2–0.4 s animations, and a 960×640 **SubViewport 3D diorama** on the main menu (parallax art planes + lit 3D yarn ball, extruded stars and glossy hearts; drag to tilt). Pixel fonts Pixelify Sans + Press Start 2P remain bundled as archive only. Full rules: [`docs/design/STYLE_GUIDE.md`](docs/design/STYLE_GUIDE.md); research and 3D feasibility: [`docs/design/UI_3D_RESEARCH.md`](docs/design/UI_3D_RESEARCH.md).

**Story Book variety:** each of the 10 chapters has its own theme in `data/story.json` — paper tint, accent, deep/soft colours, corner motif (paws, stars, moons, raindrops, hearts, leaves, confetti, dots), sticker disc and kicker. The Story Book adds washi tape, a polaroid-style art frame, a paper text card, a keepsake collectible card, a 10-dot chapter strip + overall book progress bar and a page-turn settle animation. The map chapter cards reuse the same theme.

**Camera-notch safe areas:** on Android/iOS the UI reads `DisplayServer.get_display_safe_area()` and shifts HUD, titles, cards and overlays below the camera cutout / status bar (`UI.safe_top`, `UI.fit_safe()`, `UI.v_extra()` uses only the usable height between insets). Full-screen dims and backdrops stay edge-to-edge. Desktop QA simulates a cutout with `--safe-top=110 --safe-bottom=48`.

**Gemini full art pass (generated in Kevyn's Chrome via gemini.google.com, then cropped/chroma-keyed, 32-colour quantised and pixel-grid down/upscaled by `tools/process_art_v2.py`):**

| Group | Manifest entries | Gemini-active | Notes |
|---|---|---|---|
| Cats, logo, menu hero room, celebration | 6 | 6 | Original approved key art (cached from v0.1.0; never redesigned) |
| Story illustrations (cover + 10 chapters) | 11 | 11 | Generated on the three approved cat references |
| Room backgrounds (Tidy Sort) | 9 | 9 | 1008×820, inner frame trimmed, 3× pixel grid |
| Tidy + Shelf item icons | 140 | 140 | 8× 4×4 chroma-keyed sheets + 1× 4×3 shelf sheet |
| Sand block tiles | 6 | 6 | 3×2 chroma-keyed sheet, 160×160 |
| Clean Swipe base objects | 6 | 6 | 900×900 transparent, custom hatched per object |
| Merge Room items | 9 | 9 | 3×3 chroma-keyed sheet, 256×256 |
| Merge Room final makeovers (`*_3`) | 5 | 5 | 960×460 final stage art for all 5 chapters |
| Reveals (derived cat reveals + gem + cake) | 5 | 5 | 3 derived from approved cats + 2 Gemini pictures |
| UI icons | 27 | 26 | 1× `ui_mode_shelf` stays on the hi-bit vector fallback (Gemini's shelf lost its thin books under chroma key) |
| Merge Room earlier stages (`*_0`, `*_1`, `*_2`) | 15 | 0 | Intentional hi-bit pixel vector stage previews (empty → partial makeover) |

**Result: 223 of 239 manifest assets are Gemini or derived-Gemini art**; the 16 non-Gemini entries are the 15 earlier makeover-stage previews and the 1 shelf UI icon, all proper hi-bit pixel art. See `assets/asset_manifest.json` / `docs/design/ASSET_MANIFEST.md` for every entry's active path, size and prompt id.

- **Prompts + outputs:** [`assets/prompts.md`](assets/prompts.md), job lists in `tools/`, raw outputs archived under `assets/gemini/raw/` (excluded from the APK via `.gdignore`).
- **Manifest:** [`assets/asset_manifest.json`](assets/asset_manifest.json) / [`docs/design/ASSET_MANIFEST.md`](docs/design/ASSET_MANIFEST.md). The game always reads each entry's `active` path.
- **Swap art without touching code:** drop the final PNG at its `assets/gemini/...` target with the listed size, then run `python3 tools/apply_assets.py`. It validates sizes and flips `active` + `status`.

---

## 4. Auto-update + GitHub releases

The app checks the public GitHub Releases feed (`kevinwithay/cat-chaos-cleanup`) shortly after launch when **Auto-update check** is on (default ON) and also from **Settings → Check**.

1. `Updater` (autoload) GETs the releases feed, picks the newest non-draft release that has a `.apk` asset, and compares its version with the installed `application/config/version`.
2. If newer, the **Update available!** rounded prompt appears over the menu/map with the release notes.
3. **Update now** downloads the APK into `user://updates/` inside the app with a visible progress bar, then calls `OS.shell_open(absolute_apk_path)`. Android's package installer asks to update the app.
4. **Later** closes the prompt for this launch. Settings → **Check** asks again on demand.
5. Download URLs are restricted to `https://github.com/kevinwithay/cat-chaos-cleanup/releases/download/...`. No other network requests exist.

> The APK is signed with the local Android debug keystore so sideload updates work. Updates require the same signing key as the installed app. Release notes are truncated in the in-app prompt (~300 chars), so `docs/releases/*.md` starts with short bullets.

**Shipping the next version**

1. Bump `application/config/version` in `project.godot` and `version/name` + `version/code` in `export_presets.cfg`.
2. Build: `godot --headless --path . --import && godot --headless --path . --export-release Android release/CatChaosCleanup-M0.apk`.
3. Commit + push, then `./tools/github_release.sh vX.Y.Z release/CatChaosCleanup-M0.apk docs/releases/vX.Y.Z.md`.

---

## 5. Project layout

```
Cat Chaos Cleanup/
├─ project.godot, export_presets.cfg, icon.png
├─ scenes/main.tscn                  # single root Control -> scripts/app.gd
├─ scripts/
│  ├─ app.gd                         # navigation, overlays, story reward flow, toasts, back handling, updater prompts
│  ├─ autoplay.gd                    # headless smoke test + screenshot capture driver
│  ├─ autoload/ assets.gd game_state.gd audio.gd updater.gd ui.gd
│  ├─ modes/ base_mode.gd tidy_sort.gd tidy_zone_card.gd sand_block.gd shelf_sort.gd
│  │         clean_canvas.gd clean_swipe.gd merge_room.gd
│  ├─ screens/ splash_screen.gd main_menu.gd level_map.gd win_overlay.gd pause_overlay.gd
│  │            settings_overlay.gd debug_overlay.gd confirm_overlay.gd howto_overlay.gd update_overlay.gd
│  │            time_up_overlay.gd story_overlay.gd
│  └─ ui/ card.gd effects_layer.gd ba_slider.gd toggle_switch.gd level_node.gd
│         cozy_backdrop.gd          # animated ambient backdrops (bokeh, sparkles, paws)
│         hero_diorama.gd            # 960x640 SubViewport 3D menu diorama (stage, cats, yarn, stars, hearts)
├─ data/levels.json                  # 100 levels, 10 chapters, daily pools, star rules (data-driven)
├─ data/story.json                   # "The Adventures of a Street Cat": 10 chapters, 100 pages, 100 collectibles
├─ assets/
│  ├─ asset_manifest.json            # id -> active / placeholder / gemini / size / status / prompt id
│  ├─ gemini/ (+ raw/, rooms/, items/, sand/, clean/, ui/, merge/, story/, reveals/)
│  ├─ placeholders/                  # hi-bit pixel fallbacks, same paths + sizes as final slots
│  ├─ prompts.md, audio/, fonts/
├─ tools/                            # build_data.py, build_campaign.py, build_story.py, gen_placeholders.py,
│                                    # gen_audio.py, process_gemini.py, process_art_v2.py, gemini_run.py,
│                                    # apply_assets.py, build_prompts.py, build_contact_sheet.py, vector_art.py
├─ docs/design/                      # STYLE_GUIDE.md, UI_3D_RESEARCH.md, contact_sheet_M0.png, ASSET_MANIFEST.md,
│                                    # tall_layout/, notch_layout/, android/
├─ docs/releases/v0.2.0-m0.md        # previous release notes
├─ docs/releases/v0.3.0-m0.md        # v0.3.0 release notes (UI polish + 3D menu)
├─ screenshots/                      # 01–29 numbered captures + story_theme_* scrapbook captures
└─ release/CatChaosCleanup-M0.apk
```

**Adding/changing levels = data, not code.** `data/levels.json` drives order, chapters, unlocks, titles, timers and each mode's config. `tools/build_data.py` is the source of truth for the original 21 levels; `tools/build_campaign.py` rebuilds that base and expands it to the verified 100-level campaign (shelf boards generated and solved by DFS before being written); `tools/build_story.py` writes `data/story.json`.

---

## 6. Verification

- **Headless self-test** — `godot --headless --path . -- --fresh-save --test-save --no-update-check --autoplay=smoke` → **1314 checks passed, 0 failed, 0 script errors** (see `docs/TEST_REPORT.md`): locked Story Book state + back close; all 100 levels played in real order with real mode logic under the countdown; each first clear opens the Win overlay with **Story Page**, opens the illustrated reward card with the right page/collectible, blocks paging past the newest unlocked page, closes the Story Book back to the reward, and continues to the next level; all 10 chapter story beats reached; 300 stars, 100 story pages + 100 collectibles saved and reloaded; Story Book paging at page 100; Daily Tidy + streak; hint + undo (2★); star matrix; pause lets the clock run; timeout while paused never removes stars; restart confirm; Android back debounce; quit-to-map; settings persistence; left-hand layout; debug actions; updater semver + release picker. **New in the UI pass:** 3D hero diorama nodes (own 960×640 SubViewport world, camera, yarn ball, ≥6 3D tokens) and drag-to-tilt exist on the menu; notch-safe helper shifts content but not full-screen dims; stacked overlays keep their z-order (Settings → Debug); all 10 story chapters carry distinct theme blocks; 0 he/him/his pronouns across all 100 story pages.
- **Screenshot run** — `godot --path . --resolution 540x960 -- --fresh-save --test-save --no-update-check --autoplay=screens` captured 29 states including `28_story_reward.png` and `29_story_book.png`; story theme run `--autoplay=storys` captured 5 pages across chapters 1, 3, 5, 7, 10 and checked Prev paging; tall-phone layout captured at 1080×2340 logical (`--resolution 540x1170 --autoplay=tall`), plus a simulated camera-notch run (`--safe-top=110 --safe-bottom=48`) saved in `docs/design/notch_layout/`. GL Compatibility windowed run reports `OpenGL API 4.1 Metal … Compatibility`, zero script errors; the 3D menu diorama renders in the captures.
- **Release APK (v0.3.0-m0):** `release/CatChaosCleanup-M0.apk` — 32,619,642 bytes, SHA-256 `3590e1ca…`, versionCode 5, versionName `0.3.0-m0`; built with the existing Android export preset and published on GitHub Releases with the same asset digest.
- **Android emulator (Pixel 5 AVD, Android 16 / API 36, arm64-v8a, 1080×2340):** real in-app update flows verified end-to-end: v0.1.0-m0 → v0.1.1-m0 and v0.1.1-m0 → v0.2.0-m0 (download → Android update prompt → InstallSuccess → `versionCode=4`, `0.2.0-m0`). After updating, the old save migrated to 2 / 300 ★ and Story 1 / 100; the 100-level chapter map and Story Book page 1 rendered on device (`docs/design/android/12…16_v0.2.0_*.png`), with no script errors or fatals in logcat. **v0.3.0-m0 on the same AVD:** installed over the existing save — the live 3D menu diorama, new map and chapter-themed Story Book rendered with no script errors (`docs/design/android/17_ui_polish_splash_android.png`, `18_ui_polish_menu_android.png`, `19_ui_polish_story_android.png`). The installed v0.2.0-m0 UI build detected the published `v0.3.0-m0` release through the in-app updater and began downloading with live progress (`20_v0.3.0_update_prompt.png`, `21_v0.3.0_update_progress.png`); the emulator's throttled ~0.1–0.18 MB/s link hit the 180 s download timeout before finishing, so the final APK was installed directly over it (exact release asset): versionCode 5 / `0.3.0-m0`, old save kept, 3D menu and Story Book verified (`22_v0.3.0_menu_android.png`, `23_v0.3.0_story_android.png`). **Camera-cutout emulation:** with Android's Developer Options **Tall cutout** overlay active (136 px top inset), the published v0.3.0-m0 build shifts the map header (y ≈ 184) and gameplay HUD (pause top y ≈ 170) below the cutout, with no script errors (`24_v0.3.0_cutout_map_android.png`, `25_v0.3.0_cutout_level_android.png`); a physical notched phone is still the final check. Details in `docs/TEST_REPORT.md` §9.
- **Art pass:** 223 / 239 manifest entries active from Gemini-derived art (see §3); all 100 levels solved in the smoke run with those assets active.

Known notes: APK uses the debug signing key; update install requires the “install unknown apps” confirmation on first use; no iOS/desktop packaging (Android only per brief). The 15 earlier Merge stage previews and one shelf icon stay on intentional hi-bit vector fallbacks.

---

## 7. Rebuild from scratch

```bash
# 1. Regenerate data + placeholders + audio (optional; committed outputs already exist)
python3 tools/build_campaign.py          # rebuilds 21-level base, expands to 100 levels (runs build_data + apply_assets)
python3 tools/build_story.py             # writes data/story.json (10 chapters, 100 pages, 100 collectibles)
python3 tools/gen_placeholders.py        # hi-bit fallbacks, including story art / new clean + merge stages
python3 tools/gen_audio.py
python3 tools/apply_assets.py            # flips active paths for every processed Gemini PNG
# 2. Optional: regenerate Gemini art in Chrome (needs browse relay + logged-in Gemini)
#    python3 tools/gemini_run.py jobs.json <tab>   -> writes <name>.b64 in the temp root
#    python3 tools/process_art_v2.py all            -> decodes + quantises + pixel-grid writes assets/gemini/
# 3. Import + tests (needs Godot 4.8 and the Android export template)
godot --headless --path . --import
godot --headless --path . -- --fresh-save --test-save --no-update-check --autoplay=smoke
# 4. Export the signed release APK
godot --headless --path . --export-release Android release/CatChaosCleanup-M0.apk
```

Android toolchain on this Mac: SDK at `/opt/homebrew/share/android-commandlinetools` (platforms android-36/37, build-tools 36.1.0), Temurin JDK 17 in `~/Library/Application Support/Godot/jdk17`, export templates `android_debug.apk` / `android_release.apk` in `~/Library/Application Support/Godot/export_templates/4.8.stable`, debug keystore in `~/Library/Application Support/Godot/keystores/debug.keystore`.

## 8. Credits + licences

- Game design/code/level design/story/direction: built for Kevyn (`kevinwithay`) with OpenCode, 20 Dec 2026.
- Gemini art: generated in Kevyn's Chrome via gemini.google.com (Nano Banana 3), using the approved cat sprites as references for the story illustrations; prompts and raw outputs archived in `assets/prompts.md` and `assets/gemini/raw/`.
- Fonts (active UI): **Fredoka** (display) and **Nunito** (body/caps), SIL Open Font License. **Pixelify Sans** and **Press Start 2P** remain bundled as archive; licences in `assets/fonts/OFL-*.txt`.
- All SFX + the looping music bed are synthesised locally by `tools/gen_audio.py` (no third-party samples).
- Names Kairi (blonde British Shorthair), Flash (black tortoiseshell) and Yoongi (grey tortoiseshell) are the project's own character names.

## 9. Next (after Nora's playtest)

1. Tune any timers / difficulty from her first 100-level runs (all timers are plain data in `data/levels.json`).
2. Replace the 15 earlier Merge makeover stage previews and `ui_mode_shelf` if desired.
3. Collect her feedback for the next story arc / extra chapters, outfits and room decoration rewards.
4. Physical-phone pass for v0.3.0: check the 3D menu diorama frame time and real camera-cutout insets on a notched Android phone. Fallback to the 2D hero image is a one-node swap if a low-end GPU struggles.
5. Optional 3D follow-ups using the same SubViewport pattern: 3D Merge Room makeover, rotatable 3D collectible shelf in the Story Book, 3D win-screen standees/tokens. Notes in `docs/design/UI_3D_RESEARCH.md`.
