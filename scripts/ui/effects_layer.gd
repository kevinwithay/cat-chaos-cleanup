class_name EffectsLayer
extends Control
## Lightweight FX layer: sparkle bursts, foil confetti (ribbons, dots, stars) and floating score text.

var parts: Array = []
var texts: Array = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(UI.W, UI.H)
	position = Vector2.ZERO
	z_index = 80
	_rng.seed = 20261220
	set_process(false)

const CONFETTI_COLORS := ["#FF7A8A", "#FFD45C", "#7FE3C0", "#7CC7FF", "#B79BFF", "#FF9FB4", "#FFF3D6", "#FFB98A"]

func burst(pos: Vector2, color: Color, count: int = 14, kind: String = "sparkle", power: float = 1.0) -> void:
	for i in count:
		var ang := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(110.0, 450.0) * power
		var p := {
			"pos": pos + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14)),
			"vel": Vector2(cos(ang), sin(ang)) * spd - Vector2(0, 120.0 * power),
			"life": _rng.randf_range(0.45, 0.95),
			"max": 0.0, "size": _rng.randf_range(9.0, 20.0),
			"color": color, "kind": kind, "rot": _rng.randf_range(0.0, TAU),
			"vrot": _rng.randf_range(-7.0, 7.0), "gravity": 620.0 * power, "drag": 0.985,
			"wob": _rng.randf_range(0.0, TAU), "wsp": _rng.randf_range(5.0, 10.0),
		}
		p["max"] = p["life"]
		if kind == "sparkle" and i % 3 == 0:
			p["color"] = UI.GOLD
		if kind == "sparkle" and i % 5 == 0:
			p["color"] = UI.VANILLA
		parts.append(p)
	set_process(true)

func confetti(count: int = 90) -> void:
	for i in count:
		var col := Color(CONFETTI_COLORS[_rng.randi() % CONFETTI_COLORS.size()])
		var pick := i % 8
		var kind := "confetti"
		if pick == 0 or pick == 5:
			kind = "star"
		elif pick == 3 or pick == 7:
			kind = "dot"
		var cx := _rng.randf_range(18.0, UI.W - 18.0)
		if i % 5 == 0:
			cx = _rng.randf_range(22.0, 230.0)
		elif i % 5 == 2:
			cx = _rng.randf_range(UI.W - 230.0, UI.W - 22.0)
		var p := {
			"pos": Vector2(cx, _rng.randf_range(-820.0, 120.0)),
			"vel": Vector2(_rng.randf_range(-62.0, 62.0), _rng.randf_range(210.0, 420.0)),
			"life": _rng.randf_range(2.5, 4.0),
			"max": 0.0, "size": _rng.randf_range(13.0, 25.0),
			"color": col, "kind": kind,
			"rot": _rng.randf_range(0.0, TAU), "vrot": _rng.randf_range(-5.5, 5.5),
			"gravity": 130.0, "drag": 0.992,
			"wob": _rng.randf_range(0.0, TAU), "wsp": _rng.randf_range(4.0, 9.0),
		}
		p["max"] = p["life"]
		parts.append(p)
	set_process(true)

func float_text(pos: Vector2, text: String, color: Color = Color("#FFF3D6"), size: int = 44) -> void:
	texts.append({"pos": pos, "text": text, "color": color, "size": size, "life": 0.9, "max": 0.9})

func clear_all() -> void:
	parts.clear()
	texts.clear()
	queue_redraw()
	set_process(false)

func _process(delta: float) -> void:
	if parts.is_empty() and texts.is_empty():
		set_process(false)
		return
	var i := parts.size() - 1
	while i >= 0:
		var p: Dictionary = parts[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			parts.remove_at(i)
		else:
			var v: Vector2 = p["vel"]
			v.y += float(p["gravity"]) * delta
			v *= float(p["drag"])
			v.x += sin(_t_of(p) * float(p["wsp"]) + float(p["wob"])) * (16.0 if str(p["kind"]) == "confetti" else 4.0) * delta
			p["vel"] = v
			p["pos"] = p["pos"] + v * delta
			p["rot"] = float(p["rot"]) + float(p["vrot"]) * delta
			p["wob"] = float(p["wob"]) + float(p["wsp"]) * delta
		i -= 1
	i = texts.size() - 1
	while i >= 0:
		var t: Dictionary = texts[i]
		t["life"] = float(t["life"]) - delta
		if float(t["life"]) <= 0.0:
			texts.remove_at(i)
		else:
			t["pos"] = t["pos"] + Vector2(0, -90.0 * delta)
		i -= 1
	queue_redraw()

func _t_of(p: Dictionary) -> float:
	return float(p["max"]) - float(p["life"])

static func _star_poly(c: Vector2, r_out: float, r_in: float, rot: float, n: int = 4) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n * 2:
		var ang := rot + float(k) * PI / float(n)
		var rr := r_out if k % 2 == 0 else r_in
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	return pts

func _draw() -> void:
	for p in parts:
		var alpha: float = clampf(float(p["life"]) / float(p["max"]) * 1.7, 0.0, 1.0)
		var col: Color = p["color"]
		col.a = alpha
		var pos: Vector2 = p["pos"]
		var size: float = float(p["size"])
		var rot: float = float(p["rot"])
		match str(p["kind"]):
			"sparkle", "star":
				UI.draw_glow(self, pos, size * 2.4, Color(col.r, col.g, col.b, alpha * 0.25))
				var pts := _star_poly(pos, size * 1.25, size * 0.42, rot)
				draw_colored_polygon(pts, col)
				draw_colored_polygon(_star_poly(pos, size * 0.55, size * 0.2, rot), Color(1, 1, 1, alpha * 0.85))
			"confetti":
				# foil ribbon: flips and catches light as it falls
				var flip := 0.35 + 0.65 * absf(cos(float(p["wob"])))
				var ax := Vector2(cos(rot), sin(rot)) * size * flip
				var ay := Vector2(-sin(rot), cos(rot)) * size * 0.46
				var pts2 := PackedVector2Array([pos - ax - ay, pos + ax - ay, pos + ax + ay, pos - ax + ay])
				draw_colored_polygon(pts2, col)
				var hi := Color(1, 1, 1, alpha * (0.28 + 0.3 * flip))
				draw_line(pos - ay * 0.45 - ax * 0.1, pos + ay * 0.45 - ax * 0.1, hi, 2.2)
			"dot":
				draw_circle(pos, size * 0.34, col)
				draw_circle(pos + Vector2(-size * 0.1, -size * 0.1), size * 0.11, Color(1, 1, 1, alpha * 0.5))
			"circle":
				draw_circle(pos, size * (0.25 + 0.45 * alpha), col)
				draw_circle(pos - Vector2(size * 0.16, size * 0.16), size * 0.14, Color(1, 1, 1, alpha * 0.7))
			"foam", "ring":
				draw_circle(pos, size * (0.4 + 0.6 * alpha), col)
				draw_arc(pos, size * (0.4 + 0.6 * alpha), 0.0, TAU, 16, UI.INK, 3.0, true)
				draw_circle(pos - Vector2(size * 0.25, size * 0.25), size * 0.18, Color(1, 1, 1, alpha * 0.8))
			_:
				draw_rect(Rect2(pos - Vector2(size, size) * 0.5, Vector2(size, size)), col)
	for t in texts:
		var alpha_t: float = clampf(float(t["life"]) / float(t["max"]) * 2.0, 0.0, 1.0)
		var f: Font = UI.font(int(t["size"]), 600, "Display")
		var txt: String = str(t["text"])
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(t["size"])).x
		var pos_t: Vector2 = t["pos"]
		pos_t.x = clampf(pos_t.x, w * 0.5 + 24.0, maxf(w * 0.5 + 24.0, UI.W - w * 0.5 - 24.0))
		var col_t: Color = t["color"]
		col_t.a = alpha_t
		draw_string_outline(f, pos_t - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(t["size"]), 10, Color(UI.INK.r, UI.INK.g, UI.INK.b, alpha_t))
		draw_string(f, pos_t - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(t["size"]), col_t)
