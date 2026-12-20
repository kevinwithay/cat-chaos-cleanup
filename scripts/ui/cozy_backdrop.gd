class_name CozyBackdrop
extends Control
## Animated ambient backdrop: soft gradient, warm glows, drifting bokeh, twinkling sparkles
## and floating paw prints. Sits behind screen content (inserted at child index 0).

var top_color: Color = Color("#FFE7A8")
var bottom_color: Color = Color("#B79BFF")
var accent_color: Color = Color("#FF7A8A")
var motif: String = "sparkles"
var intensity: float = 1.0

var _t := 0.0
var _motes: Array = []
var _stars: Array = []
var _paws: Array = []
var _rng := RandomNumberGenerator.new()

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
	set_process(true)

func _build_decor() -> void:
	_rng.seed = int(top_color.to_html(false).hash() + bottom_color.to_html(false).hash() * 7 + 19)
	_motes.clear()
	for i in 16:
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
	for i in 12:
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
	_t += delta
	queue_redraw()

func _draw() -> void:
	var h := float(UI.H)
	draw_texture_rect(UI.gradient_tex(top_color, bottom_color), Rect2(0, 0, UI.W, h), false)
	UI.draw_glow(self, Vector2(UI.W * 0.12, 140.0), 640.0, Color(1.0, 0.98, 0.9, 0.34 * intensity))
	UI.draw_glow(self, Vector2(UI.W * 0.96, 720.0), 540.0, UI.alpha(accent_color, 0.24 * intensity))
	UI.draw_glow(self, Vector2(UI.W * 0.08, h * 0.84), 620.0, UI.alpha(UI.lighten(bottom_color, 0.3), 0.38 * intensity))
	# gentle dot grid
	var dot_c := UI.alpha(UI.INK, 0.05 * intensity)
	var gy := 36.0
	var row := 0
	while gy < h:
		var gx := 36.0 if row % 2 == 0 else 60.0
		while gx < UI.W:
			draw_circle(Vector2(gx, gy), 2.1, dot_c)
			gx += 48.0
		gy += 48.0
		row += 1
	# motif layer
	if motif == "paws":
		for p in _paws:
			var bob := sin(_t * float(p["sp"]) + float(p["ph"])) * 10.0
			var rot := float(p["rot"]) + sin(_t * float(p["sp"]) * 0.7 + float(p["ph"])) * 0.14
			UI.draw_paw(self, (p["pos"] as Vector2) + Vector2(0, bob), float(p["r"]), UI.alpha(UI.lighten(accent_color, 0.55), 0.17 * intensity), rot)
	elif motif == "stars":
		for i in 5:
			var ang := _t * 0.14 + float(i) * 1.37
			var pos := Vector2(UI.W * 0.5 + sin(ang) * (330.0 + float(i % 3) * 70.0), 150.0 + float(i) * (h - 300.0) / 5.0 + cos(ang * 1.3) * 24.0)
			UI.draw_sparkle(self, pos, 20.0 + float(i % 3) * 5.0, UI.alpha(UI.GOLD, 0.32 * intensity), _t * 0.22 + float(i))
	# drifting bokeh
	for m in _motes:
		var ph := float(m["ph"])
		var sp := float(m["sp"])
		var pos: Vector2 = (m["pos"] as Vector2) + Vector2(sin(_t * sp + ph) * float(m["dx"]), cos(_t * sp * 0.8 + ph * 1.3) * float(m["dy"]))
		var pulse := 0.75 + 0.25 * sin(_t * sp * 1.7 + ph)
		var col: Color = m["col"]
		UI.draw_glow(self, pos, float(m["r"]) * (1.7 + 0.3 * pulse), UI.alpha(col, float(m["a"]) * pulse * intensity))
	# twinkling four-point sparkles
	for s in _stars:
		var tw := 0.5 + 0.5 * sin(_t * float(s["sp"]) + float(s["ph"]))
		var pulse2 := 0.72 + 0.28 * sin(_t * float(s["sp"]) * 1.7 + float(s["ph"]) * 1.3)
		var col2: Color = s["col"]
		var pos2: Vector2 = s["pos"] + Vector2(0, sin(_t * float(s["sp"]) * 0.5 + float(s["ph"])) * 7.0)
		UI.draw_sparkle(self, pos2, float(s["r"]) * (0.7 + 0.45 * pulse2), UI.alpha(col2, float(s["a"]) * (0.45 + 0.55 * tw) * intensity), 0.0)
