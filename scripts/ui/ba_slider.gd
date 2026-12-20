class_name BeforeAfterSlider
extends Control
## Draggable before/after reveal with rounded frame, pill badges and a chunky sliding handle.

var before_tex: Texture2D = null
var after_tex: Texture2D = null
var fit_mode := false
var handle := 0.56
var _dragging := false
var _pad := 8.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = false
	resized.connect(queue_redraw)

func configure(before: Texture2D, after: Texture2D, fit: bool) -> void:
	before_tex = before
	after_tex = after
	fit_mode = fit
	queue_redraw()

func _inner_rect() -> Rect2:
	return Rect2(_pad, _pad, size.x - _pad * 2.0, size.y - _pad * 2.0)

func _dest_rect() -> Rect2:
	var inner := _inner_rect()
	if fit_mode:
		var aspect := 1.0
		var tex: Texture2D = after_tex if after_tex != null else before_tex
		if tex != null:
			var s := tex.get_size()
			if s.y > 0.0:
				aspect = s.x / s.y
		var dw := inner.size.x
		var dh := dw / aspect
		if dh > inner.size.y:
			dh = inner.size.y
			dw = dh * aspect
		return Rect2(inner.position + (inner.size - Vector2(dw, dh)) * 0.5, Vector2(dw, dh))
	return inner

func _cover_src(tex: Texture2D, dest: Rect2) -> Rect2:
	if tex == null:
		return Rect2(0, 0, 1, 1)
	var s := tex.get_size()
	if s.x <= 1.0 or s.y <= 1.0:
		return Rect2(0, 0, s.x, s.y)
	var tex_aspect := s.x / s.y
	var dest_aspect := dest.size.x / maxf(1.0, dest.size.y)
	var src := Rect2(Vector2.ZERO, s)
	if tex_aspect > dest_aspect:
		var nw := s.y * dest_aspect
		src = Rect2((s.x - nw) * 0.5, 0, nw, s.y)
	else:
		var nh := s.x / dest_aspect
		src = Rect2(0, (s.y - nh) * 0.5, s.x, nh)
	return src

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
		if event.pressed:
			_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventScreenDrag and _dragging:
		_set_from_x(event.position.x)
		accept_event()

func _set_from_x(x: float) -> void:
	var dest := _dest_rect()
	var h := (x - dest.position.x) / maxf(1.0, dest.size.x)
	handle = clampf(h, 0.06, 0.94)
	queue_redraw()

func _pill(rect: Rect2, txt: String, fs: int = 26) -> void:
	draw_style_box(UI.flat_style(UI.alpha(UI.INK, 0.25), 22, 0, Color.TRANSPARENT, 5, UI.alpha(UI.INK, 0.25), Vector2(0, 4)), Rect2(rect.position + Vector2(0, 3), rect.size))
	draw_style_box(UI.flat_style(UI.INK, 22), rect)
	draw_style_box(UI.flat_style(UI.VANILLA, 18), rect.grow(-3.5))
	draw_style_box(UI.flat_style(Color(1, 1, 1, 0.6), 12), Rect2(rect.position.x + 14, rect.position.y + 6, rect.size.x - 28, 10))
	var f := UI.font(fs, 700, "Caps")
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(rect.position.x + (rect.size.x - tw) * 0.5, rect.position.y + rect.size.y * 0.5 + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)

func _draw() -> void:
	var inner := _inner_rect()
	draw_style_box(UI.flat_style(UI.INK, 26), Rect2(Vector2.ZERO, size))
	draw_style_box(UI.flat_style(Color("#4B3A5E"), 21), inner)
	# checkerboard backdrop so letterboxed areas look deliberate
	var step := 32
	for gy in range(int(inner.position.y), int(inner.end.y), step):
		for gx in range(int(inner.position.x), int(inner.end.x), step):
			if ((gx - int(inner.position.x)) / step + (gy - int(inner.position.y)) / step) % 2 == 0:
				draw_rect(Rect2(gx, gy, step, step).intersection(inner), Color("#5A476E"))
	var dest := _dest_rect()
	if before_tex == null and after_tex == null:
		# graceful placeholder (e.g. headless tests)
		var f := UI.font(44, 600, "Display")
		var msg := "Before  →  After"
		var tw := f.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + 14), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, UI.CREAM)
		for k in 5:
			UI.draw_sparkle(self, Vector2(size.x * 0.5 + cos(float(k) * 1.7) * 200.0, size.y * 0.5 + sin(float(k) * 2.1) * 120.0), 16.0, [UI.GOLD, UI.CORAL, UI.MINT, UI.SKY, UI.LILAC][k])
		return
	# "after" spans the whole destination
	if after_tex != null:
		var src_a := _cover_src(after_tex, dest)
		draw_texture_rect_region(after_tex, dest, src_a, Color(1, 1, 1, 1), false)
	elif before_tex != null:
		var src_b0 := _cover_src(before_tex, dest)
		draw_texture_rect_region(before_tex, dest, src_b0, Color(1, 1, 1, 1), false)
	# "before" clipped to the left of the handle
	if before_tex != null:
		var src_b := _cover_src(before_tex, dest)
		var clip_w := dest.size.x * handle
		var src_left := Rect2(src_b.position, Vector2(src_b.size.x * handle, src_b.size.y))
		var dst_left := Rect2(dest.position, Vector2(clip_w, dest.size.y))
		draw_texture_rect_region(before_tex, dst_left, src_left, Color(1, 1, 1, 1), false)
	# labels
	var lx := dest.position.x + 16.0
	var ly := dest.position.y + 16.0
	_pill(Rect2(lx, ly, 136, 50), "BEFORE", 22)
	var rx := dest.end.x - 16.0 - 116.0
	_pill(Rect2(rx, ly, 116, 50), "AFTER", 22)
	# vertical divider
	var hx := dest.position.x + dest.size.x * handle
	draw_style_box(UI.flat_style(UI.alpha(UI.INK, 0.35), 8), Rect2(hx - 12, dest.position.y, 24, dest.size.y))
	draw_style_box(UI.flat_style(UI.INK, 6), Rect2(hx - 8, dest.position.y, 16, dest.size.y))
	draw_style_box(UI.flat_style(UI.VANILLA, 3), Rect2(hx - 2.5, dest.position.y, 5, dest.size.y))
	# handle
	var cy := dest.position.y + dest.size.y * 0.5
	draw_style_box(UI.flat_style(UI.alpha(UI.INK, 0.25), 48, 0, Color.TRANSPARENT, 10, UI.alpha(UI.INK, 0.25), Vector2(0, 8)), Rect2(hx - 46, cy - 42, 92, 92))
	draw_style_box(UI.flat_style(UI.INK, 46), Rect2(hx - 46, cy - 46, 92, 92))
	draw_style_box(UI.flat_style(UI.BUTTER, 41), Rect2(hx - 41, cy - 42, 82, 82))
	draw_style_box(UI.flat_style(UI.lighten(UI.BUTTER, 0.45), 28), Rect2(hx - 30, cy - 34, 60, 28))
	draw_style_box(UI.flat_style(UI.BUTTER_DARK, 10), Rect2(hx - 28, cy + 26, 56, 9))
	# arrows
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 22, cy + 2), Vector2(hx - 7, cy - 12), Vector2(hx - 7, cy + 16)]), UI.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(hx + 22, cy + 2), Vector2(hx + 7, cy - 12), Vector2(hx + 7, cy + 16)]), UI.INK)
