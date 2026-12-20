# Cat Chaos Cleanup — Milestone 0 playtest build

A cosy hi-bit pixel-art tidy-up game for Nora. Three chaotic cats — **Kairi** (blonde British Shorthair), **Flash** (black tortoiseshell chaos agent) and **Yoongi** (grey tortoiseshell sleepyhead) — wreck each room; Nora tidies it with one thumb.

- **Platform:** Android (portrait), built with Godot 4.8 stable + GDScript, GL Compatibility renderer.
- **Current APK (v0.1.1-m0 Timed Challenges):** [`release/CatChaosCleanup-M0.apk`](release/CatChaosCleanup-M0.apk) (~30 MB, arm64-v8a, signed for sideload testing). First built as Milestone 0 (`v0.1.0-m0`), updated with always-on challenge countdowns.
- **Screenshots:** [`screenshots/`](screenshots) — 27 numbered 1080×1920 captures, including the countdown HUD and Time’s up screen (desktop 1080×1920 logical + tall 1080×2340 layout in `docs/design/tall_layout/`; Android emulator captures in `docs/design/android/`).
- **GitHub:** <https://github.com/kevinwithay/cat-chaos-cleanup> (public) with releases `v0.1.1-m0` (current) and `v0.1.0-m0`.
- **Playtest status:** Milestone 0 complete + Timed Challenges update ready for Nora to play. Full 100-level / asset-pass build waits for her feedback.

---

## 1. How to play (controls)

One thumb, a countdown on every challenge, no energy, no paywalls, no forced ads.

| Action | Touch |
|---|---|
| Drag an item to its bin (Tidy Sort) | Touch and drag the item onto the matching bin; release. Wrong bin = gentle bounce back + soft thud. |
| Dig sand (Sand Block) | Tap a block that touches 2+ same-colour blocks (3+ group) to clear them; blocks above fall down. Tap a group under 3 = gentle wiggle. |
| Swap shelf items (Shelf Sort) | Tap one item, tap another. Match 3+ in a row/column to clear them. Cascades fall automatically. |
| Scrub clean (Clean Swipe) | Rub a finger over mud/soap/dust blobs. Foam bursts when a blob pops. Reach 95% and the rest rinses itself. |
| Merge room (Merge Room) | Tap **Open Goodie Box** for new tier-1 items, tap two identical items to merge them up a tier, deliver the three wishes to finish the studio makeover. |
| Hint (💡) | Top HUD. Unlimited; plays one helpful move. |
| Undo (↶) | Top HUD. Reverts the last placement / clear / swap / scrub stroke / merge. |
| Restart (↻) | Top HUD. Asks before restarting; stars are safe. |
| Pause | Top-left button or Android Back. Resume / Restart / Settings / Quit to Map / Debug. The countdown keeps running while Pause is open, so pausing is not a free break. |
| Settings | Menu gear or pause → Settings. |

**Timed challenges (v0.1.1-m0)**

- **Every level and Daily Tidy starts with a countdown.** The HUD shows `time left · progress`; the title line shows the 3★ par time. Time limits are tuned to keep it challenging: Tidy Sort 34–85s (6–20 items), Sand Block 45–110s, Shelf Sort 48–65s, Clean Swipe 42/52s, Merge Room 120s, Daily Tidy 50s. Times live in `data/levels.json` (`time_limit`, `par_time`).
- **Run out of time and the round ends:** a gentle **Time’s up!** screen gives **Try Again** or **Map**. No stars are awarded for that attempt, and your saved best stars are never removed.
- **The clock keeps running while Pause (or Settings/Debug opened from Pause) is on screen.** Leaving the app with Home/backgrounding pauses the clock along with the game.
- **Last 10 seconds:** the countdown text turns coral and ticks each second.

**Stars**

- **1★** finish before the countdown reaches zero.
- **2★** finish before time runs out without using any hints.
- **3★** finish before time runs out, with no hints, **and** within the level's par time.
- Daily Tidy stars are recorded per date; repeats never lower your best. A timeout awards nothing and never lowers your best.

**Daily Tidy Challenge** — seeded from the date, 3 rooms from a theme pool and 9 surprise items. Completing it on consecutive days grows a streak (`last_completed`, `streak`, `best_streak`, last 90 days of history).

**Debug menu** (Settings → Debug menu, or Pause → Debug menu): Skip current level (grants 3★ and opens the win screen), Unlock all levels, Give 3★ to all, Lock all levels. Changes save immediately.

**Settings:** Sound, Music, Haptics, **Timed challenges — always ON (info row, no off switch)**, Left-hand layout (mirrors the top HUD buttons on the next level), Auto-update check, Check now, Reset progress, Debug menu.

---

## 2. What is in Milestone 0

| Mode | M0 levels | Where in the house path | M0 features |
|---|---|---|---|
| Tidy Sort | 10 | Kitchen 1, 2; Bedroom 4; Wardrobe 6; Study 9; Bathroom 11; Storeroom 13; Yard 15; Café 17; Vanity 18 | 6 → 20 items, 3 → 5 zones, drag & drop, decoy-free gentle bounce, slot snap, per-zone progress, unlimited hint, undo, before/after bin tray reveal |
| Sand Block | 5 | Bedroom 5; Bathroom 10; Storeroom 14; Studio 19, 21 | 6×7 → 9×10 grids, 3 → 6 colours, flood-fill groups of 3+, gravity, procedural sand-sheet cover so the picture stays hidden, magic sweep on deadlock (always finishable), undo, hidden reveal artwork |
| Shelf Sort | 3 | Kitchen 3; Study 7; Café 16 | 4×4 and 4×5 shelves, 3–4 types (food, books, cosmetics), verify-by-solver generated boards, tap-swap, match-3+, gravity + cascades, auto-shuffle deadlock protection, undo, hint, target count to win |
| Clean Swipe | 2 | Study 8 (Helmet Splash); Bathroom 12 (Sparkle Bathroom) | 34 / 42 procedural weighted blobs, four grime kinds, brush ring + foam bursts, live % clean, rubber-stamp undo snapshots, magic sponge hint, auto-rinse final 5% |
| Merge Room | 1 chapter (3 wishes) | Studio 20 | 5×4 board, 3 chains × 3 tiers (lamp, plant, cushion), unlimited Goodie Box (no energy or generator cooldowns; the level countdown still applies), merge → deliver wishes → 4-stage studio makeover preview, undo, hint, before/after preview reveal |

**Total: 21 levels, 7 chapters × 3 nodes, 63 stars.** All 21 levels are reachable and finishable from a fresh save in real order; every mode is reachable from the house map. Every level and Daily Tidy runs on a countdown (`time_limit`) with a faster 3★ par target (`par_time`).

**Flow:** Splash → Main menu → Level map → Play → Win overlay (celebration art, star pops, before/after slider, Next Level / Replay / Map) → next level unlocks → save/load → settings → daily → debug.

**Save data:** `user://cat_chaos_save.json` (local only, with `.backup.json` fallback). Contains `stars`, `settings`, `daily`, `intro_seen`. Writes on every change and on pause/close. No account, chat, analytics, ads, or tracking. The only network use is the GitHub update check/download described below.

---

## 3. Art direction + asset status

The look pivoted to **hi-bit 16-bit pixel art** after Kevyn's feedback: crisp pixels, rich 32-colour palette, 3-tone shading, stepped deep-plum outlines, chamfered pixel windows, banded dithered backdrops, pixel fonts (Pixelify Sans + Press Start 2P). Full rules: [`docs/design/STYLE_GUIDE.md`](docs/design/STYLE_GUIDE.md).

**Gemini-generated key art (live in the build, generated in Kevyn's Chrome via gemini.google.com after direct API quota was exhausted):**

| Asset | Manifest id | Final file |
|---|---|---|
| Kairi hero sprite (pixel art) | `cat_kairi` | `assets/gemini/cat_kairi.png` |
| Flash hero sprite | `cat_flash` | `assets/gemini/cat_flash.png` |
| Yoongi hero sprite | `cat_yoongi` | `assets/gemini/cat_yoongi.png` |
| Logo wordmark “Cat Chaos Cleanup” | `logo_title` | `assets/gemini/logo_title.png` |
| Hero messy living room (menu) | `bg_hero_room` | `assets/gemini/bg_hero_room.png` |
| Level-complete celebration (“Hooray!”) | `art_celebration` | `assets/gemini/art_celebration.png` |
| Sand reveal pictures (derived from the cats) | `reveal_kairi`, `reveal_yoongi`, `reveal_flash` | `assets/gemini/reveals/…` |

**Still hand-built hi-bit pixel placeholders (198 assets, same relative paths + exact manifest sizes as their future Gemini replacements):** 9 Tidy room backgrounds, 140 item tiles (128 Tidy + 12 Shelf), 6 sand block tiles, 2 other Sand reveals (gem, cake), 2 Clean Swipe base objects (helmet, bathroom), 9 Merge items, 4 Merge studio stages, 26 UI icons. Every placeholder is a proper pixel asset, clearly labelled where relevant.

- **Approval sheet:** [`docs/design/contact_sheet_M0.png`](docs/design/contact_sheet_M0.png) — approve the three locked cat designs + logo before any further packs are generated.
- **Prompt log + outputs:** [`assets/prompts.md`](assets/prompts.md) — exact prompts P01–P06 used (and their Gemini downloads), plus ready prompt templates for every remaining room, item set, Clean object, Merge stage and icon.
- **Manifest:** [`assets/asset_manifest.json`](assets/asset_manifest.json) / [`docs/design/ASSET_MANIFEST.md`](docs/design/ASSET_MANIFEST.md) — the game always reads each entry's `active` path.
- **Swap art without touching code:** drop the final PNG at its `assets/gemini/...` target with the listed size, then run `python3 tools/apply_assets.py`. It validates sizes and flips `active` + `status`.
- **Raw Gemini downloads:** `assets/gemini/raw/*_raw.jpg` (excluded from the APK via `.gdignore`), processed by `python3 tools/process_gemini.py`.

---

## 4. Auto-update + GitHub releases

The app checks the public GitHub Releases feed (`kevinwithay/cat-chaos-cleanup`) shortly after launch when **Auto-update check** is on (default ON) and also from **Settings → Check**.

1. `Updater` (autoload) GETs the releases feed, picks the newest non-draft release that has a `.apk` asset, and compares its version with the installed `application/config/version`.
2. If newer, the **Update available!** pixel prompt appears over the menu/map with the release notes.
3. **Update now** downloads the APK into `user://updates/` inside the app with a visible progress bar, then calls `OS.shell_open(absolute_apk_path)`. Godot's Android runtime exposes the file through its FileProvider and Android's package installer asks to update the app (first time may ask to allow installs from Cat Chaos Cleanup).
4. **Later** closes the prompt for this launch. Settings → **Check** asks again on demand.
5. Download URLs are restricted to `https://github.com/kevinwithay/cat-chaos-cleanup/releases/download/...`. No other network requests exist.

> The APK is signed with the local Android debug keystore so sideload updates work now. For a wider release, swap in Kevyn's release keystore in `export_presets.cfg` — updates require the same signing key as the installed app.

**Shipping the next version**

1. Bump `application/config/version` in `project.godot` and `version/name` + `version/code` in `export_presets.cfg`.
2. Build: `godot --headless --path . --import && godot --headless --path . --export-release Android release/CatChaosCleanup-M0.apk` (rename per version).
3. Commit + tag, then:
   ```bash
   gh release create vX.Y.Z release/<apk> --repo kevinwithay/cat-chaos-cleanup \
     --title "Cat Chaos Cleanup vX.Y.Z" --notes "What's new…"
   ```
   Installed copies find the release on their next launch (or Settings → Check) and update in-app.

GitHub repo setup lives in `tools/github_release.sh` (placeholder-safe helper; see the handoff notes for the exact commands used).

---

## 5. Project layout

```
Cat Chaos Cleanup/
├─ project.godot, export_presets.cfg, icon.png
├─ scenes/main.tscn                  # single root Control -> scripts/app.gd
├─ scripts/
│  ├─ app.gd                         # navigation, overlays, toasts, back handling, updater prompts
│  ├─ autoplay.gd                    # headless smoke test + screenshot capture driver
│  ├─ autoload/ assets.gd game_state.gd audio.gd updater.gd ui.gd
│  ├─ modes/ base_mode.gd tidy_sort.gd tidy_zone_card.gd sand_block.gd shelf_sort.gd
│  │         clean_canvas.gd clean_swipe.gd merge_room.gd
│  ├─ screens/ splash_screen.gd main_menu.gd level_map.gd win_overlay.gd pause_overlay.gd
│  │            settings_overlay.gd debug_overlay.gd confirm_overlay.gd howto_overlay.gd update_overlay.gd
│  └─ ui/ card.gd effects_layer.gd ba_slider.gd toggle_switch.gd level_node.gd
├─ data/levels.json                  # 21 levels, 7 chapters, daily pools, star rules (data-driven)
├─ assets/
│  ├─ asset_manifest.json            # id -> active / placeholder / gemini / size / status / prompt id
│  ├─ gemini/ (+ raw/, reveals/)     # final Gemini art active in the build
│  ├─ placeholders/                  # 198 pixel placeholders, same paths + sizes as final slots
│  ├─ prompts.md, audio/, fonts/
├─ tools/                            # build_data.py, gen_placeholders.py, gen_audio.py,
│                                    # process_gemini.py, apply_assets.py, build_prompts.py,
│                                    # build_contact_sheet.py, vector_art.py
├─ docs/design/                      # STYLE_GUIDE.md, contact_sheet_M0.png, ASSET_MANIFEST.md
├─ screenshots/                      # 01–27 numbered captures
└─ release/CatChaosCleanup-M0.apk
```

**Adding levels = data, not code.** `data/levels.json` drives order, chapters, unlocks, titles, star par times, and each mode's config (zones/items, sand grids, shelf grids, clean blobs, merge chains/goals). `tools/build_data.py` is the source of truth that generated the M0 JSON and manifest; shelf boards were verified by a DFS solver before being written.

---

## 6. Verification

- **Headless self-test** — `godot --headless --path . -- --fresh-save --test-save --no-update-check --autoplay=smoke` → **217 checks passed, 0 failed, 0 script errors** (see `docs/TEST_REPORT.md`): countdown limits loaded, timeout opens Time’s up with zero stars, Try Again starts a fresh countdown, timeout while paused closes Pause and never removes saved best stars; full 21-level progression in true house order with real mode logic under the tightened timers; Next Level flow; 3★ each; save/reload; Daily Tidy + streak; hint + undo (2★); new star matrix (no hints + under par = 3, hint or over par = 2, both = 1, timed out = 0); pause lets the clock run; restart confirm; Android back debounce; quit-to-map; settings persistence; left-hand layout; all debug actions; updater semver + release picker.
- **Screenshot run** — `godot --path . --resolution 540x960 -- --fresh-save --test-save --no-update-check --autoplay=screens` captured 27 states (including `27_times_up.png`); 1080×1920 logical, upscaled 2× from the 540×960 window. Layout was also captured at 1080×2340 logical (`--resolution 432x936 --autoplay=tall`) for the tall-phone layout.
- **Android emulator (Pixel 5 AVD, Android 16 / API 36, arm64-v8a, 1080×2340):** release APK installed and launched, full-screen layout fills 1080×2340 with no black bars, real adb touch drag placed Cheese into Fridge, wrong-zone drag bounced back, undo worked, unlimited hints completed the level to a 2★ win overlay, Next Level opened Fridge Fiesta, Home + relaunch resumed cleanly, no fatal/log errors. Android Back opening Pause was verified after adding a 320 ms debounce for the duplicate back notification.
- **Updater:** release feed + APK flow verified on the emulator with an older-version test build (see `docs/TEST_REPORT.md`).

Known issues / notes are listed in `docs/TEST_REPORT.md` and the handoff message: the 198 placeholders are intentional until the Gemini asset pass; APK uses the debug signing key; update install requires the “install unknown apps” confirmation on first use; no iOS/desktop packaging is in scope (Android only per brief).

---

## 7. Rebuild from scratch

```bash
# 1. Regenerate data + placeholders + audio (optional; committed outputs already exist)
python3 tools/build_data.py
python3 tools/gen_placeholders.py
python3 tools/gen_audio.py
python3 tools/apply_assets.py
# 2. Import + run tests (needs Godot 4.8 and the Android export template)
godot --headless --path . --import
godot --headless --path . -- --fresh-save --test-save --no-update-check --autoplay=smoke
# 3. Export the signed release APK
godot --headless --path . --export-release Android release/CatChaosCleanup-M0.apk
```

Android toolchain on this Mac: SDK at `/opt/homebrew/share/android-commandlinetools` (platforms android-36/37, build-tools 36.1.0 installed for Godot), Temurin JDK 17 in `~/Library/Application Support/Godot/jdk17`, export templates `android_debug.apk` / `android_release.apk` in `~/Library/Application Support/Godot/export_templates/4.8.stable`, debug keystore in `~/Library/Application Support/Godot/keystores/debug.keystore`.

## 8. Credits + licences

- Game design/code/placeholder pixel art: built for Kevyn (`kevinwithay`) with OpenCode, 20 Dec 2026.
- Gemini key art: generated in Kevyn's Chrome via gemini.google.com; prompts and raw outputs archived in `assets/prompts.md` and `assets/gemini/raw/`.
- Fonts: **Pixelify Sans** and **Press Start 2P**, SIL Open Font License (licence texts in `assets/fonts/OFL-*.txt`).
- All SFX + the looping music bed are synthesised locally by `tools/gen_audio.py` (no third-party samples).
- Names Kairi (blonde British Shorthair), Flash (black tortoiseshell) and Yoongi (grey tortoiseshell) are the project's own character names.

## 9. Next milestones (after playtest feedback)

1. **Asset pass (after contact-sheet approval):** generate the remaining rooms, item sets, sand blocks, reveals, Clean objects, Merge items/stages and optional icons with Gemini (in Chrome, same prompts/style), replace placeholders via `apply_assets.py`, re-capture the contact sheet.
2. **Full build:** scale to 100+ levels using the data templates (40 Tidy Sort, 25 Sand Block, 20 Shelf Sort, 10 Clean Swipe, 5 Merge Room chapters + daily pool expansion), add room unlocks/cosmetics/wallpapers/furniture rewards, multi-pose cat art, deeper SFX pass, final APK + release notes.
