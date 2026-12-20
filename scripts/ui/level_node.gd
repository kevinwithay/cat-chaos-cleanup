class_name LevelNode
extends Control
## Pixel circular level button on the house map. Tapping handles drag-cancel so scrolling never misfires.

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

func _pixel_circle(center: Vector2, radius: float, col: Color) -> void:
	var step := 4.0
	var y := -radius
	while y < radius:
		var half := sqrt(max(0.0, radius * radius - y * y))
		half = floor(half / step) * step
		if half > 0.0:
			draw_rect(Rect2(center.x - half, center.y + y, half * 2.0, step), col)
		y += step
	# crisp vertical top/bottom caps for a rounder pixel silhouette
	draw_rect(Rect2(center.x - radius * 0.55, center.y - radius, radius * 1.1, step), col)
	draw_rect(Rect2(center.x - radius * 0.55, center.y + radius - step, radius * 1.1, step), col)

func _texture_centered(tex: Texture2D, center: Vector2, sz: float, mod: Color = Color(1, 1, 1, 1)) -> void:
	draw_texture_rect(tex, Rect2(center.x - sz * 0.5, center.y - sz * 0.5, sz, sz), false, mod)

func _draw() -> void:
	var c := size * 0.5
	var r := 88.0
	# hard pixel shadow
	draw_circle(c + Vector2(0, 11), r, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.28))
	# ink rim
	draw_circle(c, r, UI.INK)
	var face := UI.VANILLA
	var hi := Color("#FFFFFF")
	var lo := UI.FOG
	if state == "done":
		face = color
		hi = UI.lighten(color, 0.42)
		lo = UI.darken(color, 0.22)
	elif state == "locked":
		face = Color("#CFC5DB")
		hi = UI.lighten(UI.FOG, 0.4)
		lo = UI.darken(UI.FOG, 0.18)
	if state == "current":
		# gold ring for the level to play now
		draw_circle(c, r - 10, UI.GOLD)
		draw_circle(c, r - 19, hi)
		draw_circle(c + Vector2(0, 4), r - 25, face)
		draw_arc(c, r - 14, deg_to_rad(205), deg_to_rad(255), 14, UI.lighten(UI.GOLD, 0.55), 7.0)
	else:
		draw_circle(c, r - 11, hi)
		draw_circle(c + Vector2(0, 5), r - 16, face)
		# bottom shade crescent
		draw_arc(c + Vector2(0, 2), r - 24, deg_to_rad(28), deg_to_rad(152), 22, lo, 9.0)
	# icon
	var icon_mod := Color(1, 1, 1, 1)
	if state == "locked":
		icon_mod = Color(1, 1, 1, 0.5)
	_texture_centered(Assets.tex(mode_icon), c + Vector2(0, -31), 68, icon_mod)
	# level number
	var f := UI.font(42, 700, "Pixel")
	var txt := str(number)
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	var ink := UI.INK if state != "locked" else Color("#7D6F8C")
	draw_string(f, Vector2(c.x - tw * 0.5 + 3, c.y + 36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(1, 1, 1, 0.5 if state != "locked" else 0.2))
	draw_string(f, Vector2(c.x - tw * 0.5, c.y + 33), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, ink)
	# tiny stars
	for i in 3:
		var tex := Assets.tex("ui_star" if i < stars else "ui_star_empty")
		var sx := c.x + float(i - 1) * 29.0 - 14.0
		var sy := c.y + 50.0
		draw_texture_rect(tex, Rect2(sx, sy, 28, 28), false)
	# badge (lock / check / play)
	var bc := c + Vector2(60, -60)
	draw_circle(bc + Vector2(0, 5), 28, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22))
	draw_circle(bc, 28, UI.INK)
	draw_circle(bc, 22, UI.CREAM if state == "locked" else UI.MINT if state == "done" else UI.GOLD)
	if state == "locked":
		_texture_centered(Assets.tex("ui_lock"), bc + Vector2(0, 1), 34)
	elif state == "done":
		_texture_centered(Assets.tex("ui_check"), bc + Vector2(0, 1), 38)
	else:
		# little play triangle on the current node badge
		draw_colored_polygon(PackedVector2Array([bc + Vector2(-8, -11), bc + Vector2(12, 0), bc + Vector2(-8, 11)]), UI.INK)
