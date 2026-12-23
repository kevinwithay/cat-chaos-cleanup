extends Control
## Cat Chaos Cleanup — app shell: splash -> menu -> map -> play -> win, overlays, toasts, autoplay hook.

const SCR_SPLASH := "res://scripts/screens/splash_screen.gd"
const SCR_MENU := "res://scripts/screens/main_menu.gd"
const SCR_MAP := "res://scripts/screens/level_map.gd"
const SCR_WIN := "res://scripts/screens/win_overlay.gd"
const SCR_PAUSE := "res://scripts/screens/pause_overlay.gd"
const SCR_SETTINGS := "res://scripts/screens/settings_overlay.gd"
const SCR_DEBUG := "res://scripts/screens/debug_overlay.gd"
const SCR_CONFIRM := "res://scripts/screens/confirm_overlay.gd"
const SCR_HOWTO := "res://scripts/screens/howto_overlay.gd"
const SCR_UPDATE := "res://scripts/screens/update_overlay.gd"
const SCR_TIMEUP := "res://scripts/screens/time_up_overlay.gd"
const SCR_STORY := "res://scripts/screens/story_overlay.gd"

var current_screen: Control = null
var current_screen_name := ""
var current_mode: BaseMode = null
var current_level: Dictionary = {}
var is_daily := false
var overlays: Array = []
var win_overlay = null
var pause_overlay = null
var fx: EffectsLayer = null
var autoplay = null
var _toast: Control = null
var _last_back_ms := 0
var _update_overlay = null
var _update_prompted := false
var _time_up_overlay = null
var _story_overlay = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.app = self
	fx = EffectsLayer.new()
	add_child(fx)
	UI.fx = fx
	Updater.update_available.connect(_on_update_available)
	Updater.check_finished.connect(_on_update_check_finished)

	var autoplay_name := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoplay="):
			autoplay_name = a.substr("--autoplay=".length())
	show_splash()
	if autoplay_name != "" and ResourceLoader.exists("res://scripts/autoplay.gd"):
		autoplay = load("res://scripts/autoplay.gd").new()
		autoplay.app = self
		autoplay.scenario = autoplay_name
		add_child(autoplay)

# ---------------------------------------------------------------- navigation
func _clear_screen() -> void:
	_close_all_overlays()
	if current_mode != null:
		current_mode.queue_free()
	current_mode = null
	current_level = {}
	is_daily = false
	if current_screen != null and is_instance_valid(current_screen):
		current_screen.queue_free()
	current_screen = null
	current_screen_name = ""
	if fx != null:
		fx.clear_all()
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
		_toast = null

func show_splash() -> void:
	_clear_screen()
	var s: Control = load(SCR_SPLASH).new()
	add_child(s)
	current_screen = s
	current_screen_name = "splash"
	s.finished.connect(show_menu)

func show_menu() -> void:
	_clear_screen()
	var m: Control = load(SCR_MENU).new()
	add_child(m)
	current_screen = m
	current_screen_name = "menu"
	m.play_requested.connect(show_map)
	m.daily_requested.connect(start_daily)
	m.settings_requested.connect(open_settings_overlay)
	m.howto_requested.connect(open_howto_overlay)
	m.story_requested.connect(open_story_book)
	call_deferred("_maybe_prompt_update")

func show_map() -> void:
	_clear_screen()
	var m: Control = load(SCR_MAP).new()
	add_child(m)
	current_screen = m
	current_screen_name = "map"
	m.back_requested.connect(show_menu)
	m.start_level_requested.connect(start_level_by_id)
	m.start_daily_requested.connect(start_daily)
	m.story_requested.connect(open_story_book)
	call_deferred("_maybe_prompt_update")

func _make_mode(mode: String) -> BaseMode:
	match mode:
		"sand": return SandBlock.new()
		"shelf": return ShelfSort.new()
		"clean": return CleanSwipe.new()
		"merge": return MergeRoom.new()
		_: return TidySort.new()

func start_level_by_id(level_id: String) -> void:
	var level := Game.get_level(level_id)
	if level.is_empty():
		show_map()
		return
	_start_level_data(level, false)

func start_daily() -> void:
	var level := Game.get_daily_challenge()
	if level.is_empty():
		return
	_start_level_data(level, true)

func _start_level_data(level: Dictionary, daily: bool) -> void:
	_close_all_overlays()
	if current_mode != null:
		current_mode.queue_free()
		current_mode = null
	if current_screen != null and is_instance_valid(current_screen):
		current_screen.queue_free()
	current_screen = null
	current_screen_name = ""
	if fx != null:
		fx.clear_all()
	current_level = level
	is_daily = daily
	var mode := _make_mode(str(level.get("mode", "tidy")))
	mode.app = self
	mode.level = level
	mode.completed.connect(_on_level_completed)
	mode.pause_requested.connect(open_pause_overlay)
	mode.time_up.connect(_on_level_time_up)
	add_child(mode)
	current_mode = mode
	current_screen = mode
	current_screen_name = "play"

func _on_level_completed(result: Dictionary) -> void:
	if current_mode == null:
		return
	var level := current_level
	var comp := Game.complete_level(level, int(result.get("stars", 1)), result)
	result["unlocked_next"] = bool(comp.get("unlocked_next", false))
	result["next_id"] = str(comp.get("next_id", ""))
	result["daily_new"] = bool(comp.get("daily_new", false))
	result["daily_streak"] = int(comp.get("streak", 0))
	result["best"] = int(comp.get("best", 0))
	result["new_story"] = bool(comp.get("new_story", false))
	result["story_page"] = int(comp.get("story_page", int(level.get("index", 0))))
	result["collectible_id"] = str(comp.get("collectible_id", ""))
	_sync_mode_pause()
	var ov = load(SCR_WIN).new()
	ov.result = result
	_push_overlay(ov)
	win_overlay = ov
	ov.next_requested.connect(_on_win_next)
	ov.story_requested.connect(_on_win_story)
	ov.replay_requested.connect(_on_win_replay)
	ov.map_requested.connect(_on_win_map)
	ov.home_requested.connect(_on_win_home)
	if ov.has_method("_animate"):
		ov._animate()

func _on_win_next() -> void:
	var nid := ""
	if win_overlay != null and is_instance_valid(win_overlay):
		nid = str(win_overlay.result.get("next_id", ""))
	if nid != "":
		start_level_by_id(nid)
	else:
		show_map()

func _on_win_replay() -> void:
	if is_daily:
		start_daily()
	else:
		var id := str(current_level.get("id", ""))
		if id != "":
			start_level_by_id(id)
		else:
			show_map()

func _on_win_map() -> void:
	show_map()

func _on_win_home() -> void:
	show_menu()

# ---------------------------------------------------------------- story rewards
func _on_win_story() -> void:
	if win_overlay == null or not is_instance_valid(win_overlay):
		return
	var res: Dictionary = win_overlay.result
	var page := int(res.get("story_page", int(current_level.get("index", 0))))
	if page < 1:
		page = 1
	var nid := str(res.get("next_id", ""))
	open_story_reward(page, nid)

func open_story_reward(page: int, nid: String) -> void:
	_close_story_overlay()
	var ov = load(SCR_STORY).new()
	ov.mode = "reward"
	ov.page_index = page
	ov.next_id = nid
	_push_overlay(ov)
	_story_overlay = ov
	ov.next_requested.connect(_on_story_reward_next.bind(nid))
	ov.book_requested.connect(open_story_book)
	ov.closed.connect(func(): _close_overlay(ov))

func _on_story_reward_next(nid: String) -> void:
	# Leaving the reward finishes the post-win flow: close both reward and win, then continue.
	_close_all_overlays()
	if nid != "":
		start_level_by_id(nid)
	else:
		show_map()

func open_story_book() -> void:
	# Story Book can stack on top of a reward card (close returns to the reward) or open from menu/map.
	if _story_overlay != null and is_instance_valid(_story_overlay) and _story_overlay.mode == "book":
		return
	var ov = load(SCR_STORY).new()
	ov.mode = "book"
	ov.page_index = 0
	ov.z_index = 60  # always above a reward card (and its child z-indexes) when stacked
	_push_overlay(ov)
	_story_overlay = ov
	ov.closed.connect(func(): _close_overlay(ov))

func _close_story_overlay() -> void:
	if _story_overlay != null and is_instance_valid(_story_overlay):
		_close_overlay(_story_overlay)
	_story_overlay = null

# ---------------------------------------------------------------- overlay stack
func _push_overlay(ov: Control) -> void:
	add_child(ov)
	# Each stacked overlay must sit above the previous overlay's highest child z-index
	# (cards, badges and icons inside overlays use relative z 1-6). Applied after add_child
	# because each overlay's _ready() sets its own base z_index.
	ov.z_index = maxi(int(ov.z_index), 40 + overlays.size() * 20)
	overlays.append(ov)
	_sync_mode_pause()

func _close_overlay(ov) -> void:
	if ov == null:
		return
	overlays.erase(ov)
	if ov == pause_overlay:
		pause_overlay = null
	if ov == win_overlay:
		win_overlay = null
	if ov == _update_overlay:
		_update_overlay = null
	if ov == _time_up_overlay:
		_time_up_overlay = null
	if ov == _story_overlay:
		_story_overlay = null
		# If the Story Book was stacked over a reward card, the reward card becomes active again.
		for other in overlays:
			if other != null and is_instance_valid(other) and str(other.get("mode")) == "reward":
				_story_overlay = other
	if is_instance_valid(ov):
		ov.queue_free()
	_sync_mode_pause()

func _close_all_overlays() -> void:
	for ov in overlays:
		if ov != null and is_instance_valid(ov):
			ov.queue_free()
	overlays.clear()
	pause_overlay = null
	win_overlay = null
	_update_overlay = null
	_time_up_overlay = null
	_story_overlay = null
	_sync_mode_pause()

func _sync_mode_pause() -> void:
	if current_mode != null and is_instance_valid(current_mode):
		current_mode.set_overlay_paused(overlays.size() > 0)

func open_pause_overlay() -> void:
	if current_mode == null or not is_instance_valid(current_mode) or current_mode.completed_flag:
		return
	if pause_overlay != null and is_instance_valid(pause_overlay):
		return
	var ov = load(SCR_PAUSE).new()
	_push_overlay(ov)
	pause_overlay = ov
	ov.resume_requested.connect(_on_pause_resume)
	ov.restart_requested.connect(_on_pause_restart)
	ov.settings_requested.connect(open_settings_overlay)
	ov.quit_requested.connect(_on_pause_quit)
	ov.debug_requested.connect(open_debug_overlay)

func _on_pause_resume() -> void:
	if pause_overlay != null:
		_close_overlay(pause_overlay)

func _on_pause_restart() -> void:
	_close_overlay(pause_overlay)
	confirm_restart()

func _on_pause_quit() -> void:
	show_map()

func confirm_restart() -> void:
	if current_mode == null or current_mode.completed_flag:
		return
	_open_confirm("Start this level again?\nYour stars are safe.", "Restart", UI.BUTTER, _do_restart_current)

func _do_restart_current() -> void:
	if is_daily:
		start_daily()
	else:
		var id := str(current_level.get("id", ""))
		if id == "":
			# overlays may have been opened after level dict was cleared; fall back to the mode's own level
			if current_mode != null:
				id = str(current_mode.level.get("id", ""))
		if id != "":
			start_level_by_id(id)
		else:
			show_menu()

func confirm_reset_progress() -> void:
	_open_confirm("Reset all progress?\nStars, story pages, collectibles\nand your daily streak will be cleared.", "Reset", UI.CORAL, _do_reset_progress)

func _do_reset_progress() -> void:
	Game.debug_reset_progress()
	show_menu()
	show_toast("Progress reset. Fresh start!", "ui_paw")

func _open_confirm(message: String, confirm_text: String, color: Color, callback: Callable) -> void:
	var ov = load(SCR_CONFIRM).new()
	ov.message = message
	ov.confirm_text = confirm_text
	ov.confirm_color = color
	ov._callback = callback
	add_child(ov)
	ov.z_index = maxi(int(ov.z_index), 40 + overlays.size() * 20)
	overlays.append(ov)
	ov.closed.connect(func(): _close_overlay(ov))
	_sync_mode_pause()

func open_settings_overlay() -> void:
	var ov = load(SCR_SETTINGS).new()
	_push_overlay(ov)
	ov.closed.connect(func(): _close_overlay(ov))

func open_howto_overlay() -> void:
	var ov = load(SCR_HOWTO).new()
	_push_overlay(ov)
	ov.closed.connect(func(): _close_overlay(ov))

func open_debug_overlay() -> void:
	var ov = load(SCR_DEBUG).new()
	_push_overlay(ov)
	ov.closed.connect(func(): _close_overlay(ov))
	ov.action_requested.connect(_on_debug_action)

func _on_debug_action(action: String) -> void:
	match action:
		"skip":
			if current_mode != null and is_instance_valid(current_mode):
				_close_all_overlays()
				current_mode.set_overlay_paused(false)
				current_mode.debug_skip()
		"cosy":
			# lets the gated Level 53 look be tried on a phone, where launch flags are not available
			CosyProto.forced = true
			start_level_by_id(CosyProto.TARGET_LEVEL)
		"unlock_all":
			Game.debug_unlock_all()
			_refresh_after_debug("All levels unlocked!")
		"give_stars":
			Game.debug_give_all_stars()
			_refresh_after_debug("Three stars for every level!")
		"lock_all":
			Game.debug_lock_all()
			_refresh_after_debug("All levels locked again!")

func _refresh_after_debug(msg: String) -> void:
	var was := current_screen_name
	_close_all_overlays()
	if was == "play" and current_mode != null and not current_mode.completed_flag:
		show_toast(msg, "ui_star")
		return
	if was == "menu":
		show_menu()
	else:
		show_map()
	show_toast(msg, "ui_star")

# ---------------------------------------------------------------- countdown time-up
func _on_level_time_up(_level: Dictionary) -> void:
	if current_mode == null or not is_instance_valid(current_mode):
		return
	if not current_mode.timed_out:
		return
	_close_all_overlays()
	var ov = load(SCR_TIMEUP).new()
	_push_overlay(ov)
	_time_up_overlay = ov
	ov.retry_requested.connect(_on_time_up_retry)
	ov.map_requested.connect(_on_time_up_map)

func _on_time_up_retry() -> void:
	if is_daily:
		start_daily()
	else:
		var id := str(current_level.get("id", ""))
		if id == "" and current_mode != null and is_instance_valid(current_mode):
			id = str(current_mode.level.get("id", ""))
		if id != "":
			start_level_by_id(id)
		else:
			show_menu()

func _on_time_up_map() -> void:
	show_map()

# ---------------------------------------------------------------- in-app updater prompts
func _on_update_available(_release: Dictionary) -> void:
	_update_prompted = false
	_maybe_prompt_update()

func _on_update_check_finished(status: String, info: Dictionary) -> void:
	if not bool(info.get("manual", false)):
		return
	if status == "up_to_date":
		show_toast(str(info.get("message", "You're on the newest version.")), "ui_check")
	elif status == "offline" or status == "error":
		var msg := str(info.get("message", "Couldn't check for updates right now."))
		if msg == "":
			msg = "Couldn't check for updates right now."
		show_toast(msg, "ui_info")

func _maybe_prompt_update() -> void:
	if _update_prompted or Updater.available.is_empty():
		return
	if _update_overlay != null and is_instance_valid(_update_overlay):
		return
	if current_screen_name == "menu" or current_screen_name == "map":
		open_update_overlay()

func open_update_overlay() -> void:
	if Updater.available.is_empty():
		return
	if _update_overlay != null and is_instance_valid(_update_overlay):
		return
	_update_prompted = true
	var ov = load(SCR_UPDATE).new()
	ov.release = Updater.available.duplicate(true)
	_push_overlay(ov)
	_update_overlay = ov
	ov.closed.connect(func(): _close_overlay(ov))

# ---------------------------------------------------------------- toast
func show_toast(text: String, icon_id: String = "") -> void:
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
		_toast = null
	var f := UI.font(32, 700, "Body")
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var has_icon := icon_id != ""
	var w: float = min(1020.0, tw + (176.0 if has_icon else 88.0))
	var h := 86.0
	var holder := Control.new()
	holder.position = Vector2((UI.W - w) * 0.5, 256 + UI.safe_top)
	holder.size = Vector2(w, h)
	holder.z_index = 95
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var card := UI.card(Color("#3B2D4A"))
	card.position = Vector2.ZERO
	card.size = Vector2(w, h)
	holder.add_child(card)
	var text_x := 24.0
	if has_icon:
		var ic := UI.icon_rect(icon_id, 56)
		ic.position = Vector2(20, 13)
		ic.size = Vector2(56, 56)
		ic.z_index = 2
		holder.add_child(ic)
		text_x = 88.0
	var lbl := UI.label(text, 30, UI.VANILLA, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	lbl.position = Vector2(text_x, 0)
	lbl.size = Vector2(w - text_x - 20.0, h - 8.0)
	lbl.z_index = 2
	holder.add_child(lbl)
	_toast = holder
	holder.modulate = Color(1, 1, 1, 0)
	holder.position.y = 236.0 + UI.safe_top
	var tw1 := holder.create_tween()
	tw1.set_parallel(true)
	tw1.tween_property(holder, "modulate", Color(1, 1, 1, 1), 0.14)
	tw1.tween_property(holder, "position:y", 256.0 + UI.safe_top, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw1.set_parallel(false)
	tw1.tween_interval(1.9)
	tw1.tween_property(holder, "modulate", Color(1, 1, 1, 0), 0.25)
	tw1.tween_callback(func():
		if _toast == holder:
			_toast = null
		holder.queue_free()
	)

# ---------------------------------------------------------------- back / OS lifecycle
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_handle_back()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.save_game()
		if current_mode != null and is_instance_valid(current_mode):
			current_mode.set_app_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if current_mode != null and is_instance_valid(current_mode):
			current_mode.set_app_paused(false)
			_sync_mode_pause()
		Game.save_game()

func _handle_back() -> void:
	# Android can deliver the back notification twice in one press; treat a quick pair as one tap.
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_back_ms < 320:
		return
	_last_back_ms = now_ms
	if overlays.size() > 0:
		var top = overlays[overlays.size() - 1]
		if top == win_overlay:
			_on_win_map()
		elif top == _time_up_overlay:
			_on_time_up_map()
		elif top == pause_overlay:
			_on_pause_resume()
		else:
			_close_overlay(top)
		return
	if current_mode != null:
		open_pause_overlay()
		return
	if current_screen_name == "map":
		show_menu()
	elif current_screen_name == "menu":
		Game.save_game()
		get_tree().quit()
