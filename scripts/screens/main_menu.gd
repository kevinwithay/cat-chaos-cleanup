extends Control
## Main menu: logo, messy hero living room with the three cats, PLAY, Daily Tidy, Settings, How to play.

signal play_requested
signal daily_requested
signal settings_requested
signal howto_requested
signal story_requested

const TOP := Color("#FFE7A8")
const BOTTOM := Color("#B79BFF")
const HERO_RECT := Rect2(60, 512, 960, 640)

var _bobbers: Array = []

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
	Audio.meow("random")

	# floating pixel logo
	var logo := TextureRect.new()
	logo.texture = Assets.tex("logo_title")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(60, 44)
	logo.size = Vector2(960, 480)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)

	# hero room with hard pixel shadow
	var sh := ColorRect.new()
	sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.24)
	sh.position = HERO_RECT.position + Vector2(10, 10)
	sh.size = HERO_RECT.size
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	var hero := TextureRect.new()
	hero.texture = Assets.tex("bg_hero_room")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_SCALE
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hero.position = HERO_RECT.position
	hero.size = HERO_RECT.size
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero)

	# location tag
	var tag := UI.card(UI.CREAM)
	tag.position = Vector2(82, 534)
	tag.size = Vector2(346, 68)
	tag.z_index = 3
	add_child(tag)
	var tag_lbl := UI.label("Nora's Cozy House", 32, UI.INK, 700, "Pixel")
	tag_lbl.position = Vector2(92, 544)
	tag_lbl.size = Vector2(326, 48)
	tag_lbl.z_index = 4
	add_child(tag_lbl)

	# hero cats (transparent pixel sprites, layered over the room card)
	for c in [["cat_kairi", Vector2(26, 802), 334.0], ["cat_yoongi", Vector2(388, 900), 286.0], ["cat_flash", Vector2(730, 672), 344.0]]:
		var t := TextureRect.new()
		t.texture = Assets.tex(str(c[0]))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.position = c[1]
		t.size = Vector2(float(c[2]), float(c[2]))
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.z_index = 5
		add_child(t)
		_bobbers.append(t)

	# update pill (only when GitHub has a newer release or an update is downloaded and waiting for install)
	if not Updater.available.is_empty():
		var upd_label := "Install update" if Updater.status == "ready" else "Update v%s" % str(Updater.available.get("version", "now"))
		var upd_btn := UI.button(upd_label, "ui_star", UI.GOLD, Vector2(330, 96), 32, 56)
		upd_btn.position = Vector2(668, 524)
		upd_btn.z_index = 12
		upd_btn.pressed.connect(func():
			if UI.app != null and UI.app.has_method("open_update_overlay"):
				UI.app.open_update_overlay()
		)
		add_child(upd_btn)

	# PLAY
	var play_btn := UI.button("PLAY", "ui_play", UI.CORAL, Vector2(860, 164), 66, 96)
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
	var daily_btn := UI.button(daily_text, "ui_paw", UI.BUTTER, Vector2(860, 134), 42, 80)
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
	star.position = Vector2(302, row_y + 28)
	star.size = Vector2(64, 64)
	add_child(star)
	var total_lbl := UI.label("%d / %d ★" % [Game.total_stars(), Game.max_stars()], 36, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	total_lbl.position = Vector2(374, row_y + 14)
	total_lbl.size = Vector2(282, 48)
	add_child(total_lbl)
	var sub_lbl := UI.label("Story %d / 100 pages" % Game.total_story_pages(), 24, UI.DUSTY, 600, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub_lbl.position = Vector2(376, row_y + 66)
	sub_lbl.size = Vector2(282, 36)
	add_child(sub_lbl)

	var story_btn := UI.icon_button("ui_story", UI.BUTTER, 112, 0.64)
	story_btn.position = Vector2(681, row_y)
	add_child(story_btn)
	story_btn.pressed.connect(func(): story_requested.emit())

	var info_btn := UI.icon_button("ui_info", UI.LILAC, 112, 0.68)
	info_btn.position = Vector2(807, row_y)
	add_child(info_btn)
	info_btn.pressed.connect(func(): howto_requested.emit())

	var foot := UI.label("v%s  ·  Hi-bit pixel build  ·  Saves on this device" % Updater.current_version(), 26, UI.INK, 600, "Pixel")
	foot.modulate = Color(1, 1, 1, 0.8)
	foot.position = Vector2(60, 1768)
	foot.size = Vector2(960, 36)
	add_child(foot)

	# centre the menu stack on tall phones, then start the gentle float animations at the shifted positions
	UI.shift_content(self, UI.v_extra() * 0.6)
	var bob := logo.create_tween().set_loops()
	bob.tween_property(logo, "position:y", logo.position.y - 12.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(logo, "position:y", logo.position.y, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for t in _bobbers:
		var node: TextureRect = t
		var by: float = node.position.y
		var tw: Tween = node.create_tween().set_loops()
		tw.tween_property(node, "position:y", by - 8.0, 0.9 + float(node.position.x) * 0.0006).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(node, "position:y", by, 0.9 + float(node.position.x) * 0.0006).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _draw() -> void:
	UI.draw_pixel_backdrop(self, TOP, BOTTOM, UI.CORAL)
	# pixel sparkles in the top corners
	for s in [[38, 64, 18, UI.CREAM], [1030, 118, 16, UI.GOLD], [46, 456, 13, UI.MINT], [1024, 478, 14, UI.CREAM]]:
		draw_rect(Rect2(float(s[0]), float(s[1]), float(s[2]), float(s[2])), s[3])
		draw_rect(Rect2(float(s[0]) + float(s[2]) * 0.34, float(s[1]) - float(s[2]) * 0.34, float(s[2]) * 0.32, float(s[2]) * 1.68), s[3])
		draw_rect(Rect2(float(s[0]) - float(s[2]) * 0.34, float(s[1]) + float(s[2]) * 0.34, float(s[2]) * 1.68, float(s[2]) * 0.32), s[3])
