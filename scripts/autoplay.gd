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
		"review": await _run_review()
		"storys": await _run_storys()
		"proto": await _run_proto()
		_: print("Unknown autoplay scenario: ", scenario)
	await get_tree().process_frame
	get_tree().quit(1 if failures.size() > 0 else 0)

# Prototype capture/perf driver lives in its own file (Level 53 visual-polish slice, --proto-cosy gated).
func _run_proto() -> void:
	var drv = load("res://scripts/proto_driver.gd").new()
	add_child(drv)
	await drv.run(self)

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
	var dir := _arg("--shots-out=", ProjectSettings.globalize_path("res://screenshots"))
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
	var dir := _arg("--shots-out=", ProjectSettings.globalize_path("res://screenshots"))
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

func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

## Smoke parts, so the suite can run in parallel (tools/smoke.sh). No --smoke-part = everything in one pass.
##   pre | camp:<from>-<to> | post | new     Every shard needs its own --save-tag.
func _run_smoke() -> void:
	var part := _arg("--smoke-part=", "all")
	print("SMOKE start ", part)
	if part == "all" or part == "pre":
		await _smoke_pre()
	else:
		await _wait_menu(8.0)
	if part == "all":
		await _smoke_campaign(0, Game.levels.size())
	elif part.begins_with("camp:"):
		var span := part.trim_prefix("camp:").split("-")
		_seed_levels(int(span[0]))
		await _smoke_campaign(int(span[0]), int(span[1]))
	if part == "post" or part == "new":
		_seed_levels(Game.levels.size())
	if part == "all" or part == "post":
		await _smoke_post()
	if part == "all" or part == "new":
		await _smoke_v032()
	print("SMOKE_RESULT passed=%d failed=%d" % [passed, failures.size()])
	if failures.is_empty():
		print("SMOKE_OK")
	else:
		print("SMOKE_FAIL: ", "; ".join(failures))

## Put the save in the state a finished run of levels 1..n leaves behind.
func _seed_levels(n: int) -> void:
	for i in n:
		var id := str(Game.levels[i]["id"])
		Game.stars[id] = 3
		Game.data["story_pages"][id] = true
		Game.data["collectibles"][id] = true
	Game.save_game()

func _smoke_pre() -> void:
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
	var sand_safe_ok: bool = safe_sand != null and await _wait_until(func(): return _sand_aligned(safe_sand), 2.0)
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
	# wait for the drop tweens to settle; an item with the wrong offset never does
	var shelf_safe_ok: bool = safe_shelf != null and await _wait_until(func(): return _shelf_aligned(safe_shelf), 2.0)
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

	# ---- story + level data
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

func _smoke_campaign(from: int, to: int) -> void:
	var count := Game.levels.size()
	var chapter_titles := {}
	for i in range(from, to):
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
		if mode is SandBlock:
			_check(mode.swept <= int(mode._total * 0.2), "sand: player digs at least 80%% of the board: %s" % lid)
			print("  SAND ", lid, " swept ", mode.swept, "/", mode._total, " remixes ", mode.remixes)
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
	_check(chapter_titles.size() == int(ceil(to / 10.0)) - int(ceil(from / 10.0)), "every story beat in levels %d-%d reached" % [from + 1, to])
	if from == 0:
		_check(chapter_titles.get(1, "") == "The Back-Alley Trio", "first story beat is The Back-Alley Trio")
	if to == count:
		_check(chapter_titles.get(10, "") == "Forever Home", "last story beat is Forever Home")
		_check(Game.total_stars() == Game.max_stars(), "all 300 stars collected")

func _smoke_post() -> void:
	var count := Game.levels.size()
	if app.current_screen_name != "map":
		app.show_map()
		await _wait(0.3)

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

	# ---- regression: corrupt main save + good backup must never destroy the backup (QA 2026-12-23 defect 1)
	var good_text := FileAccess.get_file_as_string(Game.save_path)
	_check(JSON.parse_string(good_text) is Dictionary, "regression setup: main save is valid JSON before corruption")
	var cf := FileAccess.open(Game.save_path, FileAccess.WRITE)
	if cf != null:
		cf.store_string('{"version": 2, "stars": {"tidy_kitc')
		cf.close()
	var bf := FileAccess.open(Game.backup_path, FileAccess.WRITE)
	if bf != null:
		bf.store_string(good_text)
		bf.close()
	Game._load_save()
	_check(Game.total_stars() == 300, "regression: corrupt main falls back to the good backup (stars recovered)")
	var backup_text := FileAccess.get_file_as_string(Game.backup_path)
	_check(JSON.parse_string(backup_text) is Dictionary, "regression: corrupt main never overwrites the good backup")
	_check(backup_text == good_text, "regression: good backup preserved byte-identical through recovery")
	_check(JSON.parse_string(FileAccess.get_file_as_string(Game.save_path)) is Dictionary, "regression: main save rewritten with recovered data")

	# ---- regression: wrong-typed settings values must not crash normalization (QA 2026-12-23 defect 2)
	var bad_doc: Dictionary = (JSON.parse_string(good_text) as Dictionary).duplicate(true)
	bad_doc["settings"] = {"sound": "abc", "music": 0, "haptics": 2.5, "left_hand": "no", "update_check": true}
	Game._apply_loaded(bad_doc)
	_check(Game.settings.get("sound") == true and Game.settings.get("update_check") == true, "regression: string-typed settings fall back to defaults without a script error")
	_check(Game.settings.get("music") == false and Game.settings.get("haptics") == true, "regression: numeric settings coerce to bool")
	_check(Game.total_stars() == 300, "regression: normalization runs to completion after wrong-typed settings (stars kept)")


# ---------------------------------------------------------------- v0.3.2 regressions
func _smoke_v032() -> void:
	# ---- save guards: story_pages / collectibles / stars / daily with wrong types + unknown ids
	var keep: Dictionary = Game.data.duplicate(true)
	var a := str(Game.levels[0]["id"])
	var b := str(Game.levels[1]["id"])
	var c := str(Game.levels[2]["id"])
	var d := str(Game.levels[3]["id"])
	Game._apply_loaded({
		"stars": {a: 2, b: "abc", c: [1], d: 9, "ghost_level": 3},
		"story_pages": {b: true, c: "yes", d: {"x": 1}, "ghost_level": true},
		"collectibles": {b: 1, c: ["x"], "ghost_level": true},
		"daily": {"last_completed": 5, "streak": "lots", "best_streak": [2], "history": {"2026-12-01": "abc", "2026-12-02": 2}},
		"settings": {"sound": {}}, "intro_seen": "maybe"})
	_check(Game.data.has("intro_seen") and Game.data["intro_seen"] == false, "guards: normalization reaches the end with wrong types everywhere")
	_check(Game.stars_for(a) == 2 and Game.stars_for(b) == 0 and Game.stars_for(c) == 0 and Game.stars_for(d) == 3, "guards: bad star values dropped, good ones kept and clamped")
	_check(Game.has_story_page(a) and Game.has_story_page(b) and not Game.has_story_page(c), "guards: story_pages accepts flags only")
	_check(Game.total_story_pages() == 3 and Game.total_collectibles() == 3, "guards: unknown ids never inflate the page / collectible counters")
	_check(Game.daily["streak"] == 0 and Game.daily["best_streak"] == 0 and Game.daily["last_completed"] == "" and Game.daily["history"] == {"2026-12-02": 2}, "guards: daily block survives wrong types")
	for bad in ["text", 7, [1, 2], null]:
		Game._apply_loaded({"stars": bad, "story_pages": bad, "collectibles": bad, "daily": bad, "settings": bad})
		_check(Game.total_stars() == 0 and Game.total_story_pages() == 0 and Game.settings.get("sound") == true, "guards: whole blocks of type %s fall back to defaults" % type_string(typeof(bad)))
	var li: Dictionary = Game.level_index
	Game.level_index = {}
	Game._apply_loaded({"stars": {a: 3}, "story_pages": {a: true}, "collectibles": {}})
	_check(Game.stars_for(a) == 3 and Game.total_story_pages() == 1, "guards: progress is never pruned when the level list failed to load")
	Game.level_index = li
	Game._apply_loaded(keep)
	Game.save_game()

	# ---- one finger tap flips a toggle exactly once (real touch event through the input pipeline)
	app.show_menu()
	await _wait(0.4)
	app.open_settings_overlay()
	await _wait(0.5)
	var ov = app.overlays.back()
	_check(not Game.debug_tools and not _has_button(ov, "Debug menu"), "playtest tools are hidden from players in Settings")
	var sw: ToggleSwitch = null
	for ch in ov.get_children():
		if ch is ToggleSwitch:
			sw = ch
			break
	var before := sw.on
	await _touch(sw.global_position + sw.size * 0.5)
	_check(sw.on != before and Game.settings["sound"] == sw.on, "one tap on a toggle flips it once")
	await _touch(sw.global_position + Vector2(-420, 36))
	_check(sw.on == before, "tapping anywhere on the settings row flips the toggle")
	app._close_overlay(ov)

	# ---- shelf titles match the goods on the shelf
	var need := {"Cupcake": "food", "Sweet": "food", "Snack": "food", "Pantry": "food", "Book": "books", "Novel": "books", "Page": "books", "Paperback": "books", "Story": "books", "Lipstick": "cosmetics", "Perfume": "cosmetics", "Makeup": "cosmetics", "Glow": "cosmetics", "Glamour": "cosmetics", "Vanity": "cosmetics"}
	var mism: Array = []
	for lv in Game.levels:
		if str(lv["mode"]) == "shelf":
			for k in need.keys():
				if str(lv["title"]).contains(k) and str(lv["config"]["theme"]) != str(need[k]):
					mism.append(lv["title"])
	_check(mism.is_empty(), "shelf titles match their goods %s" % str(mism))

	# ---- last item home stops the clock (closing animation cannot cost a star or time out)
	app.start_level_by_id("tidy_kitchen_1")
	await _wait(0.4)
	var m = app.current_mode
	for node in m._item_nodes:
		m._place(node, str(node.get_meta("data")["zone"]))
	await _wait_until(func(): return m._finishing, 3.0)
	m.elapsed = float(m.time_limit) - 0.01
	await _wait(0.15)
	_check(not m.timed_out, "finishing on the last tick is a win, not a time-out")
	await _wait_overlay(4.0)

	# ---- sand remix: stuck boards are shuffled, not cleared for the player
	app.start_level_by_id("sand_20")
	await _wait(0.4)
	m = app.current_mode
	var stuck: Array = []
	for r in m.rows:
		var row: Array = []
		for c2 in m.cols:
			row.append((r * 2 + c2) % 5)
		stuck.append(row)
	m._restore_snapshot({"grid": stuck, "cleared": 0, "remaining": m._total})
	var tally := _sand_tally(m)
	_check(m._largest_group().is_empty(), "sand remix: test board really is stuck")
	var mixed: bool = await m._remix()
	m._busy = false
	_check(mixed and not m._largest_group().is_empty() and not m.completed_flag, "sand remix: a stuck board gets something to dig")
	_check(_sand_tally(m) == tally and m._remaining == m._total, "sand remix: no block is added, lost or recoloured")
	_check(await _wait_until(func(): return _sand_aligned(m), 2.0) and _sand_faces_match(m), "sand remix: every block lands on its cell with its own colour")
	# fallback: a 3-cell board with one possible answer, and leftovers that can never match
	var tiny: Array = []
	for r in m.rows:
		var row2: Array = []
		for c2 in m.cols:
			row2.append(-1)
		tiny.append(row2)
	var bottom: int = m.rows - 1
	for c2 in m.cols:
		tiny[bottom][c2] = [0, 1, 0, 2, 0, 3, 1, 2, 3][c2 % 9]
	m._restore_snapshot({"grid": tiny, "cleared": m._total - m.cols, "remaining": m.cols})
	for k in 20:
		mixed = await m._remix() and not m._largest_group().is_empty()
		if not mixed:
			break
	_check(mixed, "sand remix: a sparse row always ends up with a match (20 tries)")
	for c2 in m.cols:
		tiny[bottom][c2] = [0, 1, 0, 1, 2, 2, 3, 3, -1][c2 % 9]
	m._restore_snapshot({"grid": tiny, "cleared": m._total - 8, "remaining": 8})
	_check(not await m._remix(), "sand remix: pairs that can never match go to the final sweep")
	m._auto_sweep()
	_check(await _wait_overlay(4.0) and m.swept == 8, "sand remix: the final sweep finishes the level")

	# ---- merge makeover: finished painting, restored per wish, undo goes back
	app.start_level_by_id("merge_studio_1")
	await _wait(0.4)
	m = app.current_mode
	_check(m._preview_tex.texture == Assets.tex("merge_studio_3") and m._restored == 0.0, "merge makeover starts as the dusty finished room")
	m._update_preview_stage(2, true)
	await _wait(0.7)
	_check(is_equal_approx(m._restored, 2.0 / 3.0), "merge makeover restores a third per wish")
	m._update_preview_stage(0, false)
	_check(m._restored == 0.0 and m._stage_lbl.text == "Dusty and dark...", "merge makeover can go back on undo")

	# ---- cosy prototype: gated to Level 53, undo restores size, clean finish
	var flagged := "--proto-cosy" in OS.get_cmdline_user_args()
	_check(CosyProto.wanted(Game.get_level(CosyProto.TARGET_LEVEL)) == flagged, "cosy prototype is off without its flag")
	CosyProto.forced = true
	var on_count := 0
	for lv in Game.levels:
		if CosyProto.wanted(lv):
			on_count += 1
	_check(on_count == 1, "cosy prototype only ever applies to one level")
	app.start_level_by_id(CosyProto.TARGET_LEVEL)
	await _wait(0.5)
	m = app.current_mode
	var it = m._item_nodes[0]
	m._place(it, str(it.get_meta("data")["zone"]))
	await _wait(0.26)  # landed, pop still running
	m.undo()
	await _wait(0.6)
	_check(is_equal_approx(it.scale.x, CosyProto.CHUNK) and m._placed_total == 0, "cosy prototype: undo right after landing gives the item its full size back")
	m._set_hover(str(m._zone_cards.keys()[1]))
	_check(m._zone_cards.values()[1].hover and not m._zone_cards.values()[0].hover, "basket under the finger lights up")
	m._set_hover("")
	for node in m._item_nodes:
		m._place(node, str(node.get_meta("data")["zone"]))
	await _wait_until(func(): return m._finishing, 3.0)
	await _wait(0.05)
	_check(m.find_children("*", "CosyCelebration", true, false).size() == 1 and app.win_overlay == null, "cosy prototype: celebration plays before the win screen")
	m.undo()
	_check(m._placed_total == m._total, "cosy prototype: undo cannot break a finished level mid-celebration")
	var ok := await _wait_overlay(4.0)
	await _wait(0.4)
	_check(ok and m.find_children("*", "CosyCelebration", true, false).is_empty(), "cosy prototype: celebration has cleared once the win screen is up")
	CosyProto.forced = false
	app.show_menu()
	await _wait(0.2)

func _sand_tally(sand) -> Dictionary:
	var t := {}
	for r in sand.rows:
		for c in sand.cols:
			var v := int(sand.grid[r][c])
			t[v] = int(t.get(v, 0)) + 1
	return t

func _sand_faces_match(sand) -> bool:
	for r in sand.rows:
		for c in sand.cols:
			var v := int(sand.grid[r][c])
			var n = sand._nodes[r][c]
			if (v >= 0) != (n != null) or (n != null and (n.texture != Assets.tex("sand_%d" % v) or n.get_meta("cell") != Vector2i(c, r))):
				return false
	return true

func _sand_aligned(sand) -> bool:
	for r in sand.rows:
		for c in sand.cols:
			var n = sand._nodes[r][c]
			if n != null and is_instance_valid(n) and n.position.distance_to(sand._block_pos(r, c)) > 0.6:
				return false
	return true

func _shelf_aligned(shelf) -> bool:
	for r in shelf.rows:
		for c in shelf.cols:
			var n = shelf._nodes[r][c]
			if n != null and is_instance_valid(n) and n.position.distance_to(shelf._cell_center(c, r) - n.size * 0.5) > 0.6:
				return false
	return true

func _has_button(root: Node, text: String) -> bool:
	for n in root.find_children("*", "Button", true, false):
		if n.text == text and n.is_visible_in_tree():
			return true
	return false

func _touch(pos: Vector2) -> void:
	var screen: Vector2 = get_viewport().get_final_transform() * pos
	for down in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = screen
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(0.12)

# ---------------------------------------------------------------- layout review captures
## --autoplay=review --shots-out=<dir> [--review-set=a|b|c]: later levels, merge stages, left-hand HUD, prototype.
func _run_review() -> void:
	await _wait_menu(8.0)
	var sets := {
		"a": ["shelf_05", "shelf_10", "shelf_16", "sand_04", "sand_20"],
		"b": ["tidy_kitchen_1", "tidy_c10_04", "clean_08", "tidy_c06_03"],
		"d": [],
		"c": ["merge_studio_1", "merge_kitchen_1", "merge_home_1"]}
	var which := _arg("--review-set=", "a")
	_seed_levels(Game.levels.size())
	for want in sets[which]:
		var id := ""
		for lv in Game.levels:
			if str(lv["id"]) == want:
				id = want
		if id == "":
			print("  (no level) ", want)
			continue
		app.start_level_by_id(id)
		await _wait(0.9)
		await shot("rv_%s" % id)
		var m = app.current_mode
		if m is MergeRoom:
			m._select(int(m._nodes.keys()[0]))
			await _wait(0.4)
			await shot("rv_%s_sel" % id)
			for st in [1, 2, 3]:
				m._update_preview_stage(st, false)
				await _wait(0.1)
				await shot("rv_%s_stage%d" % [id, st])
	if which == "c":
		Game.set_setting("left_hand", true)
		app.start_level_by_id("tidy_kitchen_1")
		await _wait(0.8)
		await shot("rv_lefthand")
		app.show_map()
		await _wait(0.8)
		await shot("rv_map_full")
	if which == "d":
		app.start_level_by_id("sand_20")
		await _wait(0.6)
		var sm = app.current_mode
		var g2 := 0
		while sm.remixes == 0 and g2 < 400:
			g2 += 1
			if sm._busy:
				await _wait(0.03)
				if sm.remixes > 0:
					break
				continue
			sm._push_undo()
			sm._clear_group(sm._largest_group())
		await _wait(0.12)
		await shot("rv_remix_mid")
		await _wait(0.9)
		await shot("rv_remix_done")
	print("REVIEW_DONE")
