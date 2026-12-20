extends Node
## UI kit for Cat Chaos Cleanup — hi-bit pixel-art windows, buttons, icons, fonts and FX helpers.

const W := 1080
var H := 1920

# Palette (docs/design/STYLE_GUIDE.md)
const INK := Color("#2E2238")
const AUBERGINE := Color("#453454")
const CREAM := Color("#FFF3D6")
const VANILLA := Color("#FFFBE9")
const DUSTY := Color("#7B6A8F")
const CORAL := Color("#FF7A8A")
const DEEP_CORAL := Color("#C94F6D")
const MINT := Color("#7FE3C0")
const TEAL := Color("#2F9E8F")
const SKY := Color("#7CC7FF")
const SKY_DARK := Color("#3F7BC4")
const BUTTER := Color("#FFD45C")
const BUTTER_DARK := Color("#D98A2B")
const LILAC := Color("#B79BFF")
const LILAC_DARK := Color("#7455B8")
const PEACH := Color("#FFB98A")
const ROSE := Color("#FF9FB4")
const GOLD := Color("#FFC83D")
const LEAF := Color("#6ED47C")
const FOG := Color("#D9D0E3")
const WHITE := Color("#FFFBE9")

var app = null
var fx = null

var _fonts: Dictionary = {}
var _pixel_font: FontFile
var _press_font: FontFile
var _panel_tex: Dictionary = {}
var _grad_tex: Dictionary = {}

func _ready() -> void:
	var vs := get_viewport().get_visible_rect().size
	if vs.y > 1920.0 and absf(vs.x - 1080.0) < 4.0:
		H = int(round(vs.y))
	_pixel_font = load("res://assets/fonts/PixelifySans.ttf")
	_press_font = load("res://assets/fonts/PressStart2P.ttf")

func v_extra() -> float:
	return maxf(0.0, float(H) - 1920.0)

func shift_content(root: Node, dy: float, skip: Array = []) -> void:
	if absf(dy) < 0.5:
		return
	for ch in root.get_children():
		if ch in skip:
			continue
		if ch is Control:
			ch.position.y += dy

# ---------------------------------------------------------------- colour helpers
func lighten(c: Color, t: float) -> Color:
	return c.lerp(Color.WHITE, t)

func darken(c: Color, t: float) -> Color:
	return c.lerp(INK, t)

func mixc(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, t)

# ---------------------------------------------------------------- fonts
func font(size: int = 36, weight: int = 700, family: String = "Pixel") -> Font:
	var key := "%s:%d:%d" % [family, size, weight]
	if _fonts.has(key):
		return _fonts[key]
	if family == "Press":
		var pf := FontVariation.new()
		pf.base_font = _press_font
		_fonts[key] = pf
		return pf
	var fv := FontVariation.new()
	fv.base_font = _pixel_font
	var vars := {}
	var ts := TextServerManager.get_primary_interface()
	vars[ts.name_to_tag("wght")] = float(clampi(weight, 400, 700))
	fv.variation_opentype = vars
	_fonts[key] = fv
	return fv

func label(text: String, size: int = 36, color: Color = INK, weight: int = 700, family: String = "Pixel", align: int = HORIZONTAL_ALIGNMENT_CENTER, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(size, weight, family))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func label_at(parent: Node, text: String, size: int, color: Color, rect: Rect2, weight: int = 700, family: String = "Pixel", align: int = HORIZONTAL_ALIGNMENT_CENTER, wrap: bool = false) -> Label:
	var l := label(text, size, color, weight, family, align, wrap)
	l.position = rect.position
	l.size = rect.size
	parent.add_child(l)
	return l

func with_shadow(l: Label, offset: Vector2 = Vector2(4, 4), color: Color = AUBERGINE) -> Label:
	l.add_theme_color_override("font_shadow_color", color)
	l.add_theme_constant_override("shadow_offset_x", int(offset.x))
	l.add_theme_constant_override("shadow_offset_y", int(offset.y))
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l

# ---------------------------------------------------------------- pixel panel styleboxes
func _build_panel_image(color: Color, mode: String) -> Image:
	var N := 24
	var body_h := 22
	var shadow_px := 2
	var border := 2
	if mode == "pressed":
		body_h = 21
		shadow_px = 1
	elif mode == "flat":
		shadow_px = 0
	var fill := color
	var inset_steps := [3, 2, 1]
	if mode == "hover":
		fill = lighten(color, 0.09)
	elif mode == "pressed":
		fill = darken(color, 0.12)
	elif mode == "disabled":
		fill = FOG
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(0, body_h + shadow_px):
		for x in range(N):
			var col := Color(0, 0, 0, 0)
			if y < body_h:
				var top_i: int = inset_steps[mini(y, 2)] if y < 3 else 0
				var bot_row := body_h - 1 - y
				var bot_i: int = inset_steps[mini(bot_row, 2)] if bot_row < 3 else 0
				var inset: int = max(top_i, bot_i)
				if x >= inset and x <= N - 1 - inset:
					var edge: int = min(min(x - inset, N - 1 - inset - x), min(y, body_h - 1 - y))
					if edge < border:
						col = INK if mode != "disabled" else Color("#6F617E")
					else:
						var is_top: bool = y == border
						var is_bottom: bool = y == body_h - 1 - border
						var is_left: bool = (x - inset) == border
						var is_right: bool = (N - 1 - inset - x) == border
						if mode == "disabled":
							if is_top or is_left:
								col = lighten(FOG, 0.3)
							elif is_bottom or is_right:
								col = darken(FOG, 0.14)
							else:
								col = FOG
						elif mode == "pressed":
							if is_top or is_left:
								col = darken(fill, 0.2)
							elif is_bottom or is_right:
								col = lighten(fill, 0.16)
							else:
								col = fill
						else:
							if is_top or is_left:
								col = lighten(fill, 0.36)
							elif is_bottom or is_right:
								col = darken(fill, 0.24)
							else:
								col = fill
								# tiny ordered dither accents near the bottom for a 16-bit cloth feel
								if mode == "normal" and edge == border + 2 and ((x + y) % 4 == 0) and y > body_h / 2:
									col = lighten(fill, 0.08)
			else:
				var sy: int = y - body_h
				var sh_inset: int = 4 + sy
				var sh_inset_r: int = 4 + sy
				if x >= sh_inset and x <= N - 1 - sh_inset_r:
					var a := 0.42 if sy == 0 else 0.26
					col = Color(INK.r, INK.g, INK.b, a)
			img.set_pixel(x, y, col)
	return img

func panel_style(color: Color, mode: String = "normal") -> StyleBoxTexture:
	var key := "%s:%s" % [color.to_html(false), mode]
	if _panel_tex.has(key):
		return _panel_tex[key]
	var sb := StyleBoxTexture.new()
	sb.texture = _scaled_panel_image(color, mode)
	var margin := 44
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	if mode == "pressed":
		sb.content_margin_left = 28
		sb.content_margin_right = 28
		sb.content_margin_top = 34
		sb.content_margin_bottom = 22
	else:
		sb.content_margin_left = 28
		sb.content_margin_right = 28
		sb.content_margin_top = 24
		sb.content_margin_bottom = 34
	_panel_tex[key] = sb
	return sb

func _scaled_panel_image(color: Color, mode: String) -> ImageTexture:
	var low := _build_panel_image(color, mode)
	var big := low.duplicate()
	big.resize(96, 96, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(big)

# ---------------------------------------------------------------- cards and buttons
func card(color: Color = CREAM, radius: int = 40, border: int = 8, shadow: bool = true) -> Card:
	# radius/border kept in the signature for call-site readability; pixel panel style is fixed.
	var c := Card.new()
	c.fill_color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _apply_btn_styles(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("normal", panel_style(color, "normal"))
	b.add_theme_stylebox_override("hover", panel_style(color, "hover"))
	b.add_theme_stylebox_override("pressed", panel_style(color, "pressed"))
	b.add_theme_stylebox_override("disabled", panel_style(color, "disabled"))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", DUSTY)
	b.add_theme_color_override("icon_normal_color", Color.WHITE)
	b.add_theme_color_override("icon_hover_color", Color.WHITE)
	b.add_theme_color_override("icon_pressed_color", Color.WHITE)
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.45))

func attach_pop(b: BaseButton, strength: float = 0.95) -> void:
	b.button_down.connect(func():
		if b.disabled: return
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(strength, strength), 0.06)
	)
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)

func button(text: String, icon_id: String = "", color: Color = CORAL, btn_size: Vector2 = Vector2(860, 148), font_size: int = 50, icon_px: int = 72, text_color: Color = INK) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = btn_size
	b.size = btn_size
	b.pivot_offset = btn_size * 0.5
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font(font_size, 700, "Pixel"))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_constant_override("h_separation", 16)
	_apply_btn_styles(b, color)
	if icon_id != "":
		b.icon = Assets.tex(icon_id)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", icon_px)
	attach_pop(b)
	b.pressed.connect(func(): Audio.play("tap", 1.0, -5.0))
	return b

func icon_button(icon_id: String, color: Color = SKY, diameter: int = 128, icon_frac: float = 0.64) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(diameter, diameter)
	b.size = Vector2(diameter, diameter)
	b.pivot_offset = Vector2(diameter, diameter) * 0.5
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_btn_styles(b, color)
	var isz := int(diameter * icon_frac)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = Assets.tex(icon_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(isz, isz)
	icon.position = Vector2((diameter - isz) * 0.5, (diameter - isz) * 0.5)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_child(icon)
	b.set_meta("icon_rect", icon)
	attach_pop(b, 0.92)
	b.pressed.connect(func(): Audio.play("tap", 1.0, -5.0))
	return b

func set_btn_enabled(b: Button, enabled: bool) -> void:
	if not is_instance_valid(b):
		return
	b.disabled = not enabled
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	if b.has_meta("icon_rect"):
		var icon: TextureRect = b.get_meta("icon_rect")
		icon.modulate = Color(1, 1, 1, 1.0 if enabled else 0.45)

func icon_rect(icon_id: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Assets.tex(icon_id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t

func star_row(stars: int, total: int = 3, star_size: int = 88, gap: int = 6) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in total:
		var t := icon_rect("ui_star" if i < stars else "ui_star_empty", star_size)
		t.custom_minimum_size = Vector2(star_size, star_size)
		row.add_child(t)
	row.size = Vector2(total * star_size + (total - 1) * gap, star_size)
	return row

# ---------------------------------------------------------------- pixel banded backdrop
func gradient_tex(top: Color, bottom: Color, bands: int = 14) -> GradientTexture2D:
	var key := "%s:%s:%d" % [top.to_html(false), bottom.to_html(false), bands]
	if _grad_tex.has(key):
		return _grad_tex[key]
	var g := Gradient.new()
	var cols := PackedColorArray()
	var offs := PackedFloat32Array()
	for i in bands:
		var t := float(i) / float(max(1, bands - 1))
		var c := top.lerp(bottom, t)
		# stair-step bands: two offsets per band, same colour, so interpolation stays flat inside a band
		var a := float(i) / float(bands)
		var b := float(i + 1) / float(bands)
		cols.append(c)
		offs.append(a)
		cols.append(c)
		offs.append(b)
	g.colors = cols
	g.offsets = offs
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 8
	tex.height = 512
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	_grad_tex[key] = tex
	return tex

func draw_pixel_backdrop(canvas: CanvasItem, top: Color, bottom: Color, accent: Color = Color.TRANSPARENT) -> void:
	canvas.draw_texture_rect(gradient_tex(top, bottom), Rect2(0, 0, W, H), false)
	# 16-bit style dithered seam pixels + corner glints (drawn with opaque squares, no blur)
	if accent.a > 0.0:
		var c1 := accent.lerp(top, 0.55)
		for gx in range(24, W, 96):
			var h := 14 + int(sin(float(gx) * 0.021) * 8.0)
			for k in range(0, h, 12):
				canvas.draw_rect(Rect2(gx, 1230 + k, 24, 6), c1)
			for k in range(0, h, 12):
				canvas.draw_rect(Rect2(W - gx - 24, 1470 + k, 24, 6), c1.lerp(bottom, 0.4))
		for gx in range(0, W, 48):
			for gy in range(0, 140, 48):
				if (gx / 48 + gy / 48) % 2 == 0:
					canvas.draw_rect(Rect2(gx + 8, gy + 12, 10, 10), c1)

# ---------------------------------------------------------------- feedback helpers
func haptic(ms: int = 20) -> void:
	if bool(Game.settings.get("haptics", true)):
		Input.vibrate_handheld(ms)

func burst(pos: Vector2, color: Color, count: int = 14, kind: String = "sparkle", power: float = 1.0) -> void:
	if fx != null and is_instance_valid(fx):
		fx.burst(pos, color, count, kind, power)

func confetti(count: int = 90) -> void:
	if fx != null and is_instance_valid(fx):
		fx.confetti(count)

func float_text(pos: Vector2, text: String, color: Color = CREAM, size: int = 44) -> void:
	if fx != null and is_instance_valid(fx):
		fx.float_text(pos, text, color, size)

func toast(text: String, icon_id: String = "") -> void:
	if app != null and app.has_method("show_toast"):
		app.show_toast(text, icon_id)

func fmt_time(seconds: float) -> String:
	var s := int(max(0.0, seconds))
	return "%d:%02d" % [s / 60, s % 60]
