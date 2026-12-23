# Test Report — Cat Chaos Cleanup Milestone 0

Date: 20 Dec 2026 (Asia/Singapore) · Build: `0.1.0-m0` (versionCode 2) · Engine: Godot 4.8.stable · Device: Android 16 (API 36) Pixel 5 AVD, 1080×2340, arm64-v8a.

## 1. Automated headless self-test — PASS

Command:

```bash
godot --headless --path . -- --fresh-save --test-save --no-update-check --autoplay=smoke
```

**Result: `SMOKE_RESULT passed=207 failed=0` → `SMOKE_OK`**, exit code 0, zero script/parse errors in the run (only Godot's benign "resources still in use at exit" after forced quit in test mode).

What it exercises with real gameplay code (not fakes):

| Area | Checks |
|---|---|
| Boot | Splash auto-advances to Main Menu; save file created locally; 6 Gemini key-art manifest paths active; 21 levels loaded |
| Full 21-level progression in true house order | Every level unlocks in sequence, starts, is solved with the actual mode logic, produces the win overlay with 3★, saves 3★, unlocks the next level; Next Level button launches the next level id (20 transitions); all 63★ collected |
| Save / reload | Stars, daily history and settings written to JSON; `reload_save_from_disk` preserves 63★ and all toggles |
| Daily Tidy | Starts as a seeded Tidy Sort with 6+ items, first clear saves today's 3★ and starts streak=1; simulated 2-day streak ending yesterday increments to 3 on today's first clear; `daily_new` flagged |
| Hints + undo | Tidy hint places one item, undo returns it, hint-only run completes with 2★, replay does not lower the saved 3★ |
| Star rules | Timer off: no hints=3, hints=2; timer on: under par=3 even with hints, over par no hints=2, over par with hint=1 |
| Pause / resume / restart / back | Pause freezes timer, resume unfreezes, restart asks confirm and builds fresh unfinished level, duplicate Android back notification debounced, second back press resumes, quit to map leaves clean state, levels build with left-hand HUD |
| Settings | Overlay opens/closes; sound, music, haptics, challenge timer, left-hand and update-check toggles persist across reload; defaults restored |
| Debug menu | Lock all clears stars and locks, unlock all sets 1★ everywhere and unlocks last level, give 3★ maxes all, skip current level opens win overlay, map refresh |
| Updater logic (offline) | semver comparisons (`0.2.0 > 0.1.0-m0`, equal not newer, release > prerelease, later prerelease newer, old prerelease not newer than release); release picker skips drafts, requires APK asset from the repo download prefix |
| Updater preview screenshot | `26_update.png` generated from a mock newer release |

## 2. Desktop screenshot run — PASS

```bash
godot --path . --resolution 540x960 --position 80,40 -- --fresh-save --test-save --no-update-check --autoplay=screens
```

- 26 captures written to `screenshots/01_splash.png … 26_update.png` at 1080×1920 (rendered 540×960, 2× pixel upscale for the report).
- Tall-phone layout run: `godot --path . --resolution 432x936 -- --fresh-save --test-save --no-update-check --autoplay=tall` → 6 captures at 1080×2340 stored in `docs/design/tall_layout/` (menu, map, sand, win, settings, how-to). Confirms `stretch/aspect=expand` centring and full-background fill; no black bars or clipped content.
- Both runs had zero script errors (only forced-quit resource notice).

## 3. Android device checks — PASS

APK: `release/CatChaosCleanup-M0.apk` · 30,992,355 bytes · SHA-256 `9a51a385daa17f27174910b88341bb48b9c63c17c30a94ff786a17f8074e99bf` · permissions: INTERNET, VIBRATE, REQUEST_INSTALL_PACKAGES (the updater is the only network use).

Checks performed on the Android 16 emulator (`cat_chaos_test`, 1080×2340):

- **Install + launch:** `adb install -r` succeeds; Cold start reaches menu in under 4 s on software-rendered emulator; no fatal exceptions.
- **Full-screen/tall layout:** screenshot shows full 1080×2340 fill with menu stack centred (no letterbox bars); tall overlay screenshots confirm centred panels. Earlier 16:9 letterbox black bar was fixed by switching to `expand` + dynamic `UI.H`.
- **Real touch input (adb touch/drag):**
  - `input tap` PLAY → map; tap level 1 node → Kitchen Warm-up starts.
  - `input swipe` Cheese → Fridge bin: item snaps in, counter 1/3, progress 1/6, Undo enables.
  - Wrong-zone drag (Plate → Pantry): bounces home, no penalty, no progress change.
  - Top HUD Undo tap restores state; six Hint taps complete the level; win overlay shows 2★ (hint used) + one empty star, info text, before/after slider.
  - Tap Next Level → Fridge Fiesta (level 2) starts with 9 items.
- **Android Back:** duplicate `GO_BACK_REQUEST` notifications observed in logcat (received twice within 1 ms); 320 ms debounce added. Subsequent test: Back opens Pause, Back again resumes; Pause → Quit to Map works.
- **Home / resume:** Home + relaunch returns to the game with saved progress; no crash.
- **Lifecycle / logs:** zero Godot script errors or FATAL EXCEPTION lines in logcat during the run.

Screenshots saved in `docs/design/android/`:
- `01_android_menu.png` — menu after update, 1080×2340, v0.1.0-m0, 2/63★ kept.
- `02_android_tidy_drag.png` — real drag placed Cheese in Fridge.
- `03_android_win.png` — 2★ win overlay after hints (before/after slider filled from real device frames).
- `04_android_install_unknown_sources.png` — first-time Android "Install unknown apps" settings page for Cat Chaos Cleanup.
- `05_android_confirm_update.png` — Android package installer asking "Do you want to update this app?".
- `06_android_update_success.png` — installer success screen (emulator capture) before relaunch.
- `07_android_pause_back.png` — final release APK (`9a51a385…`): Android Back opens the Pause overlay (debounce confirmed on device).

## 4. In-app auto-update end-to-end — PASS (real GitHub release)

Setup: public repo `kevinwithay/cat-chaos-cleanup`; release `v0.1.0-m0` with `CatChaosCleanup-M0.apk` (versionCode 2). For testing, a build with the same package/signature but version `0.0.9-m0` (versionCode 1) was installed on the emulator.

Observed sequence:

1. Test build launched, auto-check (1 s after boot, setting ON) called the GitHub releases API.
2. **Update available!** overlay opened automatically over the menu, showing `Version v0.1.0-m0 is ready to install` and cleaned release-notes summary. (First raw run exposed markdown overflow; notes are now stripped/truncated and clipped.)
3. Tapped **Update now** → in-app download ran with live progress (`Downloading update… 7.7 / 29.6 MB`, 26%, buttons disabled). Emulator network took ~65 s for ~30 MB.
4. On completion Godot's FileProvider opened Android's package installer for the downloaded APK. First attempt showed the expected Android security dialog (`For your security, your phone currently isn't allowed to install unknown apps from this source`).
5. Tapped SETTINGS → enabled **Allow from this source** for Cat Chaos Cleanup → returned/relaunched the pending update (an "Install update" / "Update v0.1.0-m0" button stays available in the app for a downloaded update).
6. Package installer displayed **Do you want to update this app?** → tapped UPDATE → **InstallSuccess**; `dumpsys package` reports `versionCode=2`, `versionName=0.1.0-m0`.
7. Relaunched the updated app: menu footer reads `v0.1.0-m0`; saved stars (2/63) preserved; no update prompt (already current).
8. Rebuilt the final release with the notes/pill refinements (`SHA-256 9a51a385…`), re-uploaded the asset + notes, reinstalled on the emulator and re-verified Android Back → Pause (`07_android_pause_back.png`).

Notes / limits:
- First update install always requires the user to allow "install unknown apps" for Cat Chaos Cleanup (Android 8+ rule); this is the system security confirmation, not a bug.
- The release APK is signed with the local debug keystore so self-updates work now. A different keystore later means a one-time manual reinstall.
- Update download over very slow connections has a 180 s timeout; the error message asks to retry.

## 5. Fixes made during testing

- Renamed progress-refresh overrides in Tidy/Shelf/Merge (they shadowed a BaseMode method and recursed infinitely).
- Made before/after capture headless-safe (`RenderingServer.frame_post_draw` never fires in the dummy renderer, which stalled finishes in the self-test).
- Corrected tile/tip-card absolute positions and added opaque sand-sheet cover so the Sand Block picture stays hidden until cells clear.
- Reordered `data/levels.json` to true chapter order (levels 1–21) and made completed levels always considered unlocked for replay.
- Switched to dynamic-height layout (`stretch/aspect=expand`, `UI.H`) after the emulator exposed black letterbox bars on a 19.5:9 screen.
- Added 320 ms Android back debounce after logcat showed duplicate back notifications.
- Updater overlay: sanitize/clip release notes, avoid duplicate installer launch, keep a re-install path from the menu after enabling unknown sources.

## 6. Known issues / intentional limits (Milestone 0)

- **198 of 207 manifest assets are still hi-bit pixel placeholders** (Gemini key art + reveals are live). This is per Milestone 0 fallback, pending Kevyn/Nora contact-sheet approval and the asset pass.
- **No playtest with Nora yet** — feedback is the next gate before full build.
- **Debug-signed release APK** for sideloading; not a Play Store AAB and not using Kevyn's permanent release keystore yet.
- **Auto-update** requires internet; update check fails silently on auto (toast only for manual checks). First install of an update needs "allow from this source".
- **Update 26 screenshot** is a layout preview made with a fake release; the real prompt was separately verified on the emulator against GitHub (screenshots in `docs/design/android/`).
- `UpdateOverlay` release notes summary truncates long GitHub markdown to ~300 plain-text characters; full notes live on the GitHub release page.
- Portrait 1080-wide fixed design; tested 16:9 (1080×1920) and 19.5:9 (1080×2340); other aspect ratios use the same expand+centre logic.
- No tablet-specific layout, no iOS/desktop packaging (Android-only per brief).


## 7. v0.1.1-m0 — Timed Challenges update (20 Dec 2026) — PASS

Kevyn asked for a timer on the challenges "so she can't take her time". Implemented as real countdown deadlines on every level and Daily Tidy, always on.

- **Built:** `release/CatChaosCleanup-M0.apk` · versionName `0.1.1-m0` · versionCode 3 · 31,000,728 bytes · SHA-256 `9f355e3a69d819907e1ee87bf1d1212283d00e4ab9c5d5817b2c5a1064e9ed34` · permissions unchanged (INTERNET, VIBRATE, REQUEST_INSTALL_PACKAGES).
- **Data timings** (`data/levels.json`): Tidy Sort limits 34/44/40/55/55/55/65/70/85/78s with par 24/32/28/40/40/40/48/52/64/58s; Sand Block 45/60/75/90/110s with par 32/44/55/66/80s; Shelf Sort 48/60/65s with par 34/44/48s; Clean Swipe 42/52s with par 30/38s; Merge Room 120s with par 85s; Daily Tidy 50s with par 35s.
- **Behaviour:** countdown shown first in the progress bar (`0:34 · Tidied 3 / 8`), title line shows `3★ par 0:24`, last 10 seconds turn coral and tick softly. At zero the round ends with **Time's up!** (Try Again / Map); no stars are awarded and saved best stars are untouched. Stars: 1★ finish, +1 no hints, +1 under par. Pause/Settings/Debug do **not** stop the clock; backgrounding (Home) pauses it. Settings shows **Timed challenges — ON** as a locked info row with no off switch. Help card and Win overlay messages updated.
- **Headless self-test:** `217 passed, 0 failed`, zero script errors (`SMOKE_OK`). New checks: limits load from data, timeout at zero, Time's up overlay opens, zero stars on timeout, Try Again restarts a fresh countdown, timeout while paused closes Pause and opens Time's up, saved best stars never removed, clock advances under pause, no `challenge_timer` setting exists, new 4-case star matrix, all 21 levels still cleared under the tightened limits.
- **Screenshots:** 27 numbered captures regenerated (`screenshots/27_times_up.png` is new; gameplay shots show the countdown + par line); 6 tall 1080×2340 captures refreshed in `docs/design/tall_layout/`.
- **Retracted deadlock report:** Kevyn's Bookshelf Boogie screenshot (Tidied 10/12) was checked with the solver-style scan: the board had 6 valid swaps (e.g. Art r3c2? / Travel r2c2 swaps, Art↔Mystery columns), so no bug. Shelf Sort still has the real deadlock net: after each cascade a no-move board is reshuffled, and if no valid shuffle exists the remaining items sweep themselves and the level completes. Sand Block keeps its magic sweep. No code change was needed.
- **Auto-update + Android emulator, end-to-end (v0.1.0-m0 → v0.1.1-m0):** with the real `v0.1.0-m0` app installed on the Android 16 emulator, launch auto-check found GitHub release `v0.1.1-m0` and showed **Update available!** with the new timer notes (`docs/design/android/08_v0.1.1_update_prompt.png`). Tapped **Update now**; in-app download (~65 s) handed off to Android's installer, which asked **Do you want to update this app?** (`09_v0.1.1_confirm_update.png`; unknown-sources permission was already enabled from the earlier test). Tapped UPDATE → `dumpsys package` reports `versionCode=3 versionName=0.1.1-m0` and InstallSuccess; stars preserved.
- **Android timer proof:** launched the updated app, opened Kitchen Warm-up — HUD shows `0:33 · Tidied 0 / 6` and `Level 01 · Tidy Sort · 3★ par 0:24` (`10_v0.1.1_timer_hud.png`). Left it untouched: at zero the real **Time's up!** overlay appeared with Try Again / Map (`11_v0.1.1_times_up.png`); no script errors or fatals in logcat.
- Release asset digest on GitHub matches the local final APK (`sha256:9f355e3a…`, 31,000,728 bytes).


## 8. v0.2.0-m0 — The Adventures of a Street Cat (100 levels + full art pass, 20 Dec 2026) — PASS

Kevyn asked for the three street cats' home-finding story, a story page + collectible reward for every puzzle, a full Gemini art pass, and the full 100-level story build with new puzzles, more variations and a new story beat every 10 stages.

- **Built:** `release/CatChaosCleanup-M0.apk` · versionName `0.2.0-m0` · versionCode 4 · 32,566,062 bytes (~32.6 MB) · SHA-256 `398adb86523626ea4af3d479af5aae0e3a84b1a42f109992104ffd894a1ae493` · permissions unchanged (INTERNET, VIBRATE, REQUEST_INSTALL_PACKAGES) · same debug signing key so v0.1.x installs update in place.
- **Campaign data (`data/levels.json`):** 100 levels, 10 chapters × 10 nodes, 300 stars. Modes: Tidy Sort 40 (6 → 30 items, 3 → 5 zones, 10 room themes), Sand Block 25 (6×7 → 9×10, 3 → 6 colours, 20 generated boards), Shelf Sort 20 (4×4/4×5/5×4/5×5, 3 themes, DFS-verified boards), Clean Swipe 10 (34 → 42 blobs across 6 clean objects), Merge Room 5 chapters (Studio, Kitchen, Bedroom, Garden, Forever Home). Timers tightened/scaled: Tidy 34–116s (par 24–84s), Sand 45–114s (32–82s), Shelf 48–65s (34–48s), Clean 42–54s (30–39s), Merge 120–146s (85–104s), Daily 50s (35s).
- **Story data (`data/story.json`):** "The Adventures of a Street Cat" — 10 chapters (The Back-Alley Trio, A Window Full of Warmth, The Kitchen Heist, Bedroom Whiskers, Rain on the Roof, Café Crumbs, The Little Garden, A Door Left Open, The Night Before Home, Forever Home), 100 handwritten pages, 100 collectibles. Every level has one page + one collectible keyed to its index; each chapter is a story beat on the map.
- **Story UX wired (`app.gd`, `win_overlay.gd`, `story_overlay.gd`, `main_menu.gd`, `level_map.gd`):** Win overlay shows **Story Page** on a first clear (gold primary button) and "New story page + collectible unlocked!". It opens **Story Page Unlocked!** on top of the celebration with chapter art, page title/text, collectible card with its real item icon, **Next Level** / **Back to Map** and **Story Book**. Story Book stacks from the reward (closing returns to the reward) and opens from Main Menu / Map at the latest unlocked page; Prev/Next only move through unlocked pages; empty save shows a friendly locked cover with disabled paging. 10 chapter cards on the map show `BEAT n`, chapter art icon, subtitle, per-chapter star tally and 10 level nodes along the dotted snake trail.
- **Saves (`game_state.gd`, SAVE_VERSION 2):** adds `story_pages` + `collectibles`. Migration gives every level with existing saved stars its matching page + collectible on first load. Reset progress clears both. Daily Tidy stays a repeatable timed challenge (no story page).
- **Full Gemini art pass (`tools/gemini_run.py` + `tools/process_art_v2.py`):** 49 batches/images generated in the default Chrome profile's logged-in Gemini (Nano Banana 3), including 3 cat sprites uploaded as references for the story illustrations. Processed to exact manifest sizes with chroma key, 32-colour quantise, pixel-grid down/up-scaling. Active: 223 / 239 manifest entries — 3 cats, logo, hero room, celebration, 3 derived cat reveals, 2 new reveals (gem, cake), 9 room backgrounds, 140 item/tile icons, 6 sand blocks, 6 clean objects, 9 Merge items, 5 Merge final makeovers, 11 story illustrations, 26 UI icons. Remaining 16 on intentional hi-bit pixel vector fallbacks: 15 earlier Merge stage previews (`*_0..2`) + `ui_mode_shelf` (Gemini's thin pink books broke under chroma key).
- **Headless self-test (`--autoplay=smoke`):** **`SMOKE_RESULT passed=1306 failed=0` → `SMOKE_OK`**, exit 0, zero script errors. Covers: locked Story Book + Back close before any progress; all 100 levels unlocked/started/solved in true order with 3★ each; on EVERY first clear the Win overlay shows the Story Page button, the reward card opens with the right page index, "Story Page Unlocked!", NEW badge and collectible, chapter label + page title + collectible name match `story.json` at each of the 10 chapter starts; Story Book opens from the reward, blocks paging past the newest unlocked page, and closing returns to the reward; reward Next Level launches the exact next level id (99 transitions) and the final reward returns to the map; all 300 stars, 100 pages and 100 collectibles saved + reloaded; Story Book at page 100 pages Prev → 99 → Next → 100 with correct text; Daily Tidy + streak, hint/undo/2★, 4-case star matrix, timeout + Try Again, timeout while paused never removes stars, pause clock, restart confirm, Android back debounce, quit to map, settings persistence, left-hand layout, all debug actions, updater semver + release picker.
- **Screenshots:** 29 numbered captures regenerated in `screenshots/` with the Gemini art active (`01`–`27` plus `28_story_reward.png` and `29_story_book.png`); all 6 tall 1080×2340 captures refreshed in `docs/design/tall_layout/`; zero script errors. Fixed layout findings from the first capture pass: How-to card overflow (shortened Merge line, taller note card), Story reward title colliding with NEW badge (left-aligned title + visible NEW! text), map level-name clipping (smaller un-clipped label).
- **Manifest/docs:** `apply_assets.py` flips all processed PNGs, updates `assets/asset_manifest.json` and `docs/design/ASSET_MANIFEST.md` (223 / 239 Gemini-derived); prompts + outputs documented in `assets/prompts.md` / `docs/releases/v0.2.0-m0.md`.
- **GitHub release:** `v0.2.0-m0` published with `CatChaosCleanup-M0.apk` (32,566,062 bytes); asset digest on GitHub matches the local APK SHA-256 `398adb86…`. Auto-update picks it from `v0.1.1-m0` / `v0.1.0-m0`.
- **Android emulator, end-to-end v0.1.1-m0 → v0.2.0-m0 (same Pixel 5 AVD, Android 16, 1080×2340):** launched the installed v0.1.1-m0 app; auto-update found GitHub release `v0.2.0-m0` and showed **Update available!** with the 100-level/story notes (`docs/design/android/12_v0.2.0_update_prompt.png`). Tapped **Update now**; in-app download handed off to Android's installer confirm (`13_v0.2.0_confirm_update.png`); tapped UPDATE → `dumpsys package` reports `versionCode=4 versionName=0.2.0-m0`, InstallSuccess.
- **Android v0.2.0-m0 proof:** relaunched the updated app — menu footer shows `v0.2.0-m0`, old save migrated to **2 / 300 ★ · Story 1 / 100 pages** (`14_v0.2.0_menu_android.png`). Opened PLAY → the 10-chapter story map with Beat 1/2/3 cards, 100 nodes and migrated Level 1 ✓ / Level 2 current (`15_v0.2.0_map_android.png`). Opened Story Book from the map header → page 1 "Three Cats, One Box", chapter 1 art on the approved cats, collectible "Red Yarn Ball" ✓ (`16_v0.2.0_storybook_android.png`). No fatal exceptions or script errors in logcat.


## 9. v0.3.0-m0 — Storybook UI, 3D menu diorama, story themes, notch safe areas (20 Dec 2026) — PASS

Kevyn's feedback: the game is fun and the art looks good, but the UI still feels cheap and plain — better fonts, more animation, a less flat interface, more story variety, camera-notch safe areas, and a look at whether 3D elements are possible.

### What changed
- **Typography:** active UI now uses **Fredoka** (display/buttons/numbers) + **Nunito** (body/subtitles/caps micro-labels). Legacy `"Pixel"` / `"Press"` family names are aliases; pixel fonts remain bundled as archive only.
- **UI kit:** dimensional 9-slice cards/buttons (gradient face, top gloss, lip, soft shadow, normal/hover/pressed/disabled), pill toggles with spring knob, rounded level nodes, rounded before/after slider, foil-ribbon confetti and glowing sparkle bursts, animated ambient backgrounds (gradient, glows, bokeh, sparkles, floating paws), button hover/light-sweep and press spring, capped pop/fade entrances.
- **Screens:** menu, map, HUD, pause/settings/how-to/confirm/time-up/update/debug/win/story overlays all restyled. Story Book became a chapter-themed scrapbook; map chapter cards reuse the theme. Story Book overlay uses `z_index = 60` above reward cards so reward child z-indexes cannot bleed through.
- **3D:** `scripts/ui/hero_diorama.gd` adds a live 960×640 SubViewport/own-World3D diorama inside the rounded menu hero frame: approved hero art + three cat cutout planes at real depth, lit 3D striped yarn ball + bead strand, four extruded gold stars, two glossy hearts, warm key/fill lights, automatic sway and drag-to-tilt with ease-back. Research + feasibility notes: `docs/design/UI_3D_RESEARCH.md`.
- **Story variety + canon:** 10 chapter themes (`tint`, `accent`, `soft`, `deep`, `motif`, `sticker`, `kicker`) generated by `tools/build_story.py` and rendered as tinted paper, washi tape, polaroid art frame, sticker disc, corner motifs, rounded text paper, keepsake card, chapter dot strip + book progress bar and page-turn settle. All three cats are girls; every cat pronoun in all 100 story pages is now she/her.
- **Camera-notch safe areas:** `UI.safe_top` / `UI.safe_bottom` from `DisplayServer.get_display_safe_area()` on mobile; `UI.fit_safe()` shifts content below the cutout/status bar on every screen/overlay while full-screen dims/backdrops stay edge-to-edge; `UI.v_extra()` uses only usable height; before/after capture rects follow the HUD shift; toasts use `safe_top`. Desktop simulation via `--safe-top=110 --safe-bottom=48`.

### Automated checks
- **Headless self-test (`--autoplay=smoke`):** `SMOKE_RESULT passed=1314 failed=0` → `SMOKE_OK`, exit 0, zero script errors. Eight new checks on top of the 1306 from v0.2.0:
  1. menu builds the `HeroDiorama3D` node;
  2. its SubViewport has `own_world_3d` and size 960×640;
  3. it has a current Camera3D, a yarn ball and at least 6 floating 3D tokens;
  4. drag input updates the diorama's yaw and pitch offsets;
  5. `UI.fit_safe()` moves a label below a simulated 96 px notch but leaves a full-screen dim at y = 0;
  6. stacking Settings → Debug raises Debug's z-index above Settings and its z-indexed children;
  7. all 10 story chapters carry complete theme blocks, with ≥8 distinct accents and ≥8 distinct tints;
  8. zero matches for a case-insensitive `he|him|his|himself` regex across all 100 story pages.
- **Screens run (`--resolution 540x960 --autoplay=screens`):** all 29 numbered captures regenerated at 1080×1920; zero script errors; GL Compatibility window on this Mac reports `OpenGL API 4.1 Metal … Compatibility` and renders the 3D diorama.
- **Story theme run (`--autoplay=storys`):** unlocks all 100 pages, captures 5 chapters (1 Back-Alley paw/peach, 3 Kitchen mint, 5 Rain sky/drops, 7 Garden green/leaves, 10 Forever Home gold/confetti) as `screenshots/story_theme_*.png`, and checks Prev returns from page 100 to 99. Zero script errors.
- **Tall + notch runs (`--resolution 540x1170 --autoplay=tall`):** 7 captures at 1080×2340 in `docs/design/tall_layout/` (`tall_splash`, menu, map, sand, win, settings, how-to) and 7 with simulated 110 px top / 48 px bottom insets in `docs/design/notch_layout/` (`notch_*.png`). Confirms the splash cat-bob bug found on the Android tall screen was fixed (cat bobbing now starts after the safe-area/centring shift); all HUD/title/card content stays clear of the simulated cutout and bottom bar.

### Release build + Android checks
- **Version bump:** `project.godot` `application/config/version=0.3.0-m0`; `export_presets.cfg` `version/name="0.3.0-m0"`, `version/code=5`.
- **Release APK:** `release/CatChaosCleanup-M0.apk` — **32,619,642 bytes (~32.6 MB)**, SHA-256 `3590e1cab4b57fe09c2fe93cd2714f09e6649f077b4f6985ab9a63d3ec365c93`, debug-signed arm64-v8a, `aapt2` reports `versionCode='5' versionName='0.3.0-m0'`. Built from commit `059ce17` after `godot --headless --path . --import` + `--export-release Android`; export exited 0, aligned, signed and verified.
- **GitHub release:** `v0.3.0-m0` published via `tools/github_release.sh` at commit `059ce17`; `gh release view` reports asset `CatChaosCleanup-M0.apk`, size `32619642`, digest `sha256:3590e1ca…` — matching the local APK. Release notes: `docs/releases/v0.3.0-m0.md`.
- **Fresh smoke after the final update-prompt fix and version bump:** `--autoplay=smoke` → `SMOKE_RESULT passed=1314 failed=0`, `SMOKE_OK`, zero script failures.
- **Update prompt note-fit fix:** `update_overlay.gd` now measures the wrapped cleaned release notes and shrinks the body font (28 → 18 px steps) until they fit inside the 694×292 notes area. Also shortened the release feed's leading bullets so the older v0.2.0-m0 updater prompt (which does not have the auto-fit code) displays a clean 5-line bullet summary without overflowing the notes card.

### Android emulator checks (Pixel 5 AVD, Android 16 / API 36, 1080×2340)
- **Software GL pass (SwiftShader, GLES 3.1 / ANGLE):** final pre-bump UI APK installed over the existing v0.2.0-m0 save; logcat confirms `OpenGL API OpenGL ES 3.1 … Compatibility`.
  - **Splash** clean on 1080×2340 (no cat/tagline overlap; confirms the cat-bob/centring fix) — `docs/design/android/17_ui_polish_splash_android.png`.
  - **Menu** live 3D diorama (stars, hearts, yarn ball, cat planes), old save kept (**2 / 300 ★ · Story 1 / 100 pages**) — `docs/design/android/18_ui_polish_menu_android.png`.
  - **PLAY → map → Story Book:** themed map and chapter 1 scrapbook page with washi tape, sticker, prose card, collectible and Close — `docs/design/android/19_ui_polish_story_android.png`.
  - No `SCRIPT ERROR`, `FATAL EXCEPTION` or engine errors in logcat.
- **In-app update check v0.2.0-m0 → v0.3.0-m0 (host GPU pass, `-gpu host`, logcat `OpenGL API OpenGL ES 3.0 (4.1 Metal - 91.7)` on Apple M1):** the installed v0.2.0-m0 UI build launched, auto-checked GitHub and showed **Update available! · Version v0.3.0-m0 is ready to install** with the 5-line bullet summary fitting cleanly inside the notes card — `docs/design/android/20_v0.3.0_update_prompt.png`. Tapped **Update now**: buttons disabled, status changed to `Downloading update…`, progress bar moved with live MB / % (captured at `18.6 / 31.1 MB`, 60%) — `docs/design/android/21_v0.3.0_update_progress.png`.
  - **Not completed on this emulator:** two full attempts (software GL: 54%; host GPU: 77% at timeout; a reduced-resolution retry also averaged ~0.1 MB/s) hit the updater's existing 180 s download timeout because the emulator's GitHub link averaged only ~0.10–0.18 MB/s, while a host `curl` of the same asset ran at ~9.8 MB/s. The updater showed its existing friendly "Download didn't finish…" state and re-enabled Update now. This is an emulator-network limitation, not a release-asset or UI regression; fast connections are far above the 180 s budget for 31.1 MiB.
- **Direct install of the published v0.3.0-m0 release asset over v0.2.0-m0:** `adb install -r release/CatChaosCleanup-M0.apk` → Success; `dumpsys package` reports `versionCode=5 versionName=0.3.0-m0`. Launched on host GPU:
  - **Menu:** footer reads **v0.3.0-m0**, old save kept (**2 / 300 ★ · Story 1 / 100 pages**), live 3D hero diorama rendering (stars, hearts, yarn ball) — `docs/design/android/22_v0.3.0_menu_android.png`.
  - **Story Book:** page 1 "Three Cats, One Box", chapter 1 paw/peach theme, collectible ✓ — `docs/design/android/23_v0.3.0_story_android.png`.
  - No `SCRIPT ERROR` / `FATAL EXCEPTION` in logcat.
- **New files:** `docs/design/UI_3D_RESEARCH.md`; `docs/releases/v0.3.0-m0.md`; screenshots `screenshots/story_theme_01_back_alley.png`, `_03_kitchen`, `_05_rain`, `_07_garden`, `_10_forever_home`; `docs/design/notch_layout/notch_{splash,menu,map,sand,win,settings,howto}.png`; `docs/design/tall_layout/tall_splash.png`; `docs/design/android/17…23_*.png`.

### Camera-cutout emulation check on the published v0.3.0-m0 APK (20 Dec 2026, post-release QA)
- **Setup:** Android 16 Pixel 5 AVD, host GPU (`-gpu host`, GLES 3.0 / ANGLE Metal). Enabled Developer options → Display cutout → **Tall cutout** with `adb shell cmd overlay enable-exclusive --category com.android.internal.display.cutout.emulation.tall`; `dumpsys window` reported `mDisplayCutout=DisplayCutout{insets=Rect(0, 136 - 0, 0) …}`. Installed the exact published v0.3.0-m0 APK (versionCode 5) over the existing save.
- **Measured behaviour (no code change needed):**
  - Runtime diagnostic on the same emulator: Godot's `DisplayServer.get_display_safe_area()` returned `(0,136) 1080×2204` (top inset 136 px) and `get_display_cutouts()` returned one rect `(0,0,136,136)`; `UI.safe_top` resolved to 136 logical px.
  - **Map:** the header back button/logo now starts at y ≈ 184 (its authored y 46 + 138 shift), below the 136 px cutout strip; no buttons or title text sit in the cutout area — `docs/design/android/24_v0.3.0_cutout_map_android.png`.
  - **Gameplay (Fridge Fiesta):** pause button top edge starts at y ≈ 170 and the timer bar at y ≈ 324, both below the cutout; board and trays sit normally below — `docs/design/android/25_v0.3.0_cutout_level_android.png`.
  - Save kept (**2 / 300 ★ · Story 1 / 100 pages**), no `SCRIPT ERROR` / `FATAL EXCEPTION` in logcat.
  - With the cutout overlay cleared after reboot, the same screen layout reports the same top inset on this AVD; Godot's Android safe area already included the 136 px top region. No v0.3.1 patch was needed or published; a temporary `get_display_cutouts()` hardening branch was tested and reverted to keep the tagged v0.3.0 code unchanged.
- **Still not physically verified:** no physical phone was connected (`adb devices` shows only the AVD). Real hardware camera cutouts, gesture-nav corners and GPU frame pacing on a low-end phone remain the final device checks. On the host-GPU AVD the menu, 3D diorama, map and gameplay all responded with no script errors; an `adb screenrecord` FPS sample was inconclusive (screenrecord captured only changed frames), so no FPS figure is claimed.

### Known notes after v0.3.0-m0
- **Update download timeout on very slow links:** the 180 s `HTTPRequest.timeout` in `updater.gd` is unchanged from v0.1/v0.2. The emulator's throttled link could not finish 31.1 MiB in 180 s; a physical phone on Wi-Fi/4G/5G should, and the error state lets the player retry. A future release can raise/extend the timeout if slow-network reports appear.
- **Physical notched phone pass still recommended:** the emulator has no cutout (notch handling verified by the desktop `--safe-top`/`--safe-bottom` simulation) and uses a virtualised GPU; real-device cutout insets and 3D frame time are the last checks. The 2D hero fallback is a one-node swap in `main_menu.gd`.
- **GitHub tag vs docs commit:** tag/release `v0.3.0-m0` points at `059ce17` (code + fix). Documentation/test-report updates made after publishing are a follow-up docs commit on `main`.

## 10. v0.3.1-m0 — Lag + notch/tall-phone board glitch fix (22 Dec 2026) — PASS

**Report:** Nora's v0.3.0 playtest screenshots showed Sand Block (Level 37) and Shelf Sort (Level 36) tiles/books misaligned and floating off the board after clears/swaps; the build also felt laggy on her phone. Both root causes were in v0.3.0:

1. **Safe-area glitch:** `BaseMode._ready` called `UI.fit_safe(self)` after `build_mode()`, shifting every direct child down by `UI.safe_top`. Nodes created or re-tweened later (Sand gravity/undo, Shelf swap/gravity/shuffle/undo, Merge spawns/merges/preview, Tidy bounce-home/undo) still computed positions from unshifted local anchors, so they landed one status-bar/camera inset too high and misaligned with the board/cover. The old `docs/design/notch_layout/notch_sand.png` (v0.3.0) visibly recorded the same misalignment.
2. **Lag sources:** `CozyBackdrop` redrew a full-screen gradient, 3 giant radial glows, ~1100 dot-grid circles, bokeh and sparkles **every frame** (plus duplicated backdrop `_draw`s on screens/modes); `UI._build_panel_image` hand-shaded 96×96 px per style in GDScript (~22 ms on an M1, far slower on a phone) on every new card/tint, hitching the map, Story Book page turns and overlays; `HeroDiorama3D` rendered its 3D SubViewport every frame with 2× MSAA; `draw_glow` built a separate radial texture per colour.

### What changed
- **Gameplay safe-area fix:** `BaseMode` now offsets the root itself (`position.y = UI.safe_top`) while its ambient backdrop stays edge-to-edge (`position.y = -UI.safe_top`). All mode nodes share one local coordinate space, so initial/spawned/swapped/falling/restored/previewed nodes stay pixel-aligned. Tidy Sort pointer maths uses `get_local_mouse_position()`; bursts/float text convert with `fx_pos()`; before/after capture rects include `safe_top`; `LevelMap` scroll height subtracts safe-top/bottom insets.
- **Performance pass:** static backdrop baked once into a cached 180×H/6 SVG texture + 96×96 dot tile (two quads), animated decor redrawn at 30 fps; removed duplicate backdrop `_draw`s from menu/map/splash/base mode; panel/textures rasterised as SVG natively (~0.14 ms/style, ~150× faster measured on M1), disabled button style cached once; `HeroDiorama3D` MSAA off, lower-poly sphere/beads, SubViewport renders at 30 fps; `UI.draw_glow` uses one white radial texture tinted by modulate.
- **Small polish:** `fade_in`/`pop_in` preserve initial alpha so muted subtitles stay muted; hover-lift disabled on touch builds so buttons cannot stick enlarged.

### Verification
- **Headless self-test:** `godot --headless --path . -- --fresh-save --test-save --no-update-check --autoplay=smoke` → **`SMOKE_RESULT passed=1319 failed=0` → `SMOKE_OK`**, exit 0, zero script errors. Adds 5 checks on top of 1314: with `UI.safe_top = 132`, gameplay root offsets below the cutout, Sand blocks stay on their cells after clears + gravity (played to 41/63), Shelf items stay aligned after swaps + gravity (played to 9/12), new Merge items land on their cells, and Tidy bounce-home + zone hit-testing use local coordinates.
- **Notch simulation visual run:** windowed at `--safe-top=132` reproduced the report levels (Sand Level 37, Shelf Level 36) using the actual game; every block and book sat on its grid cell in the captured screenshots (compared against user screenshots and old `notch_sand.png`), and Merge Room / Tidy Sort stayed aligned after spawn/bounce.
- **Screens run (final code):** `godot --path . --resolution 540x960 -- --fresh-save --test-save --no-update-check --autoplay=screens` → all 29 numbered captures regenerated at 1080×1920, exit 0, zero script errors (only Godot's forced-quit resource notices); `screenshots/` updated for v0.3.1.
- **Release APK:** `release/CatChaosCleanup-M0.apk` — **32,627,834 bytes (~32.6 MB)**, SHA-256 `4cb99554fe2ae30111aec6658879c46a455611dade079cf8df8d58d81a1e000c`, debug-signed arm64-v8a, `aapt2` reports `versionCode='6' versionName='0.3.1-m0'`. Bumped `project.godot`/`export_presets.cfg`; exported via `godot --headless --path . --import` + `--export-release Android`.
- **Android emulator (Pixel 5 AVD, Android 16 / API 36, 1080×2340, host GPU):** installed `release/CatChaosCleanup-M0.apk` over the existing v0.3.0 save — `dumpsys package` reports `versionCode=6 versionName=0.3.1-m0`; old save kept (**2 / 300 ★ · Story 1 / 100 pages**); splash, live 3D menu (footer `v0.3.1-m0`) and safe-area map rendered (`docs/design/android/26_v0.3.1_menu_android.png`, `27_v0.3.1_map_android.png`); logcat showed no `SCRIPT ERROR` / `FATAL EXCEPTION`. Remaining: physical notched-phone pass (not connected).
- **Release notes:** `docs/releases/v0.3.1-m0.md`.

## 11. v0.3.2-m0 (24 Dec 2026) — PASS

- **Self-test:** `tools/smoke.sh` → 1,395 passed, 0 failed. New checks: save type guards, one-touch toggles, shelf titles, clock stop on the last item, merge makeover, Sand remix, prototype gating. The Sand and Shelf alignment checks now wait for drop animations to settle.
- **Release APK:** 32,673,556 bytes, SHA-256 `3bbf1f83aae5dbd9ca8af99b385d69c52186004d0d4f72e43d603cf1f65cd1c2`, versionCode 7, same certificate as v0.3.1-m0.
- **Android 16 emulator:** updated over v0.3.1-m0, 2 / 300 stars and Story 1 / 100 kept; toggles flip once per tap; Level 53 prototype completed; no script errors.
- **Not covered:** physical phone.
