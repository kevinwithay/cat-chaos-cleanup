extends Control
## Debug tools for playtests: skip level, unlock all, give stars, lock all.

signal closed
signal action_requested(action: String)

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 46
	var dim := ColorRect.new()
	dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.68)
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var in_level: bool = UI.app != null and UI.app.get("current_mode") != null
	var defs: Array = []
	defs.append(["skip", "Skip current level", "Grant 3 stars and jump straight to the win screen", "ui_play", UI.MINT, in_level])
	defs.append(["cosy", "Try the cosy prototype", "Level 53 with the new look, for feedback", "ui_paw", UI.LILAC, true])
	defs.append(["unlock_all", "Unlock all levels", "Mark every level as unlocked with 1 star", "ui_lock", UI.SKY, true])
	defs.append(["give_stars", "Give 3 stars to all", "Max every level's star rating", "ui_star", UI.BUTTER, true])
	defs.append(["lock_all", "Lock all levels", "Clear every level's stars", "ui_close", UI.PEACH, true])

	var panel_h := 286.0 + float(defs.size()) * 140.0 + 130.0
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(90, 930.0 - panel_h * 0.5)
	panel.size = Vector2(900, panel_h)
	add_child(panel)
	var top := panel.position.y
	var title := UI.label("Debug menu", 58, UI.INK, 600, "Display")
	title.position = Vector2(130, top + 20)
	title.size = Vector2(600, 78)
	add_child(title)
	var sub := UI.label("Playtest tools. Changes save immediately.", 27, UI.DUSTY, 700, "Body")
	sub.position = Vector2(132, top + 94)
	sub.size = Vector2(760, 40)
	add_child(sub)
	var y := top + 150.0
	var pop_nodes: Array = []
	for d in defs:
		var b := UI.button("", "", d[4], Vector2(820, 126), 36, 70)
		b.position = Vector2(130, y)
		add_child(b)
		var enabled := bool(d[5])
		UI.set_btn_enabled(b, enabled)
		var ic := UI.icon_rect(str(d[3]), 68)
		ic.position = Vector2(160, y + 28)
		ic.size = Vector2(68, 68)
		ic.z_index = 3
		if not enabled:
			ic.modulate = Color(1, 1, 1, 0.45)
		add_child(ic)
		pop_nodes.append(b)
		var t1 := UI.label(str(d[1]), 38, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
		t1.position = Vector2(250, y + 18)
		t1.size = Vector2(680, 46)
		t1.z_index = 3
		if not enabled:
			t1.modulate = Color(1, 1, 1, 0.5)
		add_child(t1)
		var t2 := UI.label(str(d[2]), 24, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
		t2.position = Vector2(252, y + 64)
		t2.size = Vector2(680, 46)
		t2.z_index = 3
		add_child(t2)
		var act := str(d[0])
		if enabled:
			b.pressed.connect(func(): action_requested.emit(act))
		y += 140.0
	var close_btn := UI.button("Close", "ui_back", UI.FOG, Vector2(820, 104), 40, 64)
	close_btn.position = Vector2(130, y + 4)
	add_child(close_btn)
	close_btn.pressed.connect(func(): closed.emit())
	UI.shift_content(self, UI.v_extra() * 0.5, [dim])
	UI.fit_safe(self)
	UI.pop_in(panel, 0.0, 0.9, 0.4)
	UI.fade_in(title, 0.06, 0.26)
	UI.fade_in(sub, 0.08, 0.26)
	for k in pop_nodes.size():
		UI.pop_in(pop_nodes[k], 0.1 + float(k) * 0.05, 0.9, 0.34)
	UI.pop_in(close_btn, 0.34, 0.9, 0.36)
