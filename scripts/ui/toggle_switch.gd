class_name ToggleSwitch
extends Control
## Chunky pixel toggle switch (no smooth pill shapes).

signal toggled(on: bool)

var on := true
var _knob := 1.0

func _ready() -> void:
	custom_minimum_size = Vector2(128, 72)
	size = Vector2(128, 72)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_knob = 1.0 if on else 0.0
	queue_redraw()

func set_on(v: bool, emit: bool = false) -> void:
	on = v
	_knob = 1.0 if on else 0.0
	queue_redraw()
	if emit:
		toggled.emit(on)

func _gui_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
	if pressed:
		on = not on
		var tw := create_tween()
		tw.tween_method(_set_knob, _knob, 1.0 if on else 0.0, 0.09)
		Audio.play("tap", 1.1, -6.0)
		UI.haptic(8)
		toggled.emit(on)
		accept_event()

func _set_knob(v: float) -> void:
	_knob = v
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var track := UI.MINT if on else UI.FOG
	# stepped pixel track
	draw_rect(Rect2(8, 2, w - 16, h - 4), UI.INK)
	draw_rect(Rect2(4, 6, w - 8, h - 12), UI.INK)
	draw_rect(Rect2(8, 8, w - 16, h - 16), track)
	draw_rect(Rect2(12, 8, w - 24, 6), UI.lighten(track, 0.4))
	draw_rect(Rect2(12, h - 16, w - 24, 6), UI.darken(track, 0.25))
	# ON / OFF pixel dots on the empty side
	if on:
		draw_rect(Rect2(18, h * 0.5 - 10, 8, 20), UI.TEAL)
		draw_rect(Rect2(32, h * 0.5 - 10, 8, 20), UI.TEAL)
	else:
		draw_rect(Rect2(w - 44, h * 0.5 - 10, 8, 20), UI.DUSTY)
		draw_rect(Rect2(w - 58, h * 0.5 - 10, 8, 20), UI.DUSTY)
	# stepped knob
	var cx := 34.0 + _knob * float(w - 68)
	var cy := h * 0.5
	draw_rect(Rect2(cx - 26, cy - 14, 52, 28), UI.INK)
	draw_rect(Rect2(cx - 14, cy - 26, 28, 52), UI.INK)
	draw_rect(Rect2(cx - 22, cy - 18, 44, 36), UI.VANILLA)
	draw_rect(Rect2(cx - 18, cy - 22, 36, 44), UI.VANILLA)
	draw_rect(Rect2(cx - 18, cy - 10, 24, 6), Color("#FFFFFF"))
	draw_rect(Rect2(cx + 10, cy + 6, 8, 10), UI.FOG)
