class_name CozyBackdrop
extends Control
## Animated ambient backdrop: soft gradient, warm glows, drifting bokeh, twinkling sparkles
## and floating paw prints. Sits behind screen content (inserted at child index 0).
##
## Perf note: the expensive static layers (gradient, big glows, 1100-dot grid) are drawn ONCE
## into a retained canvas item. Only the small animated layer (bokeh / sparkles / paws) redraws
## each frame, keeping the backdrop cheap enough for 60 fps on phones.

var top_color: Color = Color("#FFE7A8")
var bottom_color: Color = Color("#B79BFF")
var accent_color: Color = Color("#FF7A8A")
var motif: String = "sparkles"
var intensity: float = 1.0

var _t := 0.0
var _redraw_accum := 0.0
var _motes: Array = []
var _stars: Array = []
var _paws: Array = []
var _rng := RandomNumberGenerator.new()
var _static_layer: Control
var _anim_layer: Control

func setup(top: Color, bottom: Color, accent: Color = Color.TRANSPARENT, p_motif: String = "sparkles", p_intensity: float = 1.0) -> void:
	top_color = top
	bottom_color = bottom
	accent_color = accent if accent.a > 0.0 else UI.CORAL
	motif = p_motif
	intensity = p_intensity

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("safe_cover", true)
	_build_decor()
	var full := Vector2(UI.W, UI.H)
	_static_layer = Control.new()
	_static_layer.name = "BackdropStatic"
	_static_layer.size = full
	_static_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_static_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_static_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_static_layer.draw.connect(_draw_static)
	add_child(_static_layer)
	_anim_layer = Control.new()
	_anim_layer.name = "BackdropDecor"
	_anim_layer.size = full
	_anim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anim_layer.draw.connect(_draw_anim)
	add_child(_anim_layer)
	_static_layer.queue_redraw()
	_anim_layer.queue_redraw()
	set_process(true)

func _build_decor() -> void:
	_rng.seed = int(top_color.to_html(false).hash() + bottom_color.to_html(false).hash() * 7 + 19)
	_motes.clear()
	for i in 12:
		_motes.append({
			"pos": Vector2(_rng.randf_range(20.0, UI.W - 20.0), _rng.randf_range(30.0, UI.H - 30.0)),
			"r": _rng.randf_range(7.0, 30.0),
			"dx": _rng.randf_range(10.0, 34.0),
			"dy": _rng.randf_range(14.0, 42.0),
			"sp": _rng.randf_range(0.18, 0.42),
			"ph": _rng.randf_range(0.0, TAU),
			"col": [Color(1, 1, 1), UI.lighten(accent_color, 0.45), UI.GOLD, UI.CREAM][_rng.randi() % 4],
			"a": _rng.randf_range(0.08, 0.18),
		})
	_stars.clear()
	for i in 10:
		_stars.append({
			"pos": Vector2(_rng.randf_range(36.0, UI.W - 36.0), _rng.randf_range(60.0, UI.H - 60.0)),
			"r": _rng.randf_range(7.0, 17.0),
			"ph": _rng.randf_range(0.0, TAU),
			"sp": _rng.randf_range(0.7, 1.5),
			"col": [UI.CREAM, UI.GOLD, Color(1, 1, 1)][_rng.randi() % 3],
			"a": _rng.randf_range(0.35, 0.8),
		})
	_paws.clear()
	var paw_spots := [
		Vector2(92, 260), Vector2(990, 420), Vector2(70, UI.H * 0.52),
		Vector2(1008, UI.H * 0.7), Vector2(120, UI.H - 180), Vector2(940, UI.H - 330),
		Vector2(500, 84),
	]
	for i in paw_spots.size():
		_paws.append({
			"pos": paw_spots[i],
			"r": 34.0 + float((i * 7) % 3) * 9.0,
			"rot": _rng.randf_range(-0.5, 0.5),
			"ph": _rng.randf_range(0.0, TAU),
			"sp": _rng.randf_range(0.25, 0.4),
		})

func _process(delta: float) -> void:
	if _anim_layer == null:
		return
	_t += delta
	# Slow drift looks identical at 30 fps, so the ambient decor only redraws every other frame.
	_redraw_accum += delta
	if _redraw_accum >= 1.0 / 30.0:
		_redraw_accum = 0.0
		if is_visible_in_tree():
			_anim_layer.queue_redraw()

func _draw_static() -> void:
	if _static_layer == null:
		return
	var c := _static_layer
	var h := float(UI.H)
	c.draw_texture_rect(UI.backdrop_tex(top_color, bottom_color, accent_color, intensity), Rect2(0, 0, UI.W, h), false)
	c.draw_texture_rect(UI.dot_tile(UI.alpha(UI.INK, 0.05 * intensity), 2.1), Rect2(0, 0, UI.W, h), true)

func _draw_anim() -> void:
	if _anim_layer == null:
		return
	var c := _anim_layer
	var h := float(UI.H)
	# motif layer
	if motif == "paws":
		for p in _paws:
			var bob := sin(_t * float(p["sp"]) + float(p["ph"])) * 10.0
			var rot := float(p["rot"]) + sin(_t * float(p["sp"]) * 0.7 + float(p["ph"])) * 0.14
			UI.draw_paw(c, (p["pos"] as Vector2) + Vector2(0, bob), float(p["r"]), UI.alpha(UI.lighten(accent_color, 0.55), 0.17 * intensity), rot)
	elif motif == "stars":
		for i in 5:
			var ang := _t * 0.14 + float(i) * 1.37
			var pos := Vector2(UI.W * 0.5 + sin(ang) * (330.0 + float(i % 3) * 70.0), 150.0 + float(i) * (h - 300.0) / 5.0 + cos(ang * 1.3) * 24.0)
			UI.draw_sparkle(c, pos, 20.0 + float(i % 3) * 5.0, UI.alpha(UI.GOLD, 0.32 * intensity), _t * 0.22 + float(i))
	# drifting bokeh
	for m in _motes:
		var ph := float(m["ph"])
		var sp := float(m["sp"])
		var pos: Vector2 = (m["pos"] as Vector2) + Vector2(sin(_t * sp + ph) * float(m["dx"]), cos(_t * sp * 0.8 + ph * 1.3) * float(m["dy"]))
		var pulse := 0.75 + 0.25 * sin(_t * sp * 1.7 + ph)
		var col: Color = m["col"]
		UI.draw_glow(c, pos, float(m["r"]) * (1.7 + 0.3 * pulse), UI.alpha(col, float(m["a"]) * pulse * intensity))
	# twinkling four-point sparkles
	for s in _stars:
		var tw := 0.5 + 0.5 * sin(_t * float(s["sp"]) + float(s["ph"]))
		var pulse2 := 0.72 + 0.28 * sin(_t * float(s["sp"]) * 1.7 + float(s["ph"]) * 1.3)
		var col2: Color = s["col"]
		var pos2: Vector2 = s["pos"] + Vector2(0, sin(_t * float(s["sp"]) * 0.5 + float(s["ph"])) * 7.0)
		UI.draw_sparkle(c, pos2, float(s["r"]) * (0.7 + 0.45 * pulse2), UI.alpha(col2, float(s["a"]) * (0.45 + 0.55 * tw) * intensity), 0.0)
