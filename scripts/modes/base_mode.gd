class_name BaseMode
extends Control
## Shared gameplay shell: pixel backdrop, top HUD (pause, hint, undo, restart), timer,
## progress bar, star rules, before/after screen capture and win hand-off.

signal completed(result: Dictionary)
signal pause_requested
signal time_up(level: Dictionary)

const HUD_BTN := 128

var app = null
var level: Dictionary = {}
var cfg: Dictionary = {}
var hints_used := 0
var boo_boos := 0
var elapsed := 0.0
var par_time := 0
var time_limit := 0
var timed_out := false
var completed_flag := false
var running := true
var _overlay_paused := false
var _app_paused := false

var bg_top: Color = Color("#FFE7A8")
var bg_bottom: Color = Color("#FFB98A")
var bg_accent: Color = Color("#7CC7FF")
var progress_color: Color = Color("#7FE3C0")
var ba_fit := false
var before_tex: ImageTexture = null
var after_tex: ImageTexture = null
var _ba_rect := Rect2(0, 0, 1080, 1080)

var _progress_text := ""
var _progress_ratio := 0.0
var _progress_ctl: Control
var _title_label: Label
var _undo_btn: Button
var _back_btn: Button
var _last_clock_sec := -1
var _done_par_time := 0
var _capture_running := false

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mode_setup()
	cfg = level.get("config", {})
	par_time = int(level.get("par_time", 0))
	time_limit = int(level.get("time_limit", par_time * 2 + 10))
	if time_limit <= 0:
		time_limit = 60
	_ba_rect = _get_ba_rect()
	_build_hud()
	build_mode()
	_refresh_progress()
	_refresh_undo()
	queue_redraw()
	_queue_before_capture()

# ---- virtuals -------------------------------------------------------------
func _mode_setup() -> void:
	pass

func build_mode() -> void:
	pass

func _get_ba_rect() -> Rect2:
	return _ba_rect

func _hint() -> void:
	pass

func _undo() -> void:
	pass

func _has_undo() -> bool:
	return false

# ---- drawing --------------------------------------------------------------
func _draw() -> void:
	UI.draw_pixel_backdrop(self, bg_top, bg_bottom, bg_accent)

# ---- HUD ------------------------------------------------------------------
func _build_hud() -> void:
	var left_hand := bool(Game.settings.get("left_hand", false))
	var util_x: Array[int] = []
	var back_x := 36
	if left_hand:
		util_x = [36, 172, 308]
		back_x = UI.W - 36 - HUD_BTN
	else:
		util_x = [UI.W - 36 - (HUD_BTN * 3 + 16), UI.W - 36 - (HUD_BTN * 2 + 8), UI.W - 36 - HUD_BTN]
	_back_btn = UI.icon_button("ui_pause", UI.PEACH, HUD_BTN, 0.66)
	_back_btn.position = Vector2(back_x, 40)
	_back_btn.pressed.connect(_on_pause_pressed)
	add_child(_back_btn)

	var hint_btn := UI.icon_button("ui_hint", UI.BUTTER, HUD_BTN, 0.66)
	hint_btn.position = Vector2(util_x[0], 40)
	hint_btn.pressed.connect(func(): Audio.play("tap", 1.0, -5.0); use_hint())
	add_child(hint_btn)
	_undo_btn = UI.icon_button("ui_undo", UI.SKY, HUD_BTN, 0.66)
	_undo_btn.position = Vector2(util_x[1], 40)
	_undo_btn.pressed.connect(func(): undo())
	add_child(_undo_btn)
	var restart_btn := UI.icon_button("ui_restart", UI.LILAC, HUD_BTN, 0.66)
	restart_btn.position = Vector2(util_x[2], 40)
	restart_btn.pressed.connect(func(): ask_restart())
	add_child(restart_btn)

	var title_x := 176.0
	var title_w := 452.0
	if left_hand:
		title_x = 444.0
		title_w = 452.0
	_title_label = UI.label(str(level.get("title", "")), 38, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_CENTER, false)
	_title_label.position = Vector2(title_x, 34)
	_title_label.size = Vector2(title_w, 78)
	_title_label.clip_text = true
	add_child(_title_label)
	var is_daily := bool(level.get("is_daily", false))
	var sub_text := "Daily Tidy Challenge"
	if not is_daily:
		sub_text = "Level %02d · %s" % [int(level.get("index", 0)), str(level.get("mode_name", ""))]
	if par_time > 0:
		sub_text += " · 3★ par %s" % UI.fmt_time(par_time)
	var sub := UI.label(sub_text, 25, UI.DUSTY, 600, "Pixel", HORIZONTAL_ALIGNMENT_CENTER, false)
	sub.position = Vector2(title_x, 106)
	sub.size = Vector2(title_w, 40)
	sub.clip_text = true
	add_child(sub)

	_progress_ctl = Control.new()
	_progress_ctl.position = Vector2(36, 188)
	_progress_ctl.size = Vector2(1008, 48)
	_progress_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_ctl.draw.connect(_draw_progress_bar)
	add_child(_progress_ctl)

func _draw_progress_bar() -> void:
	if _progress_ctl == null:
		return
	var c := _progress_ctl
	var w := c.size.x
	var h := c.size.y
	c.draw_rect(Rect2(0, 0, w, h), UI.INK)
	var inner := Rect2(4, 4, w - 8, h - 8)
	c.draw_rect(inner, Color("#5B4A6B"))
	c.draw_rect(Rect2(4, 4, w - 8, 4), UI.FOG)
	var fw := int(round(inner.size.x * clampf(_progress_ratio, 0.0, 1.0)))
	if fw > 0:
		c.draw_rect(Rect2(inner.position, Vector2(fw, inner.size.y)), progress_color)
		c.draw_rect(Rect2(inner.position, Vector2(fw, 6)), UI.lighten(progress_color, 0.38))
		c.draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 6), Vector2(fw, 6)), UI.darken(progress_color, 0.26))
		# chunky 16-bit progress notches
		var nx := 18
		while nx < fw:
			c.draw_rect(Rect2(inner.position + Vector2(nx, 10), Vector2(3, inner.size.y - 20)), UI.darken(progress_color, 0.12))
			nx += 18
	var remain := int(ceil(maxf(0.0, float(time_limit) - elapsed)))
	var txt := "%s  ·  %s" % [UI.fmt_time(remain), _progress_text]
	var f := UI.font(30, 700, "Pixel")
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var pos := Vector2((w - tw) * 0.5, 35)
	var urgent := remain <= 10
	c.draw_string_outline(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 10, UI.VANILLA)
	c.draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UI.DEEP_CORAL if urgent else UI.INK)
	if urgent and not completed_flag:
		c.draw_rect(Rect2(0, 0, w, h), UI.DEEP_CORAL, false, 5)

func _set_progress(text: String, ratio: float) -> void:
	_progress_text = text
	_progress_ratio = clampf(ratio, 0.0, 1.0)
	_refresh_progress()

func _refresh_progress() -> void:
	if _progress_ctl != null:
		_progress_ctl.queue_redraw()

func _refresh_undo() -> void:
	if _undo_btn != null:
		UI.set_btn_enabled(_undo_btn, _has_undo())

# ---- lifecycle ------------------------------------------------------------
func _can_run() -> bool:
	return running and not completed_flag and not _overlay_paused and not _app_paused

func _process(delta: float) -> void:
	# The countdown keeps running while the pause/settings overlays are open, so pausing is not a
	# free thinking break. Backgrounding the app (Home) sets _app_paused and freezes both game and clock.
	if running and not completed_flag and not timed_out and not _app_paused:
		elapsed += delta
		var remain := maxf(0.0, float(time_limit) - elapsed)
		var remain_sec := int(ceil(remain))
		if remain_sec != _last_clock_sec:
			_last_clock_sec = remain_sec
			_refresh_progress()
			if remain_sec <= 10 and remain_sec > 0:
				Audio.play("tap", 0.82 if remain_sec > 5 else 0.72, -11.0)
		if elapsed >= float(time_limit):
			_trigger_time_up()

func _trigger_time_up() -> void:
	if completed_flag or timed_out:
		return
	timed_out = true
	completed_flag = true
	running = false
	elapsed = float(time_limit)
	_refresh_progress()
	time_up.emit(level)

func set_overlay_paused(p: bool) -> void:
	_overlay_paused = p

func set_app_paused(p: bool) -> void:
	_app_paused = p

func _on_pause_pressed() -> void:
	if completed_flag:
		return
	pause_requested.emit()

func ask_restart() -> void:
	if completed_flag:
		return
	if app != null:
		app.confirm_restart()

func use_hint() -> void:
	if not _can_run() or completed_flag:
		return
	_hint()

func undo() -> void:
	if not _can_run() or completed_flag:
		return
	if not _has_undo():
		Audio.play("wrong", 1.0, -8.0)
		return
	_undo()

# ---- star rules + completion ---------------------------------------------
func calc_stars() -> int:
	if timed_out:
		return 0
	var stars := 1
	if hints_used == 0:
		stars += 1
	if par_time > 0 and elapsed <= float(par_time):
		stars += 1
	return clampi(stars, 1, 3)

func finish_level() -> void:
	if completed_flag:
		return
	completed_flag = true
	running = false
	var stars := calc_stars()
	await get_tree().create_timer(0.34, true, false, true).timeout
	await _capture_after()
	var result := {
		"level": level, "stars": stars, "elapsed": elapsed, "hints_used": hints_used,
		"par_time": par_time, "time_limit": time_limit,
		"before_tex": before_tex, "after_tex": after_tex, "ba_fit": ba_fit, "debug_skip": false,
	}
	completed.emit(result)

func debug_skip() -> void:
	if completed_flag:
		return
	completed_flag = true
	running = false
	hints_used = 0
	if par_time > 0:
		elapsed = min(elapsed, float(par_time) * 0.6)
	await get_tree().create_timer(0.15, true, false, true).timeout
	await _capture_after()
	var result := {
		"level": level, "stars": 3, "elapsed": elapsed, "hints_used": hints_used,
		"par_time": par_time, "time_limit": time_limit,
		"before_tex": before_tex, "after_tex": after_tex, "ba_fit": ba_fit, "debug_skip": true,
	}
	completed.emit(result)

# ---- before / after snapshots --------------------------------------------
func _queue_before_capture() -> void:
	if _capture_running:
		return
	_capture_running = true
	await get_tree().process_frame
	await get_tree().process_frame
	if not _is_headless():
		await RenderingServer.frame_post_draw
	before_tex = _capture_rect(_ba_rect)
	_capture_running = false

func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"

func _capture_after() -> void:
	await get_tree().process_frame
	if not _is_headless():
		await RenderingServer.frame_post_draw
	if _is_headless():
		after_tex = null
	else:
		after_tex = _capture_rect(_ba_rect)

func _capture_rect(rect: Rect2) -> ImageTexture:
	if _is_headless():
		return null
	var tex := get_viewport().get_texture()
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.is_empty():
		return null
	var vsize := get_viewport().get_visible_rect().size
	if vsize.x <= 0.0 or vsize.y <= 0.0:
		return null
	var sx := float(img.get_width()) / vsize.x
	var sy := float(img.get_height()) / vsize.y
	var r := Rect2i(int(round(rect.position.x * sx)), int(round(rect.position.y * sy)), int(round(rect.size.x * sx)), int(round(rect.size.y * sy)))
	r = r.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if r.size.x < 16 or r.size.y < 16:
		return null
	var crop := img.get_region(r)
	return ImageTexture.create_from_image(crop)

# ---- desktop convenience keys (safe to ignore on touch) -------------------
func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if completed_flag:
		return
	match event.keycode:
		KEY_ESCAPE:
			pause_requested.emit()
		KEY_H:
			use_hint()
		KEY_Z:
			undo()
		KEY_R:
			ask_restart()
