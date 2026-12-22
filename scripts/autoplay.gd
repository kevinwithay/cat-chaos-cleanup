extends Node
## Scripted playtests + screenshot capture. Only runs when launched with `-- --autoplay=<scenario>`.
##   screens : windowed capture run (writes res://screenshots/*.png)
##   smoke   : headless self-test of the full loop (prints SMOKE_OK / SMOKE_FAIL)

var app = null
var scenario := ""
var failures: Array[String] = []
var passed := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_start")

func _start() -> void:
	await get_tree().process_frame
	match scenario:
		"screens": await _run_screens()
		"smoke": await _run_smoke()
		"tall": await _run_tall()
		"storys": await _run_storys()
		_: print("Unknown autoplay scenario: ", scenario)
	await get_tree().process_frame
	get_tree().quit(1 if failures.size() > 0 else 0)

# ---------------------------------------------------------------- helpers
func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout

func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("  PASS  ", msg)
	else:
		failures.append(msg)
		print("  FAIL  ", msg)

func _wait_until(pred: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		if bool(pred.call()):
			return true
		await _wait(0.04)
		t += 0.04
	return bool(pred.call())

func _wait_menu(timeout: float = 10.0) -> bool:
	return await _wait_until(func(): return app.current_screen_name == "menu" and app.current_screen != null, timeout)

func _wait_overlay(timeout: float = 7.0) -> bool:
	return await _wait_until(func(): return app.win_overlay != null and is_instance_valid(app.win_overlay), timeout)

func shot(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("  (shot skipped, no frame image): ", name)
		return
	if img.get_width() != 1080 or img.get_height() != 1920:
		img.resize(1080, 1920, Image.INTERPOLATE_BILINEAR)
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join(name + ".png")
	img.save_png(path)
	print("  SHOT  ", name, ".png")

# ---------------------------------------------------------------- solvers
func _solve_tidy(mode, fast: bool, partial_shot: String = "", partial_at: int = 0) -> bool:
	await _wait(0.08 if fast else 0.46)
	var placed_here := 0
	for node in mode._item_nodes:
		if bool(node.get_meta("placed", false)):
			continue
		mode._place(node, str(node.get_meta("data")["zone"]))
		placed_here += 1
		await _wait(0.035 if fast else 0.1)
		if partial_shot != "" and placed_here == partial_at:
			await _wait(0.42)
			await shot(partial_shot)
	return await _wait_overlay(8.0)

func _solve_sand(mode, fast: bool, partial_shot: String = "", partial_at: int = 0) -> bool:
	await _wait(0.08 if fast else 0.46)
	var partial_done := false
	var guard := 0
	while guard < 500 and app.win_overlay == null:
		guard += 1
		if mode.completed_flag:
			await _wait(0.05)
			continue
		if mode._busy:
			await _wait(0.04)
			continue
		if mode._remaining <= 0:
			await _wait(0.05)
			continue
		var grp: Array = mode._largest_group()
		if grp.is_empty():
			await _wait(0.08)
			continue
		mode._push_undo()
		mode._clear_group(grp)
		if partial_shot != "" and not partial_done and mode._cleared >= partial_at and mode._remaining > 0:
			partial_done = true
			while mode._busy and mode._remaining > 0 and app.win_overlay == null:
				await _wait(0.05)
			if mode._remaining > 0 and app.win_overlay == null:
				await _wait(0.3)
				await shot(partial_shot)
		await _wait(0.02)
	return await _wait_overlay(8.0)

func _solve_shelf(mode, fast: bool, partial_shot: String = "", partial_at: int = 0) -> bool:
	await _wait(0.08 if fast else 0.46)
	var moves := 0
	var partial_done := false
	var guard := 0
	while guard < 200 and app.win_overlay == null:
		guard += 1
		if mode.completed_flag:
			await _wait(0.05)
			continue
		if mode._busy:
			await _wait(0.04)
			continue
		var mv: Array = mode._find_move()
		if mv.is_empty():
			if not mode._shuffle_until_move():
				await _wait(0.1)
				continue
			await _wait(0.25)
			continue
		mode._on_item_pressed(mv[0])
		await _wait(0.025)
		mode._on_item_pressed(mv[1])
		moves += 1
		if partial_shot != "" and not partial_done and moves >= partial_at:
			partial_done = true
			while mode._busy and not mode.completed_flag and app.win_overlay == null:
				await _wait(0.05)
			if not mode.completed_flag and app.win_overlay == null:
				await _wait(0.35)
				await shot(partial_shot)
		await _wait(0.03)
	return await _wait_overlay(8.0)

func _solve_clean(mode, fast: bool, partial_shot: String = "") -> bool:
	await _wait(0.08 if fast else 0.46)
	var canvas: CleanCanvas = mode.canvas
	if partial_shot != "":
		var cleaned := 0
		for b in canvas.blobs:
			if cleaned >= 5:
				break
			if float(b["hp"]) <= 0.0:
				continue
			if canvas.magic_clean(b["pos"], 150.0) > 0:
				cleaned += 1
			await _wait(0.03)
		await _wait(0.5)
		await shot(partial_shot)
	var guard := 0
	while canvas.progress() < mode._target and not mode._finishing and guard < 120:
		guard += 1
		var best: Dictionary = {}
		var best_score := -1.0
		for b in canvas.blobs:
			var hp := float(b["hp"])
			if hp <= 0.0:
				continue
			var sc := float(b["weight"]) * hp
			if sc > best_score:
				best_score = sc
				best = b
		if best.is_empty():
			break
		canvas.magic_clean(best["pos"], 178.0)
		await _wait(0.025)
	if not mode._finishing and mode.completed_flag == false:
		canvas.magic_clean(Vector2(450, 450), 2000.0)
	return await _wait_overlay(8.0)

func _solve_merge(mode, fast: bool, partial_shot: String = "") -> bool:
	await _wait(0.08 if fast else 0.46)
	var partial_done := false
	var guard := 0
	while guard < 160 and app.win_overlay == null:
		guard += 1
		if mode.completed_flag:
			await _wait(0.05)
			continue
		if mode._busy:
			await _wait(0.045)
			continue
		var pending: Dictionary = mode._first_pending_goal()
		var pair: Array = []
		if not pending.is_empty():
			pair = mode._find_merge_pair(str(pending.get("chain", "")))
		if pair.size() != 2:
			pair = mode._find_merge_pair("")
		if pair.size() == 2:
			mode._on_item_pressed(pair[0])
			await _wait(0.025)
			mode._on_item_pressed(pair[1])
			await _wait(0.04)
		else:
			if mode._first_empty_cell() != -1:
				mode._on_box_pressed()
			else:
				break
		if partial_shot != "" and not partial_done:
			while mode._busy and not mode.completed_flag and app.win_overlay == null:
				await _wait(0.05)
			if mode._done_count() >= 1 and not mode.completed_flag and app.win_overlay == null:
				partial_done = true
				await _wait(0.4)
				await shot(partial_shot)
		await _wait(0.03)
	return await _wait_overlay(10.0)

func _solve_current(mode, fast: bool, partial_shot: String = "", partial_at: int = 0) -> bool:
	if mode is TidySort:
		return await _solve_tidy(mode, fast, partial_shot, partial_at)
	if mode is SandBlock:
		return await _solve_sand(mode, fast, partial_shot, partial_at)
	if mode is ShelfSort:
		return await _solve_shelf(mode, fast, partial_shot, partial_at)
	if mode is CleanSwipe:
		return await _solve_clean(mode, fast, partial_shot)
	if mode is MergeRoom:
		return await _solve_merge(mode, fast, partial_shot)
	return false

func _after_overlay(shot_name: String = "", wait_anim: bool = false) -> void:
	if wait_anim:
		await _wait(1.45)
	if shot_name != "":
		await shot(shot_name)

# ---------------------------------------------------------------- screens scenario
func _run_screens() -> void:
	Engine.time_scale = 1.0
	# 01 splash
	await _wait_until(func(): return app.current_screen_name == "splash", 3.0)
	await _wait(0.85)
	await shot("01_splash")
	# 02 menu (splash auto-finishes at 2.1s)
	await _wait_menu(8.0)
	await _wait(1.4)
	await shot("02_menu")

	# 03 empty-ish level map
	app.show_map()
	await _wait(0.9)
	await shot("03_level_map")

	# 04-06 Tidy Sort (5-zone storeroom)
	app.start_level_by_id("tidy_storeroom_1")
	await _wait(0.55)
	await shot("04_tidy_start")
	var ok := await _solve_tidy(app.current_mode, false, "05_tidy_playing", 7)
	if ok:
		await _after_overlay("06_tidy_win", true)
		app.win_overlay._on_primary()
		await _wait(3.4)
		await shot("28_story_reward")
		app._story_overlay._book_btn.pressed.emit()
		await _wait(0.45)
		await shot("29_story_book")
		app._handle_back()
		await _wait(0.35)
		app._story_overlay.next_requested.emit()
		await _wait(0.3)

	# 07-08 Sand Block (Yoongi reveal)
	app.start_level_by_id("sand_2")
	await _wait(0.55)
	await shot("07_sand_start")
	ok = await _solve_sand(app.current_mode, false, "08_sand_playing", 12)
	if ok:
		await _after_overlay("09_sand_win", true)

	# 10-11 Shelf Sort (books)
	app.start_level_by_id("shelf_2")
	await _wait(0.55)
	await shot("10_shelf_start")
	ok = await _solve_shelf(app.current_mode, false, "11_shelf_playing", 2)
	if ok:
		await _after_overlay("12_shelf_win", true)

	# 13-15 Clean Swipe (helmet)
	app.start_level_by_id("clean_helmet")
	await _wait(0.55)
	await shot("13_clean_start")
	ok = await _solve_clean(app.current_mode, false, "14_clean_playing")
	if ok:
		await _after_overlay("15_clean_win", true)

	# 16-18 Merge Room (studio)
	app.start_level_by_id("merge_studio_1")
	await _wait(0.55)
	await shot("16_merge_start")
	ok = await _solve_merge(app.current_mode, false, "17_merge_playing")
	if ok:
		await _after_overlay("18_merge_win", true)

	# 19 map with progress + 20 scrolled mid (set a natural early-house state for the map beauty shot)
	Game.stars.clear()
	for i in mini(6, Game.levels.size()):
		Game.stars[str(Game.levels[i]["id"])] = 3
	if Game.levels.size() > 6:
		Game.stars[str(Game.levels[6]["id"])] = 3
	if Game.levels.size() > 7:
		Game.stars[str(Game.levels[7]["id"])] = 2
	Game.save_game()
	app.show_map()
	await _wait(0.9)
	await shot("19_map_progress")
	app.current_screen._scroll.scroll_vertical = 1850
	await _wait(0.4)
	await shot("20_map_scrolled")

	# 21 settings
	app.open_settings_overlay()
	await _wait(0.45)
	await shot("21_settings")
	app._close_overlay(app.overlays.back())
	await _wait(0.25)

	# 22 how to play
	app.open_howto_overlay()
	await _wait(0.35)
	await shot("22_howto")
	app._close_overlay(app.overlays.back())
	await _wait(0.25)

	# 26 update prompt (preview with a fake newer release; real prompt appears automatically when GitHub has a newer tag)
	Updater.available = {"version": "0.3.0", "tag": "v0.3.0", "name": "Cat Chaos Cleanup v0.3.0",
		"notes": "- 100 levels and 10 story beats in The Adventures of a Street Cat\n- Every first clear unlocks a story page + collectible\n- Full Gemini art pass: rooms, items, story art and makeovers",
		"page_url": "https://github.com/kevinwithay/cat-chaos-cleanup/releases", "apk_url": "https://github.com/kevinwithay/cat-chaos-cleanup/releases/download/v0.3.0/CatChaosCleanup-M0.apk", "size": 31457280, "published_at": ""}
	app._update_overlay = null
	app._update_prompted = false
	app.open_update_overlay()
	await _wait(0.4)
	await shot("26_update")
	app._close_overlay(app.overlays.back())
	Updater.available = {}
	await _wait(0.25)

	# 23 pause overlay
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.5)
	app.open_pause_overlay()
	await _wait(0.4)
	await shot("23_pause")
	# 24 debug menu (from pause)
	app.open_debug_overlay()
	await _wait(0.35)
	await shot("24_debug")
	app._close_overlay(app.overlays.back())
	await _wait(0.2)
	app._on_pause_resume()
	await _wait(0.2)

	# 25 daily tidy challenge
	app.start_daily()
	await _wait(0.55)
	await shot("25_daily_tidy")
	await _wait(0.2)

	# 27 time-up screen (countdown hits zero)
	app.start_level_by_id("tidy_kitchen_2")
	await _wait(0.55)
	app.current_mode.elapsed = float(app.current_mode.time_limit) - 0.05
	await _wait(0.5)
	await shot("27_times_up")
	app._on_time_up_map()
	await _wait(0.25)
	print("SCREENS_DONE shots written to res://screenshots/")

# ---------------------------------------------------------------- story theme captures
func _run_storys() -> void:
	# Windowed QA run: capture one page from several chapters to check the scrapbook themes.
	_check(await _wait_menu(8.0), "storys: menu opens")
	for i in Game.levels.size():
		Game.complete_level(Game.levels[i], 3, {})
	Game.save_game()
	app.show_menu()
	await _wait(0.4)
	app.open_story_book()
	await _wait(0.65)
	var pages := [[1, "story_theme_01_back_alley"], [22, "story_theme_03_kitchen"], [45, "story_theme_05_rain"], [66, "story_theme_07_garden"], [100, "story_theme_10_forever_home"]]
	for item in pages:
		app._story_overlay._show_page(int(item[0]))
		await _wait(0.62)
		await shot(str(item[1]))
	app._story_overlay._on_prev()
	await _wait(0.3)
	_check(app._story_overlay.page_index == 99, "storys: Prev turns back one page")
	app._handle_back()
	await _wait(0.3)
	print("STORY_THEMES_DONE")

# ---------------------------------------------------------------- smoke scenario (headless)
func shot_full(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	if img.get_width() != 1080:
		var nh := int(round(float(img.get_height()) * 1080.0 / float(img.get_width())))
		img.resize(1080, nh, Image.INTERPOLATE_BILINEAR)
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(name + ".png"))
	print("  SHOT  ", name, ".png ", img.get_size())

func _run_tall() -> void:
	# Run with a tall window, e.g. --resolution 540x1170, to check the expanded layout.
	await _wait(0.95)
	await shot_full("tall_splash")
	_check(await _wait_menu(8.0), "tall: menu opens")
	await _wait(1.4)
	await shot_full("tall_menu")
	app.show_map()
	await _wait(0.8)
	await shot_full("tall_map")
	app.start_level_by_id("sand_2")
	await _wait(0.5)
	var ok: bool = await _solve_sand(app.current_mode, false, "tall_sand", 10)
	if ok:
		await _wait(1.45)
		await shot_full("tall_win")
	app.show_map()
	await _wait(0.4)
	app.open_settings_overlay()
	await _wait(0.45)
	await shot_full("tall_settings")
	app._close_overlay(app.overlays.back())
	await _wait(0.2)
	app.show_menu()
	await _wait(0.4)
	app.open_howto_overlay()
	await _wait(0.4)
	await shot_full("tall_howto")

func _run_smoke() -> void:
	print("SMOKE start")
	# wait for the menu (splash auto-finishes)
	_check(await _wait_menu(8.0), "Splash finishes and main menu opens")
	# key Gemini artwork active
	for aid in ["cat_kairi", "cat_flash", "cat_yoongi", "logo_title", "bg_hero_room", "art_celebration"]:
		var e: Dictionary = Assets.entry(aid)
		_check(str(e.get("active", "")).begins_with("res://assets/gemini/") and Assets.tex(aid) != null, "Gemini key art active: " + aid)
	# live 3D hero diorama inside the 2D menu (SubViewport with its own World3D + Camera3D)
	var dio = app.current_screen.find_child("HeroDiorama", true, false)
	_check(dio != null and dio is HeroDiorama3D, "menu builds the 3D hero diorama")
	if dio != null:
		var dsv: SubViewport = dio.get("_sv")
		_check(dsv != null and dsv.own_world_3d and dsv.size == Vector2i(960, 640), "3D diorama renders in its own 960x640 SubViewport world")
		_check(dsv != null and dsv.get_camera_3d() != null and dio.get("_yarn") != null and (dio.get("_spinners") as Array).size() >= 6, "3D diorama has camera, yarn ball and floating 3D stars/hearts")
		dio._apply_drag(Vector2(-60, 8))
		_check(float(dio.get("_drag_yaw")) > 0.05 and float(dio.get("_drag_pitch")) < 0.0, "3D diorama drag-to-tilt updates yaw and pitch")
	# notch-safe helper: content shifts below the cutout, full-screen dims stay put
	var test_root := Control.new()
	var test_lbl := UI.label("safe", 30, UI.INK, 600, "Body")
	test_lbl.position = Vector2(40, 40)
	test_root.add_child(test_lbl)
	var test_dim := ColorRect.new()
	test_dim.position = Vector2.ZERO
	test_dim.size = Vector2(UI.W, UI.H)
	test_root.add_child(test_dim)
	var keep_safe := UI.safe_top
	UI.safe_top = 96.0
	UI.fit_safe(test_root)
	_check(is_equal_approx(test_lbl.position.y, 136.0) and is_equal_approx(test_dim.position.y, 0.0), "safe-area inset pushes content below camera notches but not full-screen dims")
	UI.safe_top = keep_safe
	test_root.free()
	# ---- safe-area gameplay alignment: nodes created/tweened after _ready must stay on the grid
	UI.safe_top = 132.0
	app.start_level_by_id("sand_04")
	await _wait(0.35)
	var safe_sand = app.current_mode
	_check(safe_sand != null and is_equal_approx(safe_sand.position.y, 132.0), "safe area: gameplay root offset below the camera cutout")
	var sg := 0
	while safe_sand != null and safe_sand._remaining > 43 and sg < 30:
		sg += 1
		if safe_sand._busy or safe_sand.completed_flag:
			await _wait(0.05)
			continue
		var sgrp: Array = safe_sand._largest_group()
		if sgrp.is_empty():
			break
		safe_sand._push_undo()
		safe_sand._clear_group(sgrp)
		await _wait_until(func(): return not safe_sand._busy or safe_sand.completed_flag, 3.0)
	var sand_safe_ok := safe_sand != null
	if safe_sand != null:
		for r in safe_sand.rows:
			for c in safe_sand.cols:
				var sn = safe_sand._nodes[r][c]
				if sn != null and is_instance_valid(sn) and sn.position.distance_to(safe_sand._block_pos(r, c)) > 0.6:
					sand_safe_ok = false
	_check(sand_safe_ok, "safe area: sand blocks stay aligned after clears + gravity")
	app.start_level_by_id("shelf_05")
	await _wait(0.35)
	var safe_shelf = app.current_mode
	var shg := 0
	while safe_shelf != null and safe_shelf.cleared < 9 and shg < 20:
		shg += 1
		if safe_shelf._busy or safe_shelf.completed_flag:
			await _wait(0.05)
			continue
		var smv: Array = safe_shelf._find_move()
		if smv.is_empty():
			break
		safe_shelf._attempt_swap(smv[0], smv[1], false)
		await _wait_until(func(): return not safe_shelf._busy or safe_shelf.completed_flag, 3.0)
	var shelf_safe_ok := safe_shelf != null
	if safe_shelf != null:
		for r in safe_shelf.rows:
			for c in safe_shelf.cols:
				var sn2 = safe_shelf._nodes[r][c]
				if sn2 != null and is_instance_valid(sn2) and sn2.position.distance_to(safe_shelf._cell_center(c, r) - sn2.size * 0.5) > 0.6:
					shelf_safe_ok = false
	_check(shelf_safe_ok, "safe area: shelf items stay aligned after swaps + gravity")
	app.start_level_by_id("merge_studio_1")
	await _wait(0.35)
	var safe_merge = app.current_mode
	if safe_merge != null:
		safe_merge._on_box_pressed()
		await _wait(0.25)
	var merge_safe_ok := safe_merge != null
	if safe_merge != null:
		for k in safe_merge._nodes.keys():
			var mn = safe_merge._nodes[k]
			if mn != null and is_instance_valid(mn) and mn.position.distance_to(safe_merge._cell_center(int(k)) - mn.size * 0.5) > 0.6:
				merge_safe_ok = false
	_check(merge_safe_ok, "safe area: new merge items land on their cells")
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.35)
	var safe_tidy = app.current_mode
	var tidy_safe_ok: bool = safe_tidy != null and safe_tidy._item_nodes.size() > 0
	if tidy_safe_ok:
		var ti = safe_tidy._item_nodes[0]
		safe_tidy._bounce_home(ti)
		await _wait(0.4)
		var th: Dictionary = safe_tidy._home[ti]
		tidy_safe_ok = ti.position.distance_to(Vector2(th["center"]) - ti.size * 0.5) < 0.8
		var zid0 := str(safe_tidy._zone_cards.keys()[0])
		var zcard = safe_tidy._zone_cards[zid0]
		tidy_safe_ok = tidy_safe_ok and safe_tidy._zone_at(zcard.position + zcard.size * 0.5) == zid0
	_check(tidy_safe_ok, "safe area: tidy drag targets and bounce-home use local coords")
	UI.safe_top = keep_safe
	app.show_menu()
	await _wait(0.2)
	# stacked overlays: a later overlay must rise above the previous overlay's child z-indexes
	app.show_map()
	await _wait(0.2)
	app.open_settings_overlay()
	await _wait(0.12)
	var stack_settings = app.overlays.back()
	app.open_debug_overlay()
	await _wait(0.12)
	var stack_debug = app.overlays.back()
	_check(stack_debug != null and stack_settings != null and int(stack_debug.z_index) > int(stack_settings.z_index) + 4, "overlay stack: Debug sits above Settings and its z-indexed children")
	app._close_all_overlays()
	app.show_menu()
	await _wait(0.2)
	# save file exists on disk
	_check(FileAccess.file_exists(Game.save_path), "save file written locally")

	# ---- countdown time-up + Try Again (fresh save, no stars awarded)
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.35)
	var tum = app.current_mode
	_check(tum != null and tum.time_limit == 34 and tum.par_time == 24, "countdown limits loaded from level data")
	tum.elapsed = float(tum.time_limit) - 0.06
	await _wait(0.45)
	_check(tum.timed_out and tum.completed_flag, "countdown reaching zero times the level out")
	_check(app._time_up_overlay != null and is_instance_valid(app._time_up_overlay), "Time's up overlay opens on timeout")
	_check(Game.stars_for("tidy_kitchen_1") == 0, "timeout awards no stars")
	_check(app.overlays.size() == 1, "timeout clears any other overlays")
	app._on_time_up_retry()
	await _wait(0.35)
	_check(app.current_mode != null and app.current_mode != tum and str(app.current_mode.level.get("id", "")) == "tidy_kitchen_1" and not app.current_mode.timed_out, "Try Again restarts a fresh countdown")
	_check(app.overlays.is_empty(), "no overlays remain after Try Again")
	app.show_map()
	await _wait(0.2)

	# ---- story book starts locked (fresh save)
	app.show_menu()
	await _wait(0.2)
	app.open_story_book()
	await _wait(0.25)
	_check(app._story_overlay != null and app._story_overlay.mode == "book" and app._story_overlay._page_title.text == "No story pages yet", "Story Book shows a friendly locked state before any page is unlocked")
	_check(app._story_overlay._prev_btn.disabled and app._story_overlay._next_btn.disabled, "locked Story Book disables Prev/Next")
	app._handle_back()
	await _wait(0.3)
	_check(app._story_overlay == null and app.current_screen_name == "menu", "Back closes the Story Book cleanly")
	Game.reload_save_from_disk()

	# ---- full 100-level story progression loop: every first clear -> Story Page reward -> next level
	var count := Game.levels.size()
	_check(count == 100, "100 test levels loaded")
	_check(Game.story_pages.size() == 100 and Game.story_chapters.size() == 10, "story data loaded: 100 pages, 10 chapters")
	_check(Game.max_stars() == 300, "300 stars available across 100 levels")
	# story variety: every chapter carries its own theme (tint, accent, motif, sticker, kicker)
	var themed := 0
	var accents := {}
	var tints := {}
	for chk in Game.story_chapters:
		var th: Dictionary = chk.get("theme", {})
		if th.has("tint") and th.has("accent") and th.has("motif") and th.has("sticker") and th.has("kicker") and th.has("soft") and th.has("deep"):
			themed += 1
			accents[str(th["accent"])] = true
			tints[str(th["tint"])] = true
	_check(themed == 10 and accents.size() >= 8 and tints.size() >= 8, "story chapters carry distinct scrapbook themes (10 themed, varied accents/tints)")
	# all three cats are girls: no he/him/his pronouns anywhere in the 100 story pages
	var re_male := RegEx.new()
	re_male.compile("(?i)\\b(he|him|his|himself)\\b")
	var male_hits := 0
	for spg in Game.story_pages:
		if re_male.search(str(spg.get("text", ""))) != null:
			male_hits += 1
	_check(male_hits == 0, "story copy uses she/her for Kairi, Flash and Yoongi (0 male pronouns in 100 pages)")
	var chapter_titles := {}
	for i in count:
		var lv: Dictionary = Game.levels[i]
		var lid := str(lv["id"])
		_check(Game.is_unlocked(lid), "unlocked: %s" % lid)
		app.start_level_by_id(lid)
		await _wait(0.26)
		var mode = app.current_mode
		_check(mode != null and str(mode.level.get("id", "")) == lid, "started: %s" % lid)
		if mode == null:
			continue
		var ok: bool = await _solve_current(mode, true)
		_check(ok, "win overlay: %s" % lid)
		if app.win_overlay != null and is_instance_valid(app.win_overlay):
			_check(int(app.win_overlay.result.get("stars", 0)) == 3, "3 stars (no hints): %s" % lid)
			_check(app.win_overlay._has_story and app.win_overlay._primary_btn.text == "Story Page", "first clear shows Story Page button: %s" % lid)
		_check(Game.stars_for(lid) == 3, "stars saved: %s" % lid)
		_check(Game.has_story_page(lid), "story page unlocked: %s" % lid)
		_check(Game.total_story_pages() == i + 1 and Game.total_collectibles() == i + 1, "story + collectible count: %d" % (i + 1))
		if app.win_overlay == null or not is_instance_valid(app.win_overlay):
			continue
		# Win overlay primary opens the Story Page reward card on top of the win overlay.
		app.win_overlay._on_primary()
		await _wait(0.22)
		_check(app._story_overlay != null and app._story_overlay.mode == "reward" and app._story_overlay.page_index == i + 1, "story reward opens: %s" % lid)
		if app._story_overlay != null:
			_check(app._story_overlay._title_lbl.text == "Story Page Unlocked!" and app._story_overlay._new_badge.visible, "reward card flags NEW page: %s" % lid)
			if i % 10 == 0:
				var ch_i := i / 10 + 1
				var sp := Game.get_story_page(i + 1)
				var chd := Game.get_story_chapter(ch_i)
				chapter_titles[ch_i] = str(chd.get("title", ""))
				_check(str(sp.get("title", "")) != "" and str(sp.get("text", "")) != "" and app._story_overlay._chapter_lbl.text == "Chapter %d · %s" % [ch_i, str(chd.get("title", ""))], "chapter %d story beat page: %s" % [ch_i, str(sp.get("title", ""))])
				_check(app._story_overlay._page_title.text == str(sp.get("title", "")) and app._story_overlay._col_name.text == str(sp["collectible"]["name"]), "reward card shows page title + collectible name: %s" % str(sp.get("title", "")))
			# Try the Story Book from the reward card once; closing returns to the reward card.
			if i == 0:
				app._story_overlay._book_btn.pressed.emit()
				await _wait(0.22)
				_check(app._story_overlay != null and app._story_overlay.mode == "book" and app._story_overlay.page_index == 1, "Story Book opens from the reward card at page 1")
				_check(app._story_overlay._primary_btn == null and app._story_overlay._prev_btn.disabled and app._story_overlay._next_btn.disabled, "Story Book page 1 with only page 1 unlocked: Prev + Next disabled")
				app._story_overlay._on_next()
				await _wait(0.15)
				_check(app._story_overlay.page_index == 1, "Story Book cannot page past the newest unlocked page")
				app._close_overlay(app._story_overlay)
				await _wait(0.15)
				_check(app._story_overlay != null and app._story_overlay.mode == "reward" and app._story_overlay.page_index == 1, "closing the Story Book returns to the reward card")
			if i + 1 < count:
				var nid := str(Game.levels[i + 1]["id"])
				_check(Game.is_unlocked(nid), "next unlocked: %s" % nid)
				app._story_overlay.next_requested.emit()
				await _wait(0.28)
				_check(str(app.current_level.get("id", "")) == nid and app._story_overlay == null and app.win_overlay == null, "Story Page Next Level goes to: %s" % nid)
			else:
				app._story_overlay.next_requested.emit()
				await _wait(0.3)
				_check(app.current_screen_name == "map" and app.current_mode == null and app._story_overlay == null, "final Story Page returns to the map")
	_check(Game.total_stars() == Game.max_stars(), "all 300 stars collected")
	_check(chapter_titles.size() == 10 and chapter_titles[1] == "The Back-Alley Trio" and chapter_titles[10] == "Forever Home", "all 10 story beats reached across 100 levels")

	# reload save from disk and verify stars + story pages persist
	Game.reload_save_from_disk()
	_check(Game.total_stars() == 300, "save reload keeps 300 stars")
	_check(Game.total_stars() == Game.max_stars(), "max stars helper matches")
	_check(Game.total_story_pages() == 100 and Game.total_collectibles() == 100, "save reload keeps 100 story pages + 100 collectibles")
	# Story Book from the map opens at the latest page and pages backward/forward through unlocked pages
	app.open_story_book()
	await _wait(0.25)
	_check(app._story_overlay != null and app._story_overlay.mode == "book" and app._story_overlay.page_index == 100, "Story Book opens at latest unlocked page (100)")
	_check(not app._story_overlay._prev_btn.disabled and app._story_overlay._next_btn.disabled, "Story Book page 100: Prev enabled, Next disabled")
	app._story_overlay._on_prev()
	await _wait(0.15)
	_check(app._story_overlay.page_index == 99 and app._story_overlay._text_lbl.text == str(Game.get_story_page(99).get("text", "")), "Story Book Prev shows page 99 text")
	app._story_overlay._on_next()
	await _wait(0.15)
	_check(app._story_overlay.page_index == 100 and app._story_overlay._next_btn.disabled, "Story Book Next returns to page 100 (Next disabled again)")
	app._close_overlay(app._story_overlay)
	await _wait(0.2)
	_check(app._story_overlay == null, "Story Book closes from the map")

	# ---- daily tidy challenge + streak continuity
	app.show_map()
	await _wait(0.2)
	_check(app.current_screen_name == "map", "Quit/Menu returns to map")
	app.start_daily()
	await _wait(0.28)
	var dmode = app.current_mode
	_check(dmode is TidySort and bool(dmode.level.get("is_daily", false)), "Daily Tidy starts as a Tidy Sort")
	_check((dmode.level["config"]["items"] as Array).size() >= 6, "Daily Tidy seeded with 6+ items")
	var dok: bool = await _solve_current(dmode, true)
	_check(dok, "Daily Tidy win overlay")
	_check(Game.daily_done_today(), "daily completion saved for today")
	_check(int(Game.daily.get("streak", 0)) == 1, "daily streak starts at 1")
	_check(Game.daily_stars_for(Game.today_str()) == 3, "daily 3 stars saved")
	# simulate a 2-day streak ending yesterday
	var today := Game.today_str()
	var yday := Time.get_date_string_from_unix_time(Game._date_to_unix(today) - 86400)
	Game.daily["last_completed"] = yday
	Game.daily["streak"] = 2
	Game.save_game()
	app.start_daily()
	await _wait(0.28)
	dok = await _solve_current(app.current_mode, true)
	_check(dok, "Daily Tidy replay win overlay")
	_check(int(Game.daily.get("streak", 0)) == 3, "daily streak increments from yesterday to 3")
	_check(bool(app.win_overlay.result.get("daily_new", false)), "daily_new flagged on first clear of the day")

	# ---- hints + undo + 2-star path
	app.show_map()
	await _wait(0.15)
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.3)
	var tmode = app.current_mode
	tmode.use_hint()
	await _wait(0.3)
	_check(tmode.hints_used == 1 and tmode._placed_total == 1, "hint places one item")
	tmode.undo()
	await _wait(0.3)
	_check(tmode._placed_total == 0 and tmode._history.is_empty(), "undo puts the item back")
	var guard := 0
	while guard < 30 and (app.win_overlay == null):
		guard += 1
		tmode.use_hint()
		await _wait(0.2)
	await _wait_until(func(): return app.win_overlay != null, 4.0)
	_check(app.win_overlay != null, "hint-only run finishes the level")
	if app.win_overlay != null:
		_check(int(app.win_overlay.result.get("stars", 0)) == 2, "hint run earns 2 stars")
	_check(Game.stars_for("tidy_kitchen_1") == 3, "replay never lowers best stars")

	# ---- star rule matrix (countdown deadline + par target + hints)
	var m = tmode
	m.par_time = 30
	m.time_limit = 45
	m.timed_out = false
	m.hints_used = 0
	m.elapsed = 29.0
	_check(m.calc_stars() == 3, "stars: no hints + under par = 3")
	m.hints_used = 2
	m.elapsed = 29.0
	_check(m.calc_stars() == 2, "stars: hint used + under par = 2")
	m.hints_used = 0
	m.elapsed = 35.0
	_check(m.calc_stars() == 2, "stars: no hints + over par = 2")
	m.hints_used = 1
	m.elapsed = 35.0
	_check(m.calc_stars() == 1, "stars: hint + over par = 1")
	m.timed_out = true
	_check(m.calc_stars() == 0, "stars: timed out = 0")
	m.timed_out = false

	# ---- pause, resume, restart confirm, back button, quit to map, resume timing
	app.show_map()
	await _wait(0.2)
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.35)
	m = app.current_mode
	var t0: float = m.elapsed
	app.open_pause_overlay()
	await _wait(0.25)
	_check(app.pause_overlay != null and m._overlay_paused, "pause opens and freezes input")
	var paused_elapsed: float = m.elapsed
	await _wait(0.3)
	_check(m.elapsed > paused_elapsed + 0.15, "countdown keeps running under pause (no free thinking time)")
	app._on_pause_resume()
	await _wait(0.2)
	_check(app.pause_overlay == null and not m._overlay_paused, "resume closes pause and restores input")
	app.confirm_restart()
	await _wait(0.2)
	_check(app.overlays.size() == 1 and m._overlay_paused, "restart asks for confirmation first")
	if app.overlays.size() > 0:
		app.overlays.back()._on_ok()
	await _wait(0.55)
	_check(app.current_mode != null and app.current_mode != m and str(app.current_mode.level.get("id", "")) == "tidy_kitchen_1" and not app.current_mode.completed_flag, "restart creates a fresh unfinished level")
	_check(app.overlays.is_empty(), "no overlays remain after restart")
	app._handle_back()
	await _wait(0.2)
	_check(app.pause_overlay != null, "Android back opens pause while playing")
	app._handle_back()
	await _wait(0.05)
	_check(app.pause_overlay != null, "duplicate back notification is debounced")
	await _wait(0.42)
	app._handle_back()
	await _wait(0.2)
	_check(app.pause_overlay == null and app.current_mode != null and not app.current_mode._overlay_paused, "Android back again resumes the level")
	app.open_pause_overlay()
	await _wait(0.15)
	app._on_pause_quit()
	await _wait(0.3)
	_check(app.current_screen_name == "map" and app.current_mode == null, "Quit to Map leaves the level cleanly")

	# ---- timeout while paused must interrupt the pause overlay and never remove saved stars
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.3)
	var tm2 = app.current_mode
	app.open_pause_overlay()
	await _wait(0.12)
	tm2.elapsed = float(tm2.time_limit) - 0.06
	await _wait(0.45)
	_check(app.pause_overlay == null and app._time_up_overlay != null, "timeout while paused closes Pause and opens Time's up")
	_check(tm2.timed_out and Game.stars_for("tidy_kitchen_1") == 3, "timeout never removes saved best stars")
	app._on_time_up_map()
	await _wait(0.25)
	_check(app.current_screen_name == "map" and app.current_mode == null, "Time's up -> Map leaves the level cleanly")

	# ---- settings toggles, persistence across reload
	app.show_menu()
	await _wait(0.3)
	app.open_settings_overlay()
	await _wait(0.2)
	_check(app.overlays.size() == 1, "settings overlay opens")
	app._close_overlay(app.overlays.back())
	await _wait(0.15)
	Game.set_setting("sound", false)
	Game.set_setting("music", false)
	Game.set_setting("haptics", false)
	Game.set_setting("left_hand", true)
	Game.reload_save_from_disk()
	_check(Game.settings.get("sound") == false and Game.settings.get("music") == false and Game.settings.get("haptics") == false, "sound/music/haptics toggles persist")
	_check(Game.settings.get("left_hand") == true and Game.settings.get("update_check") == true, "left-hand + update-check settings persist")
	_check(not Game.settings.has("challenge_timer"), "there is no timer-off setting (timed challenges are mandatory)")
	# left-hand layout HUD builds & plays without error
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.35)
	_check(app.current_mode != null and not app.current_mode.completed_flag, "level builds with left-hand layout")
	app._on_pause_quit()
	await _wait(0.25)
	Game.set_setting("sound", true)
	Game.set_setting("music", true)
	Game.set_setting("haptics", true)
	Game.set_setting("left_hand", false)

	# ---- debug menu actions
	app.open_debug_overlay()
	await _wait(0.2)
	app._on_debug_action("lock_all")
	await _wait(0.35)
	_check(Game.total_stars() == 0 and not Game.is_unlocked("tidy_kitchen_2"), "debug lock all clears progress")
	_check(app.current_screen_name == "map", "debug action refreshes map")
	app.open_debug_overlay()
	await _wait(0.2)
	app._on_debug_action("unlock_all")
	await _wait(0.35)
	_check(Game.total_stars() == count and Game.is_unlocked(str(Game.levels[count - 1]["id"])), "debug unlock all unlocks every level")
	app.open_debug_overlay()
	await _wait(0.2)
	app._on_debug_action("give_stars")
	await _wait(0.35)
	_check(Game.total_stars() == Game.max_stars(), "debug give stars maxes every level")
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.3)
	app.open_debug_overlay()
	await _wait(0.2)
	app._on_debug_action("skip")
	await _wait(1.2)
	_check(app.win_overlay != null and bool(app.win_overlay.result.get("debug_skip", true)) == true, "debug skip current level shows win overlay")
	app._on_win_map()
	await _wait(0.3)
	_check(app.current_screen_name == "map", "debug skip win overlay returns to map")

	# ---- updater helpers (no network needed)
	_check(Updater._is_newer("0.2.0", "0.1.0-m0"), "updater semver: 0.2.0 newer than 0.1.0-m0")
	_check(not Updater._is_newer("0.1.0-m0", "0.1.0-m0"), "updater semver: same version is not newer")
	_check(Updater._is_newer("0.1.0", "0.1.0-m1"), "updater semver: full release newer than prerelease")
	_check(Updater._is_newer("0.1.0-m2", "0.1.0-m1"), "updater semver: later prerelease is newer")
	_check(not Updater._is_newer("0.1.0-m1", "0.1.0"), "updater semver: old prerelease not newer than full release")
	var fake_list := [{"tag_name": "v0.3.0", "draft": true, "assets": [{"name": "x.apk", "browser_download_url": Updater.DOWNLOAD_PREFIX + "v0.3.0/x.apk"}]},
		{"tag_name": "v0.2.0", "draft": false, "name": "v0.2.0", "body": "notes", "html_url": "https://github.com/kevinwithay/cat-chaos-cleanup/releases/tag/v0.2.0",
		 "assets": [{"name": "CatChaosCleanup.apk", "size": 12345678, "browser_download_url": Updater.DOWNLOAD_PREFIX + "v0.2.0/CatChaosCleanup.apk"}]}]
	var picked := Updater._pick_release(fake_list)
	_check(str(picked.get("version", "")) == "0.2.0" and str(picked.get("apk_url", "")).begins_with(Updater.DOWNLOAD_PREFIX), "updater picks newest non-draft APK release")

	# ---- save file structure at the end
	var raw = JSON.parse_string(FileAccess.get_file_as_string(Game.save_path))
	_check(raw is Dictionary and raw.has("stars") and raw.has("settings") and raw.has("daily"), "save file is valid JSON with stars/settings/daily")
	_check(Game.settings.get("sound") == true and Game.settings.get("left_hand") == false, "settings restored to defaults in test save")

	print("SMOKE_RESULT passed=%d failed=%d" % [passed, failures.size()])
	if failures.is_empty():
		print("SMOKE_OK")
	else:
		print("SMOKE_FAIL: ", "; ".join(failures))
