extends Control
## Splash: hi-bit pixel logo, the three cats and a short loading bar on first launch.

signal finished

const TOP := Color("#FFE7A8")
const BOTTOM := Color("#B79BFF")
const DURATION := 2.1

var _t := 0.0
var _done := false
var _dots_label: Label
var _bar: Control

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
	Audio.play("purr", 1.0, -8.0)

	var logo := TextureRect.new()
	logo.texture = Assets.tex("logo_title")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(70, 250)
	logo.size = Vector2(940, 470)
	logo.pivot_offset = logo.size * 0.5
	logo.scale = Vector2(0.78, 0.78)
	logo.modulate = Color(1, 1, 1, 0)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)

	var sub := UI.label("A cosy hi-bit story with three chaotic street cats", 34, UI.INK, 600, "Pixel")
	sub.position = Vector2(60, 738)
	sub.size = Vector2(960, 52)
	add_child(sub)
	var badge := UI.label("THE ADVENTURES OF A STREET CAT  ·  100 PUZZLES", 24, UI.INK, 700, "Press")
	badge.position = Vector2(140, 806)
	badge.size = Vector2(800, 40)
	add_child(badge)

	var cats := [["cat_kairi", Vector2(42, 1000), 272.0, 0.0], ["cat_flash", Vector2(378, 960), 316.0, 0.0], ["cat_yoongi", Vector2(746, 1004), 272.0, 0.0]]
	for c in cats:
		var t := TextureRect.new()
		t.texture = Assets.tex(str(c[0]))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.position = c[1]
		t.size = Vector2(float(c[2]), float(c[2]))
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		var base_y: float = c[1].y
		var fl := t.create_tween().set_loops()
		fl.tween_property(t, "position:y", base_y - 12.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		fl.tween_property(t, "position:y", base_y, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_dots_label = UI.label("Warming up the feather duster", 32, UI.INK, 600, "Pixel")
	_dots_label.position = Vector2(140, 1440)
	_dots_label.size = Vector2(800, 46)
	add_child(_dots_label)
	_bar = Control.new()
	_bar.position = Vector2(290, 1510)
	_bar.size = Vector2(500, 36)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)

	var foot := UI.label("Local save only  ·  No account  ·  No ads  ·  No surprise paywalls", 26, UI.INK, 600, "Pixel")
	foot.modulate = Color(1, 1, 1, 0.75)
	foot.position = Vector2(60, 1740)
	foot.size = Vector2(960, 40)
	add_child(foot)
	# centre the whole stack a little on tall phones, then play the logo pop-in at its final spot
	UI.shift_content(self, UI.v_extra() * 0.42)
	var tw := logo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(logo, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(logo, "modulate", Color(1, 1, 1, 1), 0.3)

func _draw() -> void:
	UI.draw_pixel_backdrop(self, TOP, BOTTOM, UI.CORAL)
	# stepped pixel floor mound
	var floor_cols := [Color("#8E6EC8"), Color("#7E5FBD"), Color("#6E51AE")]
	for i in 3:
		draw_rect(Rect2(0, UI.H - 360 + i * 120, UI.W, 120), floor_cols[i])
	# pixel stars in the corners
	for s in [[72, 132, 28, UI.GOLD], [996, 168, 22, UI.MINT], [928, 96, 14, UI.CREAM], [150, 80, 14, UI.CORAL]]:
		draw_rect(Rect2(float(s[0]), float(s[1]), float(s[2]), float(s[2])), s[3])
		draw_rect(Rect2(float(s[0]) + float(s[2]) * 0.34, float(s[1]) - float(s[2]) * 0.34, float(s[2]) * 0.32, float(s[2]) * 1.68), s[3])
		draw_rect(Rect2(float(s[0]) - float(s[2]) * 0.34, float(s[1]) + float(s[2]) * 0.34, float(s[2]) * 1.68, float(s[2]) * 0.32), s[3])

func _draw_bar() -> void:
	if _bar == null:
		return
	var w := _bar.size.x
	var h := _bar.size.y
	_bar.draw_rect(Rect2(0, 0, w, h), UI.INK)
	_bar.draw_rect(Rect2(5, 5, w - 10, h - 10), Color("#5C4695"))
	var fw := int(float(w - 10) * clampf(_t / DURATION, 0.0, 1.0))
	if fw > 0:
		_bar.draw_rect(Rect2(5, 5, fw, h - 10), UI.BUTTER)
		_bar.draw_rect(Rect2(5, 5, fw, 6), UI.lighten(UI.BUTTER, 0.5))
		_bar.draw_rect(Rect2(5, h - 11, fw, 6), UI.BUTTER_DARK)

func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var dots := int(_t * 2.5) % 4
	if _dots_label != null:
		_dots_label.text = "Warming up the feather duster" + ".".repeat(dots)
	if _bar != null:
		_bar.queue_redraw()
	if _t >= DURATION:
		_finish()

func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_finish()
	elif event is InputEventScreenTouch and event.pressed:
		_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
