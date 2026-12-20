extends Control
## Win celebration: Gemini celebration art, popping stars, before/after slider, next/replay/map.

signal next_requested
signal story_requested
signal replay_requested
signal map_requested
signal home_requested

const WIN_WORDS := {
	"tidy": "Tidy-riffic!",
	"sand": "Reveal-tastic!",
	"shelf": "Shelf Sparkle!",
	"clean": "Spotless!",
	"merge": "Makeover Magic!",
}

var result: Dictionary = {}
var _star_nodes: Array[TextureRect] = []
var _star_row_center := Vector2(540, 690)
var _unlock_label: Label
var _primary_btn: Button
var _info_line := ""
var _is_daily := false
var _has_next := false
var _has_story := false
var _next_id := ""
var _animated := false

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	var dim := ColorRect.new()
	dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.64)
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var level: Dictionary = result.get("level", {})
	_is_daily = bool(level.get("is_daily", false))
	_next_id = str(level.get("next", ""))
	_has_next = (not _is_daily) and _next_id != ""
	_has_story = (not _is_daily) and bool(result.get("new_story", false))
	var stars := int(result.get("stars", 1))

	# rounded storybook panel
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(44, 100)
	panel.size = Vector2(992, 1712)
	add_child(panel)

	# header art (Gemini celebration illustration, contained in a warm pixel plate)
	var head := UI.card(Color("#FFDDB8"))
	head.position = Vector2(66, 122)
	head.size = Vector2(948, 440)
	add_child(head)
	var art := UI.icon_rect("art_celebration", 660)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(210, 122)
	art.size = Vector2(660, 440)
	add_child(art)
	# side pixel sparkles
	for sp in [[96, 176, 26, UI.GOLD], [950, 196, 20, UI.CORAL], [112, 486, 16, UI.TEAL], [944, 452, 24, UI.SKY]]:
		var sq := ColorRect.new()
		sq.color = sp[3]
		sq.position = Vector2(float(sp[0]), float(sp[1]))
		sq.size = Vector2(float(sp[2]), float(sp[2]))
		sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(sq)

	# title ribbon
	var ribbon := UI.card(UI.GOLD)
	ribbon.position = Vector2(250, 524)
	ribbon.size = Vector2(580, 92)
	ribbon.z_index = 3
	add_child(ribbon)
	var mode := str(level.get("mode", "tidy"))
	var word := str(WIN_WORDS.get(mode, "Hooray!"))
	var title := UI.label(word, 52, UI.INK, 600, "Display")
	title.position = Vector2(260, 534)
	title.size = Vector2(560, 70)
	title.z_index = 4
	add_child(title)

	# stars
	for i in 3:
		var st := TextureRect.new()
		st.texture = Assets.tex("ui_star_empty")
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		st.size = Vector2(126, 126)
		st.position = Vector2(540.0 + float(i - 1) * 142.0 - 63.0, 690.0 - 63.0)
		st.pivot_offset = st.size * 0.5
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(st)
		_star_nodes.append(st)

	var full_title := str(level.get("title", ""))
	if _is_daily:
		full_title = "Daily Tidy"
	var elapsed := float(result.get("elapsed", 0.0))
	var sub_txt := "%s  ·  %s" % [full_title, UI.fmt_time(elapsed)]
	if bool(result.get("debug_skip", false)):
		sub_txt += "  ·  debug skip"
	var sub := UI.label(sub_txt, 31, UI.INK, 700, "Body")
	sub.position = Vector2(120, 764)
	sub.size = Vector2(840, 42)
	add_child(sub)

	# before / after slider
	var slider := BeforeAfterSlider.new()
	slider.position = Vector2(100, 828)
	slider.size = Vector2(880, 552)
	slider.configure(result.get("before_tex", null), result.get("after_tex", null), bool(result.get("ba_fit", false)))
	add_child(slider)

	# info + unlock line
	_unlock_label = UI.label("", 31, UI.TEAL, 600, "Display")
	_unlock_label.position = Vector2(120, 1390)
	_unlock_label.size = Vector2(840, 44)
	add_child(_unlock_label)
	_compute_info(stars)

	# primary button: a first clear leads into the story page reward first
	var primary_text := "Next Level" if _has_next else "Back to Map"
	var primary_icon := "ui_play" if _has_next else "ui_home"
	var primary_col := UI.MINT
	if _has_story:
		primary_text = "Story Page"
		primary_icon = "ui_story"
		primary_col = UI.GOLD
	_primary_btn = UI.button(primary_text, primary_icon, primary_col, Vector2(860, 152), 48, 82)
	_primary_btn.position = Vector2(110, 1448)
	_primary_btn.pressed.connect(_on_primary)
	add_child(_primary_btn)

	# secondary row
	var replay := UI.button("Replay", "ui_restart", UI.BUTTER, Vector2(418, 124), 40, 72)
	replay.position = Vector2(110, 1620)
	replay.pressed.connect(func(): replay_requested.emit())
	add_child(replay)
	var sec2_text := "Map" if _has_next else "Home"
	var sec2_icon := "ui_back" if _has_next else "ui_home"
	var sec2 := UI.button(sec2_text, sec2_icon, UI.SKY, Vector2(418, 124), 40, 72)
	sec2.position = Vector2(552, 1620)
	sec2.pressed.connect(func():
		if _has_next:
			map_requested.emit()
		else:
			home_requested.emit()
	)
	add_child(sec2)
	UI.shift_content(self, UI.v_extra() * 0.5, [dim])
	UI.fit_safe(self)
	UI.pop_in(panel, 0.0, 0.9, 0.46)
	UI.pop_in(head, 0.08, 0.9, 0.42)
	UI.pop_in(art, 0.1, 0.9, 0.42)
	UI.pop_in(ribbon, 0.22, 0.6, 0.42)
	UI.fade_in(title, 0.24, 0.3)
	UI.fade_in(sub, 0.3, 0.3)
	UI.fade_in(slider, 0.3, 0.32)
	UI.fade_in(_unlock_label, 0.38, 0.3)
	UI.pop_in(_primary_btn, 0.34, 0.9, 0.42)
	UI.pop_in(replay, 0.4, 0.9, 0.4)
	UI.pop_in(sec2, 0.46, 0.9, 0.4)

func _compute_info(stars: int) -> void:
	var new_best := bool(result.get("debug_skip", false))
	# App injects completion info into result before the overlay opens
	if _is_daily:
		var streak := int(result.get("daily_streak", 0))
		if bool(result.get("daily_new", false)):
			_info_line = "Daily done!  %d-day streak" % streak
		else:
			_info_line = "Daily replay  ·  %d-day streak" % streak
		_unlock_label.modulate = Color(UI.TEAL.r, UI.TEAL.g, UI.TEAL.b, 1.0)
	elif bool(result.get("unlocked_next", false)):
		_info_line = "New room step unlocked!"
	elif stars == 3:
		_info_line = "Perfection! Speedy and hint-free."
	elif int(result.get("hints_used", 0)) > 0:
		_info_line = "Nice tidy! No hints + beat par for 3 stars."
	elif float(result.get("elapsed", 0.0)) > float(result.get("par_time", 0)):
		_info_line = "So close! Beat %s for the third star." % UI.fmt_time(float(result.get("par_time", 0)))
	else:
		_info_line = "Lovely work! Replay any time."
	if new_best and bool(result.get("debug_skip", false)):
		_info_line = "Debug skip · stars granted"
	if _has_story:
		_info_line = "New story page + collectible unlocked!"
		_unlock_label.modulate = Color(UI.CORAL.r, UI.CORAL.g, UI.CORAL.b, 1.0)
	_unlock_label.text = _info_line

func _on_primary() -> void:
	if _has_story:
		story_requested.emit()
	elif _has_next:
		next_requested.emit()
	else:
		map_requested.emit()

func _animate() -> void:
	if _animated:
		return
	_animated = true
	var stars := int(result.get("stars", 1))
	await get_tree().create_timer(0.2, true, false, true).timeout
	UI.confetti(78)
	Audio.play("win", 1.0, -2.0)
	Audio.meow("random")
	UI.haptic(25)
	for i in 3:
		var st := _star_nodes[i]
		if i < stars:
			st.texture = Assets.tex("ui_star")
			st.scale = Vector2(0.2, 0.2)
			var c := st.position + st.size * 0.5
			UI.burst(c, UI.GOLD, 18, "sparkle", 1.1)
			UI.burst(c, UI.VANILLA, 8, "circle", 0.8)
			st.rotation = -0.22
			var tw := st.create_tween()
			tw.set_parallel(true)
			tw.tween_property(st, "scale", Vector2(1.36, 1.36), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(st, "rotation", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.set_parallel(false)
			tw.tween_property(st, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			Audio.play("star%d" % (i + 1), 1.0, -3.0)
			UI.haptic(15)
			await get_tree().create_timer(0.26, true, false, true).timeout
		else:
			Audio.play("wrong", 1.0, -10.0)
			st.scale = Vector2(0.92, 0.92)
			var tw2 := st.create_tween()
			tw2.tween_property(st, "scale", Vector2(1.0, 1.0), 0.12)
			await get_tree().create_timer(0.08, true, false, true).timeout
	if bool(result.get("unlocked_next", false)) or bool(result.get("daily_new", false)):
		Audio.play("unlock", 1.0, -5.0)
