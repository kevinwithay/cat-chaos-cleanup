extends Control
## Settings overlay: sound, music, haptics, timed-challenges info (always on), left-hand layout, auto-update check.

signal closed

const ROWS := [
	["sound", "ui_sound", "Sound", "Snaps, pops, sparkles and meows", "#7FE3C0"],
	["music", "ui_music", "Music", "Cosy looping background tune", "#B79BFF"],
	["haptics", "ui_haptics", "Haptics", "Gentle little vibration ticks", "#FFB98A"],
	["timed_info", "ui_timer", "Timed challenges", "Every level and Daily Tidy is on the clock", "#7CC7FF"],
	["left_hand", "ui_hand", "Left-hand layout", "Mirror the top buttons (next level)", "#FFD45C"],
	["update_check", "ui_check", "Auto-update check", "Ask GitHub for a newer build on launch", "#B9E8D0"],
]

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 44
	var dim := ColorRect.new()
	dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.66)
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var tools_h := 124.0 if Game.debug_tools else 0.0
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(64, 190)
	panel.size = Vector2(952, 1326.0 + tools_h)
	add_child(panel)
	var title := UI.label("Settings", 64, UI.INK, 600, "Display")
	title.position = Vector2(104, 208)
	title.size = Vector2(500, 84)
	add_child(title)
	var close_btn := UI.icon_button("ui_close", UI.CORAL, 104, 0.56)
	close_btn.position = Vector2(884, 200)
	close_btn.pressed.connect(func(): closed.emit())
	add_child(close_btn)

	var pop_nodes: Array = []
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var key := str(row[0])
		var col := Color(str(row[4]))
		var ry := 310.0 + float(i) * 130.0
		var card := UI.card(col.lerp(UI.VANILLA, 0.72))
		card.position = Vector2(104, ry)
		card.size = Vector2(872, 120)
		card.z_index = 1
		add_child(card)
		var icon := UI.icon_rect(str(row[1]), 78)
		icon.position = Vector2(122, ry + 21)
		icon.size = Vector2(78, 78)
		icon.z_index = 2
		add_child(icon)
		var tl := UI.label(str(row[2]), 38, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
		tl.position = Vector2(216, ry + 14)
		tl.size = Vector2(600, 48)
		tl.z_index = 2
		add_child(tl)
		var sl := UI.label(str(row[3]), 25, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
		sl.position = Vector2(218, ry + 62)
		sl.size = Vector2(560, 40)
		sl.z_index = 2
		add_child(sl)
		if key == "timed_info":
			var badge_card := UI.card(UI.MINT)
			badge_card.position = Vector2(838, ry + 16)
			badge_card.size = Vector2(104, 88)
			badge_card.z_index = 3
			add_child(badge_card)
			var badge_lbl := UI.label("ON", 32, UI.INK, 600, "Display")
			badge_lbl.position = Vector2(838, ry + 16)
			badge_lbl.size = Vector2(104, 82)
			badge_lbl.z_index = 4
			add_child(badge_lbl)
			pop_nodes.append(badge_card)
		else:
			var sw := ToggleSwitch.new()
			sw.position = Vector2(826, ry + 24)
			sw.size = Vector2(128, 72)
			sw.z_index = 3
			sw.set_on(bool(Game.settings.get(key, true)), false)
			sw.toggled.connect(_on_toggle.bind(key))
			add_child(sw)
			pop_nodes.append(sw)
			# the whole row is the tap target, not just the small pill
			var row_hit := Control.new()
			row_hit.position = Vector2(104, ry)
			row_hit.size = Vector2(872, 120)
			row_hit.z_index = 2
			row_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			row_hit.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
					sw.flip()
			)
			add_child(row_hit)
			move_child(row_hit, sw.get_index())

	# progress summary + manual check
	var stat_card := UI.card(Color("#D6F6E3"))
	stat_card.position = Vector2(104, 1096)
	stat_card.size = Vector2(872, 112)
	stat_card.z_index = 1
	add_child(stat_card)
	var star := UI.icon_rect("ui_star", 64)
	star.position = Vector2(124, 1120)
	star.size = Vector2(64, 64)
	star.z_index = 2
	add_child(star)
	var stat_label := UI.label(_stats_text(), 31, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	stat_label.position = Vector2(204, 1122)
	stat_label.size = Vector2(580, 58)
	stat_label.z_index = 2
	add_child(stat_label)
	var check_btn := UI.button("Check", "", UI.SKY, Vector2(190, 92), 34)
	check_btn.position = Vector2(772, 1106)
	check_btn.z_index = 3
	check_btn.pressed.connect(_on_check_now)
	add_child(check_btn)

	var reset_btn := UI.button("Reset progress", "ui_restart", Color("#FFD9C2"), Vector2(872, 112), 40, 66)
	reset_btn.position = Vector2(104, 1224)
	reset_btn.pressed.connect(_on_reset)
	add_child(reset_btn)
	var debug_btn := UI.button("Debug menu", "ui_info", UI.FOG, Vector2(872, 104), 38, 62)
	debug_btn.position = Vector2(104, 1348)
	debug_btn.pressed.connect(_on_debug)
	debug_btn.visible = Game.debug_tools
	add_child(debug_btn)

	var f1 := UI.label("Cat Chaos Cleanup  ·  v%s  ·  100 levels" % [Updater.current_version()], 25, UI.INK, 700, "Body")
	f1.position = Vector2(104, 1356.0 + tools_h)
	f1.size = Vector2(872, 36)
	f1.modulate = Color(1, 1, 1, 0.78)
	f1.mouse_filter = Control.MOUSE_FILTER_STOP
	f1.gui_input.connect(_on_version_tap)
	add_child(f1)
	var f2 := UI.label("No accounts, no ads, no analytics. Progress saves on this device only.", 24, UI.DUSTY, 700, "Body")
	f2.position = Vector2(104, 1394.0 + tools_h)
	f2.size = Vector2(872, 36)
	add_child(f2)
	var f3 := UI.label("The only network use is the auto-update check and download.", 24, UI.DUSTY, 700, "Body")
	f3.position = Vector2(104, 1430.0 + tools_h)
	f3.size = Vector2(872, 36)
	add_child(f3)
	UI.shift_content(self, UI.v_extra() * 0.5, [dim])
	UI.fit_safe(self)
	UI.pop_in(panel, 0.0, 0.9, 0.42)
	UI.fade_in(title, 0.08, 0.28)
	UI.pop_in(close_btn, 0.1, 0.7, 0.35)
	for k in pop_nodes.size():
		UI.pop_in(pop_nodes[k], 0.12 + float(k) * 0.035, 0.84, 0.34)
	UI.pop_in(stat_card, 0.26, 0.9, 0.34)
	UI.pop_in(check_btn, 0.3, 0.86, 0.34)
	UI.pop_in(reset_btn, 0.34, 0.9, 0.36)
	UI.pop_in(debug_btn, 0.38, 0.9, 0.36)

func _stats_text() -> String:
	var streak := int(Game.daily.get("streak", 0))
	var pages := Game.total_story_pages()
	return "%d / %d ★  ·  Story %d / 100" % [Game.total_stars(), Game.max_stars(), pages]

func _on_toggle(on: bool, key: String) -> void:
	Game.set_setting(key, on)
	if key == "left_hand":
		UI.toast("Top buttons mirror on the next level.", "ui_hand")
	elif key == "update_check":
		if on:
			UI.toast("Checking GitHub for updates...", "ui_restart")
			Updater.check_for_update(true)
		else:
			UI.toast("Auto-update checks are off.", "ui_info")
	elif key == "haptics" and on:
		UI.haptic(20)

var _version_taps := 0
func _on_version_tap(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
		return
	_version_taps += 1
	if _version_taps >= 7 and not Game.debug_tools:
		Game.debug_tools = true
		UI.toast("Playtest tools unlocked until the app closes.", "ui_info")
		closed.emit()

func _on_check_now() -> void:
	UI.toast("Checking GitHub for updates...", "ui_restart")
	Updater.check_for_update(true)

func _on_reset() -> void:
	var app = UI.app
	if app != null and app.has_method("confirm_reset_progress"):
		app.confirm_reset_progress()

func _on_debug() -> void:
	var app = UI.app
	if app != null and app.has_method("open_debug_overlay"):
		app.open_debug_overlay()
