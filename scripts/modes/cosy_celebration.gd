extends Control
class_name CosyCelebration
## Prototype completion celebration for Level 53 (tidy_c06_03) only.
## Drawn confetti / stars + ribbon banner over the freshly emptied room. The mascots cheer from their mat.
## Visual only, never handles input (mouse_filter IGNORE) — plays while the win screen is held back, then clears.

const LIFE := 1.35
const BANNER := Vector2(540, 620)
const PALETTE := [Color("#FF7A8A"), Color("#FFD45C"), Color("#7FE3C0"), Color("#7CC7FF"), Color("#B79BFF"), Color("#FF9FB4"), Color("#FFF3D6"), Color("#FFB98A")]

var _parts: Array = []
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _banner_s := 0.0
var _fade := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	z_index = 90
	_rng.seed = 20261223
	for i in 96:
		var kind := "ribbon"
		if i % 5 == 0:
			kind = "star"
		elif i % 5 == 2:
			kind = "dot"
		var side := -1.0 if i % 2 == 0 else 1.0
		var ang := -PI * 0.5 + side * _rng.randf_range(0.12, 1.18)
		var spd := _rng.randf_range(380.0, 1000.0)
		_parts.append({
			"pos": Vector2(540.0 + _rng.randf_range(-70.0, 70.0), BANNER.y + _rng.randf_range(-40.0, 40.0)),
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0, -170.0),
			"life": LIFE + _rng.randf_range(0.05, 0.35),
			"size": _rng.randf_range(12.0, 24.0),
			"color": PALETTE[_rng.randi() % PALETTE.size()],
			"kind": kind,
			"rot": _rng.randf_range(0.0, TAU),
			"vrot": _rng.randf_range(-7.0, 7.0),
			"wob": _rng.randf_range(0.0, TAU),
			"wsp": _rng.randf_range(6.0, 12.0),
			"grav": _rng.randf_range(360.0, 520.0),
		})
	var btw := create_tween()
	btw.tween_method(_set_banner, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _set_banner(v: float) -> void:
	_banner_s = v
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	for p in _parts:
		var v: Vector2 = p["vel"]
		v.y += float(p["grav"]) * delta
		v *= 0.992
		p["vel"] = v
		p["pos"] = (p["pos"] as Vector2) + v * delta
		p["rot"] = float(p["rot"]) + float(p["vrot"]) * delta
		p["wob"] = float(p["wob"]) + float(p["wsp"]) * delta
	_fade = clampf((LIFE - _t) / 0.38, 0.0, 1.0)
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	# ---- confetti / star burst ----
	for p in _parts:
		var left: float = float(p["life"]) - _t
		if left <= 0.0:
			continue
		var alpha: float = clampf(left * 2.2, 0.0, 1.0) * _fade
		var col: Color = p["color"]
		col.a = alpha
		var pos: Vector2 = p["pos"]
		var sz: float = float(p["size"])
		var rot: float = float(p["rot"])
		match str(p["kind"]):
			"star":
				UI.draw_glow(self, pos, sz * 2.6, Color(col.r, col.g, col.b, alpha * 0.30))
				UI.draw_sparkle(self, pos, sz * 1.15, col, rot)
				UI.draw_sparkle(self, pos, sz * 0.45, Color(1, 1, 1, alpha * 0.85), rot)
			"dot":
				draw_circle(pos, sz * 0.36, col)
				draw_circle(pos + Vector2(-sz * 0.1, -sz * 0.1), sz * 0.12, Color(1, 1, 1, alpha * 0.55))
			_:
				var flip := 0.35 + 0.65 * absf(cos(float(p["wob"])))
				var ax := Vector2(cos(rot), sin(rot)) * sz * flip
				var ay := Vector2(-sin(rot), cos(rot)) * sz * 0.46
				draw_colored_polygon(PackedVector2Array([pos - ax - ay, pos + ax - ay, pos + ax + ay, pos - ax + ay]), col)
				draw_line(pos - ay * 0.4 - ax * 0.1, pos + ay * 0.4 - ax * 0.1, Color(1, 1, 1, alpha * 0.45), 2.0)
	# ---- ribbon banner "All Tidy!" ----
	if _banner_s > 0.01:
		draw_set_transform(BANNER, 0.0, Vector2(_banner_s, _banner_s))
		var ink := UI.INK
		# ribbon tails
		draw_colored_polygon(PackedVector2Array([Vector2(-236, -34), Vector2(-318, -34), Vector2(-288, 2), Vector2(-318, 38), Vector2(-236, 38)]), Color("#E8A132"))
		draw_colored_polygon(PackedVector2Array([Vector2(236, -34), Vector2(318, -34), Vector2(288, 2), Vector2(318, 38), Vector2(236, 38)]), Color("#E8A132"))
		draw_polyline(PackedVector2Array([Vector2(-318, -34), Vector2(-236, -34), Vector2(-236, 38), Vector2(-318, 38), Vector2(-288, 2), Vector2(-318, -34)]), ink, 5.0, true)
		draw_polyline(PackedVector2Array([Vector2(318, -34), Vector2(236, -34), Vector2(236, 38), Vector2(318, 38), Vector2(288, 2), Vector2(318, -34)]), ink, 5.0, true)
		# plaque
		draw_style_box(UI.flat_style(Color(ink.r, ink.g, ink.b, 0.28), 32), Rect2(-238, -42, 476, 104))
		draw_style_box(UI.flat_style(UI.GOLD, 32, 6, ink), Rect2(-240, -48, 480, 104))
		draw_style_box(UI.flat_style(Color(1, 1, 1, 0.38), 16), Rect2(-214, -38, 428, 14))
		UI.draw_sparkle(self, Vector2(-206, 6), 17, ink)
		UI.draw_sparkle(self, Vector2(206, 6), 17, ink)
		UI.draw_sparkle(self, Vector2(-206, 6), 8, UI.VANILLA)
		UI.draw_sparkle(self, Vector2(206, 6), 8, UI.VANILLA)
		var f := UI.font(58, 600, "Display")
		var txt := "All Tidy!"
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
		draw_string_outline(f, Vector2(-tw * 0.5, 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, 0, ink)
		draw_string(f, Vector2(-tw * 0.5, 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, ink)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# ---- drawn starburst rays behind the banner ----
	if _banner_s > 0.01:
		var ray_a: float = _banner_s * clampf((LIFE - _t) / 0.8, 0.0, 1.0)
		for i in 10:
			var ang := float(i) * TAU / 10.0 + 0.25
			var p0 := BANNER + Vector2(cos(ang), sin(ang)) * 300.0
			var p1 := BANNER + Vector2(cos(ang), sin(ang)) * (300.0 + 46.0 * _banner_s)
			draw_line(p0, p1, Color(1.0, 0.98, 0.86, 0.55 * ray_a), 7.0, true)
