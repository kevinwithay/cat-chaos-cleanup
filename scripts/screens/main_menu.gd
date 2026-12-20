extends Control
## Main menu: logo, live 3D hero diorama of the three cats, PLAY, Daily Tidy, Settings, Story, How to play.

signal play_requested
signal daily_requested
signal settings_requested
signal howto_requested
signal story_requested

const TOP := Color("#FFE7A8")
const BOTTOM := Color("#B79BFF")
const HERO_RECT := Rect2(60, 512, 960, 640)

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.attach_atmosphere(self, TOP, BOTTOM, UI.CORAL, "paws", 1.0)
	queue_redraw()

	# floating logo with a soft idle sway
	var logo := TextureRect.new()
	logo.texture = Assets.tex("logo_title")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(60, 44)
	logo.size = Vector2(960, 480)
	logo.pivot_offset = logo.size * 0.5
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)

	# hero: rounded frame holding the live 3D diorama
	var hero_shadow := Panel.new()
	hero_shadow.position = HERO_RECT.position + Vector2(0, 12)
	hero_shadow.size = HERO_RECT.size
	hero_shadow.add_theme_stylebox_override("panel", UI.flat_style(Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22), 34, 0, Color.TRANSPARENT, 18, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.20), Vector2(0, 8)))
	hero_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero_shadow)

	var hero_frame := Panel.new()
	hero_frame.position = HERO_RECT.position
	hero_frame.size = HERO_RECT.size
	hero_frame.add_theme_stylebox_override("panel", UI.flat_style(Color("#3B2D4A"), 34))
	hero_frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	hero_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero_frame)
	var dio := HeroDiorama3D.new()
	dio.name = "HeroDiorama"
	dio.position = Vector2.ZERO
	dio.size = HERO_RECT.size
	hero_frame.add_child(dio)

	var frame_line := Panel.new()
	frame_line.position = HERO_RECT.position
	frame_line.size = HERO_RECT.size
	frame_line.add_theme_stylebox_override("panel", UI.flat_style(Color.TRANSPARENT, 34, 6, UI.INK))
	frame_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_line.z_index = 2
	add_child(frame_line)

	# hero glints
	for g in [[HERO_RECT.end.x - 52.0, HERO_RECT.position.y + 44.0, 15.0, UI.CREAM], [HERO_RECT.position.x + 44.0, HERO_RECT.end.y - 44.0, 12.0, UI.GOLD]]:
		var gl := Control.new()
		gl.position = Vector2(float(g[0]) - 24.0, float(g[1]) - 24.0)
		gl.size = Vector2(48, 48)
		gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gl.z_index = 3
		gl.draw.connect(func():
			UI.draw_sparkle(gl, Vector2(24, 24), float(g[2]), g[3])
		)
		add_child(gl)
		UI.breathe(gl, 0.7, 1.15, 2.4 + float(g[2]) * 0.04)

	# location tag
	var tag := UI.card(UI.CREAM)
	tag.position = Vector2(82, 532)
	tag.size = Vector2(372, 74)
	tag.z_index = 3
	add_child(tag)
	var tag_paw := UI.icon_rect("ui_paw", 38)
	tag_paw.position = Vector2(98, 550)
	tag_paw.size = Vector2(38, 38)
	tag_paw.z_index = 4
	add_child(tag_paw)
	var tag_lbl := UI.label("Nora's Cozy House", 32, UI.INK, 600, "Display")
	tag_lbl.position = Vector2(142, 541)
	tag_lbl.size = Vector2(300, 48)
	tag_lbl.z_index = 4
	add_child(tag_lbl)

	# drag hint pill on the hero floor
	var hint := UI.card(Color("#FFF8E8"))
	hint.position = Vector2(HERO_RECT.end.x - 262.0, HERO_RECT.end.y - 66.0)
	hint.size = Vector2(236, 48)
	hint.z_index = 6
	add_child(hint)
	var hint_lbl := UI.label("Drag to look around", 23, UI.INK, 700, "Body")
	hint_lbl.position = hint.position
	hint_lbl.size = Vector2(236, 42)
	hint_lbl.z_index = 7
	add_child(hint_lbl)

	# update pill (only when GitHub has a newer release or an update is downloaded and waiting for install)
	var upd_btn_ref: Button = null
	if not Updater.available.is_empty():
		var upd_label := "Install update" if Updater.status == "ready" else "Update v%s" % str(Updater.available.get("version", "now"))
		upd_btn_ref = UI.button(upd_label, "ui_star", UI.GOLD, Vector2(330, 96), 32, 56)
		upd_btn_ref.position = Vector2(668, 524)
		upd_btn_ref.z_index = 12
		upd_btn_ref.pressed.connect(func():
			if UI.app != null and UI.app.has_method("open_update_overlay"):
				UI.app.open_update_overlay()
		)
		add_child(upd_btn_ref)

	# PLAY with a warm pulsing halo behind it
	var halo := Panel.new()
	halo.position = Vector2(100, 1192)
	halo.size = Vector2(880, 172)
	halo.add_theme_stylebox_override("panel", UI.flat_style(Color(1, 1, 1, 0.0), 38, 6, UI.GOLD, 20, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.38), Vector2(0, 2)))
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(halo)
	var halo_tw := halo.create_tween().set_loops()
	halo_tw.tween_property(halo, "modulate:a", 0.35, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	halo_tw.tween_property(halo, "modulate:a", 0.95, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var play_btn := UI.button("PLAY", "ui_play", UI.CORAL, Vector2(860, 164), 64, 94)
	play_btn.position = Vector2(110, 1198)
	add_child(play_btn)
	play_btn.pressed.connect(func(): play_requested.emit())

	# Daily Tidy
	var done := Game.daily_done_today()
	var streak := int(Game.daily.get("streak", 0))
	var daily_text := "Daily Tidy Challenge"
	if done:
		daily_text = "Daily Tidy  ·  Done!"
	elif streak > 0:
		daily_text = "Daily Tidy  ·  %d day streak" % streak
	var daily_btn := UI.button(daily_text, "ui_paw", UI.BUTTER, Vector2(860, 134), 42, 78)
	daily_btn.position = Vector2(110, 1384)
	add_child(daily_btn)
	daily_btn.pressed.connect(func(): daily_requested.emit())

	# bottom row: settings | summary | story book | how to play
	var row_y := 1558.0
	var settings_btn := UI.icon_button("ui_settings", UI.SKY, 112, 0.68)
	settings_btn.position = Vector2(161, row_y)
	add_child(settings_btn)
	settings_btn.pressed.connect(func(): settings_requested.emit())

	var sum_card := UI.card(UI.CREAM)
	sum_card.position = Vector2(287, row_y)
	sum_card.size = Vector2(380, 124)
	add_child(sum_card)
	var star := UI.icon_rect("ui_star", 64)
	star.position = Vector2(302, row_y + 22)
	star.size = Vector2(64, 64)
	star.z_index = 2
	add_child(star)
	var total_lbl := UI.label("%d / %d ★" % [Game.total_stars(), Game.max_stars()], 34, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	total_lbl.position = Vector2(372, row_y + 12)
	total_lbl.size = Vector2(284, 46)
	total_lbl.z_index = 2
	add_child(total_lbl)
	var sub_lbl := UI.label("Story %d / 100 pages" % Game.total_story_pages(), 22, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub_lbl.position = Vector2(374, row_y + 62)
	sub_lbl.size = Vector2(284, 36)
	sub_lbl.z_index = 2
	add_child(sub_lbl)

	var story_btn := UI.icon_button("ui_story", UI.BUTTER, 112, 0.64)
	story_btn.position = Vector2(681, row_y)
	add_child(story_btn)
	story_btn.pressed.connect(func(): story_requested.emit())

	var info_btn := UI.icon_button("ui_info", UI.LILAC, 112, 0.68)
	info_btn.position = Vector2(807, row_y)
	add_child(info_btn)
	info_btn.pressed.connect(func(): howto_requested.emit())

	var foot := UI.label("v%s  ·  Cozy storybook build  ·  Saves on this device" % Updater.current_version(), 24, UI.INK, 700, "Body")
	foot.modulate = Color(1, 1, 1, 0.72)
	foot.position = Vector2(60, 1768)
	foot.size = Vector2(960, 36)
	add_child(foot)

	# centre the menu stack on tall phones and clear camera notches
	UI.shift_content(self, UI.v_extra() * 0.6)
	UI.fit_safe(self)

	# entrance + idle life
	logo.modulate.a = 0.0
	logo.scale = Vector2(0.86, 0.86)
	var logo_in := logo.create_tween()
	logo_in.set_parallel(true)
	logo_in.tween_property(logo, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	logo_in.tween_property(logo, "modulate:a", 1.0, 0.3)
	UI.bob(logo, 9.0, 3.4)
	UI.wiggle(logo, 0.011, 5.2)
	UI.pop_in(hero_frame, 0.08, 0.94, 0.55)
	hero_shadow.modulate.a = 0.0
	var hsw := hero_shadow.create_tween()
	hsw.tween_interval(0.08)
	hsw.tween_property(hero_shadow, "modulate:a", 1.0, 0.42)
	hero_shadow.pivot_offset = hero_shadow.size * 0.5
	hero_shadow.scale = Vector2(0.94, 0.94)
	var hss := hero_shadow.create_tween()
	hss.tween_interval(0.08)
	hss.tween_property(hero_shadow, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UI.pop_in(tag, 0.34, 0.8, 0.4)
	UI.fade_in(hint, 0.6, 0.4)
	UI.pop_in(play_btn, 0.24, 0.9, 0.45)
	UI.pop_in(daily_btn, 0.34, 0.9, 0.45)
	UI.pop_in(sum_card, 0.44, 0.9, 0.42)
	for b in [settings_btn, story_btn, info_btn]:
		UI.pop_in(b, 0.46, 0.85, 0.42)
	UI.fade_in(foot, 0.62, 0.4)
	if upd_btn_ref != null:
		UI.pop_in(upd_btn_ref, 0.4, 0.9, 0.4)

func _draw() -> void:
	UI.draw_pixel_backdrop(self, TOP, BOTTOM, UI.CORAL)
