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
