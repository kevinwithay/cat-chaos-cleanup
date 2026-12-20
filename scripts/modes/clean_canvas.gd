class_name CleanCanvas
extends Control
## Procedural stain layer for Clean Swipe. Blobs fade and pop as the finger rubs over them.

signal stroke_started
signal stroke_ended
signal changed
signal blob_popped(world_pos, kind)

var blobs: Array = []
var brush_radius := 92.0
var enabled := true
var _pressed := false
var _cursor := Vector2(-9999, -9999)
var _time := 0.0
var total_weight := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func setup(seed_val: int, count: int, rect_norm: Array, kinds: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	blobs.clear()
	total_weight = 0.0
	var W := size.x
	var H := size.y
	var rx: float = float(rect_norm[0]) if rect_norm.size() > 0 else 0.2
	var ry: float = float(rect_norm[1]) if rect_norm.size() > 1 else 0.25
	var rw: float = float(rect_norm[2]) if rect_norm.size() > 2 else 0.6
	var rh: float = float(rect_norm[3]) if rect_norm.size() > 3 else 0.5
	for i in count:
		var kind: String = str(kinds[rng.randi_range(0, kinds.size() - 1)]) if not kinds.is_empty() else "mud"
		var r := 52.0
		if kind == "soap":
			r = rng.randf_range(42.0, 66.0)
		elif kind == "mud":
			r = rng.randf_range(36.0, 62.0)
		elif kind == "dust":
			r = rng.randf_range(34.0, 58.0)
		else:
			r = rng.randf_range(26.0, 44.0)
		var ang := rng.randf_range(0.0, TAU)
		var rad := sqrt(rng.randf()) * 0.5
		var u := clampf(0.5 + cos(ang) * rad * 1.86, 0.0, 1.0)
		var v := clampf(0.5 + sin(ang) * rad * 1.86, 0.0, 1.0)
		var pos := Vector2((rx + rw * u) * W, (ry + rh * v) * H)
		var margin := r + 14.0
		pos.x = clampf(pos.x, margin, W - margin)
		pos.y = clampf(pos.y, margin, H - margin)
		var sats: Array = []
		var sat_n := 3 if kind != "leaf" else 2
		for k in sat_n:
			var sa := rng.randf_range(0.0, TAU)
			var sd := r * rng.randf_range(0.45, 0.82)
			var off := Vector2(cos(sa), sin(sa)) * sd
			var sr := r * rng.randf_range(0.42, 0.68)
			var sp := Vector2(clampf(pos.x + off.x, sr + 6.0, W - sr - 6.0), clampf(pos.y + off.y, sr + 6.0, H - sr - 6.0))
			sats.append({"pos": sp, "r": sr})
		var weight := r * r
		blobs.append({"pos": pos, "r": r, "kind": kind, "hp": 1.0, "weight": weight, "sats": sats, "seed": rng.randf()})
		total_weight += weight
	total_weight = max(1.0, total_weight)
	queue_redraw()

func progress() -> float:
	var cleaned := 0.0
	for b in blobs:
		cleaned += (1.0 - float(b["hp"])) * float(b["weight"])
	return clampf(cleaned / total_weight, 0.0, 1.0)

func active_count() -> int:
	var n := 0
	for b in blobs:
		if float(b["hp"]) > 0.0:
			n += 1
	return n

func snapshot() -> PackedFloat32Array:
	var arr := PackedFloat32Array()
	for b in blobs:
		arr.append(float(b["hp"]))
	return arr

func restore(snap: PackedFloat32Array) -> void:
	for i in mini(blobs.size(), snap.size()):
		blobs[i]["hp"] = snap[i]
	queue_redraw()
	changed.emit()

func is_scrubbing() -> bool:
	return _pressed

func set_enabled(on: bool) -> void:
	enabled = on
	if not on and _pressed:
		_pressed = false
		stroke_ended.emit()
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		else:
			_end()
	elif event is InputEventMouseMotion:
		if _pressed:
			_cursor = event.position
	elif event is InputEventScreenTouch:
		if event.pressed:
			_begin(event.position)
		else:
			_end()
	elif event is InputEventScreenDrag:
		if _pressed:
			_cursor = event.position

func _begin(pos: Vector2) -> void:
	if _pressed or not enabled:
		return
	_pressed = true
	_cursor = pos
	stroke_started.emit()
	queue_redraw()

func _end() -> void:
	if not _pressed:
		return
	# one last tiny scrub tick so a quick tap still does something
	_apply_brush(_cursor, 0.03, 1.0)
	_pressed = false
	stroke_ended.emit()
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	if _pressed and enabled:
		_apply_brush(_cursor, delta, 1.0)
		queue_redraw()

func _apply_brush(pos: Vector2, delta: float, strength: float) -> bool:
	var any := false
	for b in blobs:
		var hp := float(b["hp"])
		if hp <= 0.0:
			continue
		var r := float(b["r"])
		var eff := brush_radius + r * 0.5
		var d := pos.distance_to(b["pos"])
		if d < eff:
			var factor := 1.0 - (d / eff) * 0.45
			var rate := 1.45
			if str(b["kind"]) == "soap":
				rate = 2.0
			elif str(b["kind"]) == "dust":
				rate = 1.25
			elif str(b["kind"]) == "leaf":
				rate = 1.8
			var nhp: float = max(0.0, hp - rate * factor * strength * delta)
			b["hp"] = nhp
			any = true
			if nhp <= 0.0 and hp > 0.0:
				blob_popped.emit(global_position + Vector2(b["pos"]), str(b["kind"]))
	if any:
		changed.emit()
	return any

func magic_clean(center: Vector2, radius: float) -> int:
	var popped := 0
	for b in blobs:
		var hp := float(b["hp"])
		if hp <= 0.0:
			continue
		if center.distance_to(b["pos"]) <= radius + float(b["r"]) * 0.4:
			b["hp"] = 0.0
			popped += 1
			blob_popped.emit(global_position + Vector2(b["pos"]), str(b["kind"]))
	if popped > 0:
		changed.emit()
		queue_redraw()
	return popped

func _draw() -> void:
	for b in blobs:
		var hp := float(b["hp"])
		if hp <= 0.015:
			continue
		_draw_blob(b, hp)
	if _pressed and enabled:
		_draw_brush_cursor()

func _draw_blob(b: Dictionary, hp: float) -> void:
	var kind := str(b["kind"])
	var pos: Vector2 = b["pos"]
	var r := float(b["r"])
	var k := 0.8 + 0.2 * hp
	var vis := clampf(hp * 0.92 + 0.1, 0.0, 1.0)
	var base := Color("#8B5A36")
	var dark := Color("#5E3A22")
	var lite := Color("#B98A5E")
	var alpha := 0.93
	if kind == "soap":
		base = Color("#FFFDF8")
		dark = Color("#9FC6E4")
		lite = Color("#FFFFFF")
		alpha = 0.92
	elif kind == "dust":
		base = Color("#B8A49A")
		dark = Color("#8C786E")
		lite = Color("#DDCEC4")
		alpha = 0.72
	elif kind == "leaf":
		base = Color("#6E9A52")
		dark = Color("#3F6B3A")
		lite = Color("#A7D27A")
		alpha = 0.96
	var c_main := base
	c_main.a = alpha * vis
	var c_dark := dark
	c_dark.a = min(1.0, alpha + 0.04) * vis
	var c_lite := lite
	c_lite.a = 0.75 * vis
	# satellite lobes first
	for sat in b["sats"]:
		var sp: Vector2 = sat["pos"]
		var sr := float(sat["r"]) * k
		draw_circle(sp, sr, c_main)
		if kind == "soap":
			draw_arc(sp, sr, 0.0, TAU, 18, c_dark, 5.0, true)
	# main blob
	draw_circle(pos, r * k, c_main)
	if kind == "soap":
		draw_arc(pos, r * k, 0.0, TAU, 28, c_dark, 6.0, true)
	# grime shadow crescent + highlight
	draw_circle(pos + Vector2(r * 0.2, r * 0.22) * k, r * 0.48 * k, c_dark)
	draw_circle(pos + Vector2(r * 0.2, r * 0.22) * k, r * 0.34 * k, c_main)
	draw_circle(pos - Vector2(r * 0.34, r * 0.34) * k, r * 0.16 * k, c_lite)
	if kind == "leaf":
		# tiny leaf vein marks for fun
		var ang := float(b["seed"]) * TAU
		var dirv := Vector2(cos(ang), sin(ang))
		draw_line(pos - dirv * r * 0.45 * k, pos + dirv * r * 0.45 * k, c_dark, 6.0, true)

func _draw_brush_cursor() -> void:
	var c := _cursor
	draw_arc(c, brush_radius, 0.0, TAU, 44, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.55), 9.0, true)
	draw_arc(c, brush_radius - 11.0, 0.0, TAU, 44, Color(1, 1, 1, 0.9), 6.0, true)
	for i in 5:
		var a := _time * 2.6 + float(i) * TAU / 5.0
		var bp := c + Vector2(cos(a), sin(a)) * (brush_radius - 26.0)
		var br := 9.0 + 3.0 * sin(_time * 5.0 + float(i))
		draw_circle(bp, br, Color(1, 1, 1, 0.88))
		draw_arc(bp, br, 0.0, TAU, 12, Color(UI.SKY_DARK.r, UI.SKY_DARK.g, UI.SKY_DARK.b, 0.7), 3.0, true)
