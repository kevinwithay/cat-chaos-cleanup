extends Control
## Splash: logo, the three cats and a rounded loading bar on first launch.

signal finished

const TOP := Color("#FFE7A8")
const BOTTOM := Color("#B79BFF")
const DURATION := 2.1

var _t := 0.0
var _done := false
var _dots_label: Label
var _bar: Control
var _cats: Array = []

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.attach_atmosphere(self, TOP, BOTTOM, UI.CORAL, "stars", 1.0)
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

	var sub := UI.label("A cosy story with three chaotic street cats", 36, UI.INK, 600, "Display")
	sub.position = Vector2(60, 738)
	sub.size = Vector2(960, 52)
	add_child(sub)
	var badge := UI.label("THE ADVENTURES OF A STREET CAT  ·  100 PUZZLES", 24, UI.INK, 800, "Caps")
	badge.modulate = Color(1, 1, 1, 0.78)
	badge.position = Vector2(100, 806)
	badge.size = Vector2(880, 40)
	add_child(badge)

	var cats := [["cat_kairi", Vector2(42, 1000), 272.0, 0.0], ["cat_flash", Vector2(378, 960), 316.0, 0.25], ["cat_yoongi", Vector2(746, 1004), 272.0, 0.5]]
	for c in cats:
		var t := TextureRect.new()
		t.texture = Assets.tex(str(c[0]))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.position = c[1]
		t.size = Vector2(float(c[2]), float(c[2]))
		t.pivot_offset = t.size * 0.5
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		t.set_meta("bob_phase", float(c[3]))
		_cats.append(t)
		UI.pop_in(t, 0.18 + float(c[3]) * 0.5, 0.72, 0.5)

	_dots_label = UI.label("Warming up the feather duster", 32, UI.INK, 700, "Body")
	_dots_label.position = Vector2(140, 1440)
	_dots_label.size = Vector2(800, 46)
	add_child(_dots_label)
	_bar = Control.new()
	_bar.position = Vector2(290, 1510)
	_bar.size = Vector2(500, 40)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)

	var foot := UI.label("Local save only  ·  No account  ·  No ads  ·  No surprise paywalls", 25, UI.INK, 700, "Body")
	foot.modulate = Color(1, 1, 1, 0.72)
	foot.position = Vector2(60, 1740)
	foot.size = Vector2(960, 40)
	add_child(foot)
	# centre the stack on tall phones, then keep clear of camera notches
	UI.shift_content(self, UI.v_extra() * 0.42)
	UI.fit_safe(self)
	# start the cat bobbing AFTER the safe-area/centring shifts so the float returns to the shifted Y
	for t in _cats:
		UI.bob(t, 12.0, 1.5, float(t.get_meta("bob_phase", 0.0)))
	var tw := logo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(logo, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(logo, "modulate", Color(1, 1, 1, 1), 0.35)
	UI.bob(logo, 8.0, 3.2, 0.3)
	UI.wiggle(logo, 0.012, 5.0)

func _draw() -> void:
	UI.draw_pixel_backdrop(self, TOP, BOTTOM, UI.CORAL)

func _draw_bar() -> void:
	if _bar == null:
		return
	var w := _bar.size.x
	var h := _bar.size.y
	_bar.draw_style_box(UI.flat_style(UI.INK, 20), Rect2(0, 0, w, h))
	_bar.draw_style_box(UI.flat_style(Color("#5C4695"), 16), Rect2(5, 5, w - 10, h - 10))
	var fw := (w - 10.0) * clampf(_t / DURATION, 0.0, 1.0)
	if fw > 8.0:
		_bar.draw_style_box(UI.flat_style(UI.BUTTER, 12), Rect2(5, 5, fw, h - 10))
		_bar.draw_style_box(UI.flat_style(UI.lighten(UI.BUTTER, 0.5), 6), Rect2(13, 10, maxf(6.0, fw - 16.0), 9))
		_bar.draw_style_box(UI.flat_style(UI.BUTTER_DARK, 4), Rect2(13, h - 15, maxf(6.0, fw - 16.0), 6))
	# little paw knob at the end of the fill
	var kx := clampf(5.0 + fw, 22.0, w - 22.0)
	_bar.draw_style_box(UI.flat_style(UI.INK, 16), Rect2(kx - 16, h * 0.5 - 16, 32, 32))
	_bar.draw_style_box(UI.flat_style(UI.CREAM, 12, 3, UI.INK), Rect2(kx - 13, h * 0.5 - 14, 26, 26))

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
