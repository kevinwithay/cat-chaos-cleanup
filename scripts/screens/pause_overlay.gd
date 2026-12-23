extends Control
## Pause overlay. The countdown keeps running while this is open (see BaseMode._process).

signal resume_requested
signal restart_requested
signal settings_requested
signal quit_requested
signal debug_requested

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 42
	var dim := ColorRect.new()
	dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.62)
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(100, 368)
	panel.size = Vector2(880, 1096.0 if Game.debug_tools else 990.0)
	add_child(panel)
	var title := UI.label("Paused", 66, UI.INK, 600, "Display")
	title.position = Vector2(240, 400)
	title.size = Vector2(600, 86)
	add_child(title)
	var sub := UI.label("Careful — the clock keeps ticking!", 30, UI.DUSTY, 700, "Body")
	sub.position = Vector2(160, 482)
	sub.size = Vector2(760, 44)
	add_child(sub)
	var close_btn := UI.icon_button("ui_close", UI.CORAL, 108, 0.56)
	close_btn.position = Vector2(844, 396)
	close_btn.pressed.connect(func(): resume_requested.emit())
	add_child(close_btn)

	# the three cats peek over the buttons
	var cats: Array = []
	for c in [["cat_kairi", Vector2(286, 530), 172.0], ["cat_flash", Vector2(464, 514), 190.0], ["cat_yoongi", Vector2(650, 536), 164.0]]:
		var t := UI.icon_rect(str(c[0]), 160)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = c[1]
		t.size = Vector2(float(c[2]), float(c[2]))
		add_child(t)
		cats.append(t)
		UI.pop_in(t, 0.14 + float(cats.size()) * 0.05, 0.6, 0.45)

	var defs := [
		["Resume", "ui_play", UI.MINT, 0],
		["Restart", "ui_restart", UI.BUTTER, 1],
		["Settings", "ui_settings", UI.SKY, 2],
		["Quit to Map", "ui_home", UI.PEACH, 3],
	]
	var y := 728.0
	var bi := 0
	for d in defs:
		var b := UI.button(str(d[0]), str(d[1]), d[2], Vector2(800, 124), 46, 76)
		b.position = Vector2(140, y)
		add_child(b)
		UI.pop_in(b, 0.1 + float(bi) * 0.05, 0.9, 0.38)
		bi += 1
		match int(d[3]):
			0: b.pressed.connect(func(): resume_requested.emit())
			1: b.pressed.connect(func(): restart_requested.emit())
			2: b.pressed.connect(func(): settings_requested.emit())
			3: b.pressed.connect(func(): quit_requested.emit())
		y += 138.0
	var dbg := UI.button("Debug menu", "ui_info", UI.FOG, Vector2(520, 86), 30, 50)
	dbg.position = Vector2(280, 1282)
	dbg.visible = Game.debug_tools
	add_child(dbg)
	dbg.pressed.connect(func(): debug_requested.emit())
	UI.shift_content(self, UI.v_extra() * 0.5, [dim])
	UI.fit_safe(self)
	for k in cats.size():
		UI.bob(cats[k], 5.0, 1.5, float(k) * 0.25)
	UI.pop_in(panel, 0.0, 0.9, 0.4)
	UI.fade_in(title, 0.08, 0.28)
	UI.fade_in(sub, 0.1, 0.28)
	UI.pop_in(close_btn, 0.08, 0.7, 0.35)
	UI.pop_in(dbg, 0.34, 0.88, 0.36)
