class_name ToggleSwitch
extends Control
## Soft pill toggle with a springy knob, inner track shade and clear ON/OFF colour.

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
	# Touches arrive as emulated mouse events (project setting). Also handling the raw ScreenTouch would flip twice.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		flip()
		accept_event()

func flip() -> void:
	on = not on
	var tw := create_tween()
	tw.tween_method(_set_knob, _knob, 1.0 if on else 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.play("tap", 1.1, -6.0)
	UI.haptic(8)
	toggled.emit(on)

func _set_knob(v: float) -> void:
	_knob = v
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := 64.0
	var y0 := 4.0
	var r := 32.0
	var track := UI.TEAL if on else Color("#CFC6DC")
	var track_hi := Color("#49C7A8") if on else Color("#E1DAEA")
	# drop shadow + track
	draw_style_box(UI.flat_style(Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.20), int(r), 0, Color.TRANSPARENT, 6, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.20), Vector2(0, 5)), Rect2(2, y0 + 2, w - 4, h))
	draw_style_box(UI.flat_style(track, int(r), 4, UI.INK), Rect2(0, y0, w, h))
	# top gloss on the track
	draw_style_box(UI.flat_style(UI.alpha(track_hi, 0.75), int(r - 8)), Rect2(12, y0 + 7, w - 24, h * 0.36))
	# tiny ON / OFF dots
	if on:
		draw_circle(Vector2(24, y0 + h * 0.5), 5.0, UI.alpha(UI.VANILLA, 0.9))
		draw_circle(Vector2(39, y0 + h * 0.5), 5.0, UI.alpha(UI.VANILLA, 0.55))
	else:
		draw_circle(Vector2(w - 24, y0 + h * 0.5), 5.0, UI.alpha(UI.VANILLA, 0.8))
		draw_circle(Vector2(w - 39, y0 + h * 0.5), 5.0, UI.alpha(UI.VANILLA, 0.5))
	# knob
	var cx := 35.0 + _knob * (w - 70.0)
	var cy := y0 + h * 0.5
	draw_style_box(UI.flat_style(Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22), 27, 0, Color.TRANSPARENT, 5, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22), Vector2(0, 4)), Rect2(cx - 26, cy - 24, 52, 52))
	draw_style_box(UI.flat_style(UI.VANILLA, 26, 4, UI.INK), Rect2(cx - 26, cy - 26, 52, 52))
	draw_style_box(UI.flat_style(Color(1, 1, 1, 0.85), 16), Rect2(cx - 16, cy - 19, 32, 14))
	draw_circle(Vector2(cx - 12, cy + 10), 3.4, UI.alpha(UI.darken(UI.VANILLA, 0.16), 0.55))
