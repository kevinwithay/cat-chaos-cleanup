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

	var sh := ColorRect.new()
	sh.color = Color(0, 0, 0, 0.35)
	sh.position = Vector2(110, 522)
	sh.size = Vector2(880, 780)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(100, 510)
	panel.size = Vector2(880, 780)
	add_child(panel)

	var icon := UI.icon_rect("ui_timer", 130)
	icon.position = Vector2(475, 536)
	icon.size = Vector2(130, 130)
	add_child(icon)
	var title := UI.label("Time's up!", 66, UI.DEEP_CORAL, 700, "Pixel")
	title.position = Vector2(160, 668)
	title.size = Vector2(760, 78)
	add_child(title)
	var msg := UI.label("The cats got away this time!", 38, UI.INK, 700, "Pixel")
	msg.position = Vector2(160, 746)
	msg.size = Vector2(760, 50)
	add_child(msg)
	var sub := UI.label("No stars are lost — your best stays safe.\nTake a breath and give it another go!", 28, UI.DUSTY, 600, "Pixel", HORIZONTAL_ALIGNMENT_CENTER, true)
	sub.position = Vector2(180, 800)
	sub.size = Vector2(720, 82)
	add_child(sub)

	var retry := UI.button("Try Again", "ui_restart", UI.MINT, Vector2(760, 136), 46, 76)
	retry.position = Vector2(160, 888)
	retry.pressed.connect(func(): retry_requested.emit())
	add_child(retry)
	var map_btn := UI.button("Map", "ui_back", UI.SKY, Vector2(760, 116), 42, 68)
	map_btn.position = Vector2(160, 1042)
	map_btn.pressed.connect(func(): map_requested.emit())
	add_child(map_btn)

	UI.shift_content(self, UI.v_extra() * 0.5, [dim])
	Audio.play("wrong", 0.8, -4.0)
	Audio.meow("meow3")
