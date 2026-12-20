extends Control
## Shown when a level's countdown reaches zero before it is finished. No stars are lost; retry or map.

signal retry_requested
signal map_requested

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 47
	var dim := ColorRect.new()
	dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.72)
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(100, 510)
	panel.size = Vector2(880, 780)
	add_child(panel)

	var icon_bg := Panel.new()
	icon_bg.position = Vector2(464, 530)
	icon_bg.size = Vector2(152, 152)
	icon_bg.add_theme_stylebox_override("panel", UI.flat_style(Color("#FFE3DC"), 46))
	icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon_bg)
	var icon := UI.icon_rect("ui_timer", 118)
	icon.position = Vector2(481, 547)
	icon.size = Vector2(118, 118)
	add_child(icon)
	var title := UI.label("Time's up!", 64, UI.DEEP_CORAL, 600, "Display")
	title.position = Vector2(160, 680)
	title.size = Vector2(760, 78)
	add_child(title)
	var msg := UI.label("The cats got away this time!", 38, UI.INK, 600, "Display")
	msg.position = Vector2(160, 758)
	msg.size = Vector2(760, 50)
	add_child(msg)
	var sub := UI.label("No stars are lost — your best stays safe.\nTake a breath and give it another go!", 28, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_CENTER, true)
	sub.position = Vector2(180, 812)
	sub.size = Vector2(720, 88)
	add_child(sub)

	var retry := UI.button("Try Again", "ui_restart", UI.BUTTER, Vector2(760, 136), 46, 76)
	retry.position = Vector2(160, 904)
	retry.pressed.connect(func(): retry_requested.emit())
	add_child(retry)
	var map_btn := UI.button("Map", "ui_home", UI.SKY, Vector2(760, 116), 42, 68)
	map_btn.position = Vector2(160, 1058)
	map_btn.pressed.connect(func(): map_requested.emit())
	add_child(map_btn)

	UI.shift_content(self, UI.v_extra() * 0.5, [dim])
	UI.fit_safe(self)
	UI.pop_in(panel, 0.0, 0.88, 0.42)
	UI.pop_in(icon_bg, 0.12, 0.5, 0.42)
	UI.pop_in(icon, 0.12, 0.5, 0.42)
	UI.wiggle(icon, 0.08, 1.6)
	UI.fade_in(title, 0.16, 0.28)
	UI.fade_in(msg, 0.2, 0.28)
	UI.fade_in(sub, 0.24, 0.28)
	UI.pop_in(retry, 0.26, 0.88, 0.38)
	UI.pop_in(map_btn, 0.32, 0.88, 0.38)
	Audio.play("wrong", 0.8, -4.0)
	Audio.meow("meow3")
