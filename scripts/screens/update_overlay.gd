extends Control
## In-app update prompt: release notes, download progress, then hands off to the Android installer.

signal closed

var release: Dictionary = {}
var _status_label: Label
var _notes_label: Label
var _bar: Control
var _update_btn: Button
var _later_btn: Button
var _dim: ColorRect
var _hint_label: Label
var _ratio := 0.0
var _closed_after_ready := false

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	_dim = ColorRect.new()
	_dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.72)
	_dim.position = Vector2.ZERO
	_dim.size = Vector2(UI.W, UI.H)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	var version := str(release.get("version", "0.0.0"))
	var sh := ColorRect.new()
	sh.color = Color(0, 0, 0, 0.35)
	sh.position = Vector2(110, 408)
	sh.size = Vector2(860, 1140)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(100, 396)
	panel.size = Vector2(880, 1140)
	add_child(panel)

	# pixel icon badge
	var badge := UI.icon_rect("ui_star", 104)
	badge.position = Vector2(146, 438)
	badge.size = Vector2(104, 104)
	add_child(badge)
	var title := UI.label("Update available!", 54, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	title.position = Vector2(270, 432)
	title.size = Vector2(660, 72)
	add_child(title)
	var ver := UI.label("Version v%s is ready to install" % version, 30, UI.TEAL_TEXT, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	ver.position = Vector2(272, 500)
	ver.size = Vector2(660, 46)
	add_child(ver)

	# notes card
	var notes_card := UI.card(Color("#FFF8E6"))
	notes_card.position = Vector2(160, 576)
	notes_card.size = Vector2(760, 388)
	notes_card.z_index = 1
	add_child(notes_card)
	var notes_head := UI.label("What's new", 26, UI.DUSTY, 800, "Caps", HORIZONTAL_ALIGNMENT_LEFT, false)
	notes_head.position = Vector2(190, 594)
	notes_head.size = Vector2(680, 42)
	notes_head.z_index = 2
	add_child(notes_head)
	var notes := _clean_notes(str(release.get("notes", "")))
	if notes == "":
		notes = "A newer build of Cat Chaos Cleanup is available on GitHub."
	_notes_label = UI.label(notes, 28, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, true)
	_notes_label.position = Vector2(192, 642)
	_notes_label.size = Vector2(694, 300)
	_notes_label.z_index = 2
	_notes_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_notes_label.clip_contents = true
	add_child(_notes_label)
	_fit_notes_font(notes)

	_status_label = UI.label("The update downloads inside the app.", 29, UI.INK, 700, "Body")
	_status_label.position = Vector2(160, 978)
	_status_label.size = Vector2(760, 42)
	add_child(_status_label)

	_bar = Control.new()
	_bar.position = Vector2(160, 1030)
	_bar.size = Vector2(760, 46)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)

	_update_btn = UI.button("Update now", "ui_play", UI.MINT, Vector2(760, 132), 46, 76)
	_update_btn.position = Vector2(160, 1106)
	_update_btn.pressed.connect(_on_update_now)
	add_child(_update_btn)
	_later_btn = UI.button("Later", "ui_close", UI.FOG, Vector2(760, 112), 40, 64)
	_later_btn.position = Vector2(160, 1254)
	_later_btn.pressed.connect(_on_later)
	add_child(_later_btn)
	_hint_label = UI.label("Android will ask you to confirm the install. Your stars and streak are kept.", 24, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_CENTER, true)
	_hint_label.position = Vector2(170, 1374)
	_hint_label.size = Vector2(740, 100)
	add_child(_hint_label)

	UI.shift_content(self, UI.v_extra() * 0.5, [_dim])
	UI.fit_safe(self)
	UI.pop_in(panel, 0.0, 0.9, 0.42)
	UI.pop_in(badge, 0.1, 0.5, 0.4)
	UI.fade_in(title, 0.1, 0.28)
	UI.fade_in(ver, 0.14, 0.28)
	UI.pop_in(notes_card, 0.14, 0.94, 0.36)
	UI.pop_in(_update_btn, 0.24, 0.9, 0.38)
	UI.pop_in(_later_btn, 0.3, 0.9, 0.38)
	UI.fade_in(_hint_label, 0.34, 0.3)

	Updater.download_progress.connect(_on_progress)
	Updater.update_ready.connect(_on_ready)
	Updater.update_failed.connect(_on_failed)
	# if a download already finished before reopening, hand it straight back to the installer
	if Updater.status == "downloading":
		_set_busy(true)
		_status_label.text = "Downloading update..."
	elif Updater.status == "ready" and FileAccess.file_exists(Updater.downloaded_path):
		_set_busy(true)
		call_deferred("_reinstall_ready")

func _reinstall_ready() -> void:
	await get_tree().create_timer(0.35, true, false, true).timeout
	if Updater.status != "ready":
		return
	await _on_ready(Updater.downloaded_path)


func _fit_notes_font(notes: String) -> void:
	# Release notes vary from 1 to 5+ bullets. Shrink the body font until every wrapped line fits
	# inside the notes card (694 x 292) so long notes never spill over the status line below.
	var chosen := 18
	for fs in [28, 27, 26, 25, 24, 23, 22, 21, 20, 19, 18]:
		var f := UI.font(fs, 700, "Body")
		var raw := f.get_multiline_string_size(notes, HORIZONTAL_ALIGNMENT_LEFT, 694.0, fs)
		var lh := maxf(1.0, f.get_height(fs))
		var lines := int(round(raw.y / lh))
		var gap := float(maxi(3, int(fs * 0.16)))
		var total_h := raw.y + float(maxi(0, lines - 1)) * gap
		if total_h <= 290.0:
			chosen = fs
			break
	_notes_label.add_theme_font_override("font", UI.font(chosen, 700, "Body"))
	_notes_label.add_theme_font_size_override("font_size", chosen)
	_notes_label.add_theme_constant_override("line_spacing", maxi(2, int(chosen * 0.12)))

func _clean_notes(raw: String) -> String:
	# Release bodies are markdown; turn them into a short plain-text summary that fits the card.
	var out: Array[String] = []
	for raw_line in raw.replace("\r", "").split("\n"):
		var line := raw_line.strip_edges()
		if line == "" or line.begins_with("# ") or line.begins_with("```"):
			continue
		while line.begins_with("## ") or line.begins_with("# "):
			line = line.substr(line.find(" ") + 1).strip_edges()
		var bullet := line.begins_with("- ") or line.begins_with("* ")
		if bullet:
			line = line.substr(2).strip_edges()
		line = line.replace("**", "").replace("__", "").replace("`", "").replace("_", " ")
		if line == "":
			continue
		out.append(("- " + line) if bullet else line)
	var joined := "\n".join(out)
	if joined.length() > 300:
		joined = joined.substr(0, 296)
		var cut := joined.rfind("\n")
		if cut > 180:
			joined = joined.substr(0, cut)
		joined = joined.strip_edges() + " …"
	return joined

func _draw_bar() -> void:
	if _bar == null:
		return
	var w := _bar.size.x
	var h := _bar.size.y
	_bar.draw_style_box(UI.flat_style(UI.INK, 23, 0, Color.TRANSPARENT, 7, UI.alpha(UI.INK, 0.20), Vector2(0, 4)), Rect2(0, 0, w, h))
	_bar.draw_style_box(UI.flat_style(Color("#4A3A5C"), 19), Rect2(4, 4, w - 8, h - 8))
	var fw := (w - 16.0) * clampf(_ratio, 0.0, 1.0)
	if fw > 4.0:
		_bar.draw_style_box(UI.flat_style(UI.darken(UI.MINT, 0.22), 17), Rect2(8, 7, fw, h - 14))
		_bar.draw_style_box(UI.flat_style(UI.MINT, 17), Rect2(8, 7, fw, h - 20))
		_bar.draw_style_box(UI.flat_style(Color(1, 1, 1, 0.45), 8), Rect2(16, 10, maxf(4.0, fw - 16.0), 8))
	var f := UI.font(27, 600, "Display")
	var txt := "%d%%" % int(round(_ratio * 100.0))
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	_bar.draw_string_outline(f, Vector2((w - tw) * 0.5, h * 0.5 + 9.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, 8, UI.INK)
	_bar.draw_string(f, Vector2((w - tw) * 0.5, h * 0.5 + 9.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, UI.VANILLA)

func _set_busy(busy: bool) -> void:
	UI.set_btn_enabled(_update_btn, not busy)
	UI.set_btn_enabled(_later_btn, not busy)

func _on_update_now() -> void:
	if Updater.status == "downloading" or Updater.status == "ready":
		return
	_ratio = 0.0
	_bar.queue_redraw()
	_set_busy(true)
	_status_label.text = "Starting download..."
	_status_label.modulate = Color(1, 1, 1, 1)
	_hint_label.text = "Keep the app open while the update downloads."
	Updater.download_and_install()

func _on_later() -> void:
	if Updater.status == "downloading" or Updater.status == "ready":
		return
	closed.emit()

func _on_progress(ratio: float, received: int, total: int) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)
	_bar.queue_redraw()
	var mb_got := float(received) / 1048576.0
	var mb_all := float(total) / 1048576.0
	if mb_all > 0.1:
		_status_label.text = "Downloading update...  %.1f / %.1f MB" % [mb_got, mb_all]
	else:
		_status_label.text = "Downloading update...  %.1f MB" % mb_got

func _on_ready(_path: String) -> void:
	_ratio = 1.0
	_bar.queue_redraw()
	_status_label.text = "Download complete! Opening Android installer..."
	_hint_label.text = "If nothing opened, allow installs from this source, then tap Install update on the menu."
	Updater.install_downloaded()
	_closed_after_ready = true
	await get_tree().create_timer(1.4, true, false, true).timeout
	closed.emit()

func _on_failed(message: String) -> void:
	_status_label.text = message
	_hint_label.text = "Check your connection and try again. You can also tap Later and open GitHub."
	_set_busy(false)
