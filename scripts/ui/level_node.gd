class_name LevelNode
extends Control
## Round storybook level button on the house map. Tapping handles drag-cancel so scrolling never misfires.

signal node_pressed(node: LevelNode)

var level_id := ""
var level_title := ""
var number := 1
var mode_icon := "ui_mode_tidy"
var color := Color("#FFD45C")
var state := "locked"  # locked | current | done
var stars := 0
var _pressed := false
var _down_pos := Vector2.ZERO
var _pulse: Tween

func _ready() -> void:
	custom_minimum_size = Vector2(190, 190)
	size = Vector2(190, 190)
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if state == "current":
		_pulse = create_tween().set_loops()
		_pulse.tween_property(self, "scale", Vector2(1.045, 1.045), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_pulse.tween_property(self, "scale", Vector2(1.0, 1.0), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_down_pos = event.position
		elif _pressed:
			_pressed = false
			if event.position.distance_to(_down_pos) < 28.0:
				node_pressed.emit(self)
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		if event.position.distance_to(_down_pos) > 32.0:
			_pressed = false

func _texture_centered(tex: Texture2D, center: Vector2, sz: float, mod: Color = Color(1, 1, 1, 1)) -> void:
	draw_texture_rect(tex, Rect2(center.x - sz * 0.5, center.y - sz * 0.5, sz, sz), false, mod)

func _disc(center: Vector2, radius: float, col: Color) -> void:
	draw_style_box(UI.flat_style(col, int(radius), 0, Color.TRANSPARENT, 0), Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0))

func _ring(center: Vector2, radius: float, col: Color, width: int) -> void:
	draw_style_box(UI.flat_style(Color.TRANSPARENT, int(radius), width, col), Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0))

func _draw() -> void:
	var c := size * 0.5
	var r := 88.0
	var ring_col := color
	var face_hi := Color("#FFFFFF")
	var face_lo := UI.FOG
	if state == "done":
		ring_col = color
		face_hi = UI.lighten(color, 0.55)
		face_lo = UI.darken(color, 0.16)
	elif state == "locked":
		ring_col = Color("#C6BBD6")
		face_hi = Color("#E9E3F0")
		face_lo = Color("#CFC5DB")
	elif state == "current":
		ring_col = UI.GOLD
		face_hi = Color("#FFFFFF")
		face_lo = Color("#FFF0C2")
	# soft warm glow under the active/finished node
	if state != "locked":
		UI.draw_glow(self, c + Vector2(0, 10), r * 1.25, UI.alpha(ring_col, 0.28))
	# drop shadow
	_disc(c + Vector2(0, 12), r, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.20))
	# ink outline + colour ring
	_disc(c, r, UI.INK)
	_disc(c + Vector2(0, -1), r - 5.0, ring_col)
	_disc(c + Vector2(0, -3), r - 13.0, UI.darken(ring_col, 0.22))
	# inner face with soft vertical shading
	_disc(c + Vector2(0, -3), r - 17.0, face_lo.lerp(face_hi, 0.45))
	_disc(c + Vector2(0, -10), r - 24.0, face_hi.lerp(face_lo, 0.28))
	# top gloss
	draw_arc(c + Vector2(0, -5), r - 33.0, deg_to_rad(205), deg_to_rad(325), 20, Color(1, 1, 1, 0.55 if state != "locked" else 0.3), 6.0, true)
	# icon
	var icon_mod := Color(1, 1, 1, 1)
	if state == "locked":
		icon_mod = Color(1, 1, 1, 0.55)
	_texture_centered(Assets.tex(mode_icon), c + Vector2(0, -36), 66, icon_mod)
	# level number
	var f := UI.font(46, 600, "Display")
	var txt := str(number)
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	var ink := UI.INK if state != "locked" else Color("#7D6F8C")
	draw_string(f, Vector2(c.x - tw * 0.5 + 2, c.y + 38), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(1, 1, 1, 0.6 if state != "locked" else 0.25))
	draw_string(f, Vector2(c.x - tw * 0.5, c.y + 35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, ink)
	# tiny stars
	for i in 3:
		var tex := Assets.tex("ui_star" if i < stars else "ui_star_empty")
		var sx := c.x + float(i - 1) * 29.0 - 14.0
		var sy := c.y + 48.0
		draw_texture_rect(tex, Rect2(sx, sy, 28, 28), false)
	# badge (lock / check / play)
	var bc := c + Vector2(59, -59)
	_disc(bc + Vector2(0, 5), 28, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22))
	_disc(bc, 28, UI.INK)
	_disc(bc + Vector2(0, -1), 22, UI.CREAM if state == "locked" else UI.MINT if state == "done" else UI.GOLD)
	if state == "locked":
		_texture_centered(Assets.tex("ui_lock"), bc + Vector2(0, 0), 32)
	elif state == "done":
		_texture_centered(Assets.tex("ui_check"), bc + Vector2(0, 0), 36)
	else:
		draw_colored_polygon(PackedVector2Array([bc + Vector2(-7, -11), bc + Vector2(12, 0), bc + Vector2(-7, 11)]), UI.INK)
