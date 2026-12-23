extends Node
## Cozy storybook UI kit for Cat Chaos Cleanup.
## Hi-bit pixel art on the game layer, soft rounded UI on top: Fredoka display type,
## Nunito body type, dimensional panels and buttons, ambient motion and safe-area helpers.

const W := 1080
var H := 1920
## Camera-notch / status-bar insets in logical canvas pixels (filled from DisplayServer on mobile).
var safe_top := 0.0
var safe_bottom := 0.0
var safe_left := 0.0
var safe_right := 0.0

# Palette (docs/design/STYLE_GUIDE.md)
const INK := Color("#2E2238")
const AUBERGINE := Color("#453454")
const CREAM := Color("#FFF3D6")
const VANILLA := Color("#FFFBE9")
const DUSTY := Color("#675779")  # darkened for 4.5:1+ body text on every paper tint
const CORAL := Color("#FF7A8A")
const DEEP_CORAL := Color("#C94F6D")
const MINT := Color("#7FE3C0")
const TEAL := Color("#2F9E8F")
const TEAL_TEXT := Color("#1D6A60")  # readable teal for text on cream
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
var _fredoka: FontFile
var _nunito: FontFile
var _press_font: FontFile
var _panel_tex: Dictionary = {}
var _grad_tex: Dictionary = {}
var _flat_styles: Dictionary = {}
var _radial_tex: Dictionary = {}
var _backdrop_tex: Dictionary = {}
var _dot_tex: Dictionary = {}

func _ready() -> void:
	_fredoka = load("res://assets/fonts/Fredoka.ttf")
	_nunito = load("res://assets/fonts/Nunito.ttf")
	_press_font = load("res://assets/fonts/PressStart2P.ttf")
	refresh_layout()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(refresh_layout):
		get_viewport().size_changed.connect(refresh_layout)

# ---------------------------------------------------------------- layout + safe area
func refresh_layout() -> void:
	var vs := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(W, H)
	H = 1920
	if absf(vs.x - 1080.0) < 6.0 and vs.y > 1920.0:
		H = int(round(vs.y))
	_apply_safe_area()

func _arg_float(prefix: String, fallback: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return float(a.substr(prefix.length()))
	return fallback

func _apply_safe_area() -> void:
	# Debug override for screenshot runs: --safe-top=96 --safe-bottom=48
	var dbg_top := _arg_float("--safe-top=", -1.0)
	var dbg_bottom := _arg_float("--safe-bottom=", -1.0)
	if dbg_top >= 0.0 or dbg_bottom >= 0.0:
		safe_top = maxf(0.0, dbg_top) if dbg_top >= 0.0 else 0.0
		safe_bottom = maxf(0.0, dbg_bottom) if dbg_bottom >= 0.0 else 0.0
		return
	safe_top = 0.0
	safe_bottom = 0.0
	if DisplayServer.get_name() == "headless":
		return
	# Android/iOS: keep HUD, titles and overlay cards below camera cutouts and the status bar.
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var scr: Vector2i = DisplayServer.screen_get_size()
		if safe.size.y > 0 and scr.y > 0:
			var ratio := float(H) / float(scr.y)
			safe_top = clampf(float(safe.position.y) * ratio, 0.0, 260.0)
			safe_bottom = clampf(float(scr.y - (safe.position.y + safe.size.y)) * ratio, 0.0, 180.0)
			safe_left = clampf(float(safe.position.x) * float(W) / float(max(1, scr.x)), 0.0, 160.0)
			safe_right = clampf(float(scr.x - (safe.position.x + safe.size.x)) * float(W) / float(max(1, scr.x)), 0.0, 160.0)

func v_extra() -> float:
	return maxf(0.0, float(H) - 1920.0 - safe_top - safe_bottom)

func shift_content(root: Node, dy: float, skip: Array = []) -> void:
	if absf(dy) < 0.5:
		return
	for ch in root.get_children():
		if ch in skip:
			continue
		if ch is Control and not ch.has_meta("safe_cover"):
			ch.position.y += dy

## Call at the end of a screen/overlay _ready(). Moves every content child below the camera notch /
## status bar while leaving full-screen dims and backdrops (meta "safe_cover" or full-screen ColorRects) alone.
func fit_safe(root: Node) -> void:
	if safe_top < 0.5:
		return
	for ch in root.get_children():
		if not (ch is Control):
			continue
		if ch.has_meta("safe_cover"):
			continue
		if ch is ColorRect and ch.position.x <= 1.0 and ch.position.y <= 1.0 and ch.size.x >= W - 4.0 and ch.size.y >= H - 4.0:
			continue
		ch.position.y += safe_top

func safe_y(y: float) -> float:
	return y + safe_top

# ---------------------------------------------------------------- colour helpers
func lighten(c: Color, t: float) -> Color:
	return c.lerp(Color.WHITE, t)

func darken(c: Color, t: float) -> Color:
	return c.lerp(INK, t)

func mixc(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, t)

func alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

# ---------------------------------------------------------------- fonts
func font(size: int = 36, weight: int = 700, family: String = "Pixel") -> Font:
	var fam := family
	if fam == "Pixel" or fam == "Fredoka":
		fam = "Display"
	elif fam == "Nunito":
		fam = "Body"
	elif fam == "Press":
		fam = "Caps"
	var key := "%s:%d:%d" % [fam, size, weight]
	if _fonts.has(key):
		return _fonts[key]
	var fv := FontVariation.new()
	var vars := {}
	var ts := TextServerManager.get_primary_interface()
	match fam:
		"Body":
			fv.base_font = _nunito
			vars[ts.name_to_tag("wght")] = float(clampi(weight, 200, 1000))
		"Caps":
			fv.base_font = _nunito
			vars[ts.name_to_tag("wght")] = float(clampi(maxi(weight, 800), 200, 1000))
			fv.spacing_glyph = 2
		_:
			fv.base_font = _fredoka
			vars[ts.name_to_tag("wght")] = float(clampi(weight, 300, 700))
	fv.variation_opentype = vars
	_fonts[key] = fv
	return fv

func label(text: String, size: int = 36, color: Color = INK, weight: int = 700, family: String = "Pixel", align: int = HORIZONTAL_ALIGNMENT_CENTER, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(size, weight, family))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.add_theme_constant_override("line_spacing", maxi(3, int(size * 0.16)))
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

func with_shadow(l: Label, offset: Vector2 = Vector2(3, 4), color: Color = AUBERGINE) -> Label:
	l.add_theme_color_override("font_shadow_color", color)
	l.add_theme_constant_override("shadow_offset_x", int(offset.x))
	l.add_theme_constant_override("shadow_offset_y", int(offset.y))
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l

func caps(text: String, size: int = 24, color: Color = DUSTY, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return label(text.to_upper(), size, color, 800, "Caps", align, false)

# ---------------------------------------------------------------- rounded flat styles + radial glows
func flat_style(color: Color, radius: int = 24, border_w: int = 0, border_col: Color = Color.TRANSPARENT, shadow_size: int = 0, shadow_col: Color = Color(0, 0, 0, 0), shadow_offset: Vector2 = Vector2.ZERO) -> StyleBoxFlat:
	var key := "%s:%d:%d:%s:%d:%s:%s" % [color.to_html(true), radius, border_w, border_col.to_html(true), shadow_size, shadow_col.to_html(true), shadow_offset]
	if _flat_styles.has(key):
		return _flat_styles[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.0
	if border_w > 0:
		sb.border_width_left = border_w
		sb.border_width_right = border_w
		sb.border_width_top = border_w
		sb.border_width_bottom = border_w
		sb.border_color = border_col
	if shadow_size > 0:
		sb.shadow_size = shadow_size
		sb.shadow_color = shadow_col
		sb.shadow_offset = shadow_offset
	_flat_styles[key] = sb
	return sb

func radial_tex() -> GradientTexture2D:
	# One white radial falloff texture, tinted per draw call via modulate (cheap and cached once).
	if _radial_tex.has("white"):
		return _radial_tex["white"]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 160
	tex.height = 160
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_radial_tex["white"] = tex
	return tex

func draw_glow(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_texture_rect(radial_tex(), Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0), false, color)

## Full-screen gradient + three soft glows baked into one low-res cached texture (native SVG raster).
## Drawn as a single stretched quad by CozyBackdrop instead of re-blending huge glow quads each frame.
func backdrop_tex(top: Color, bottom: Color, accent: Color, intensity: float = 1.0) -> Texture2D:
	var key := "%s:%s:%s:%.2f:%d" % [top.to_html(false), bottom.to_html(false), accent.to_html(false), intensity, int(H)]
	if _backdrop_tex.has(key):
		return _backdrop_tex[key]
	var scale := 6.0
	var tw := 180
	var th := int(ceil(float(H) / scale))
	var c1 := Color(1.0, 0.98, 0.9)
	var c3 := lighten(bottom, 0.3)
	var top_l := lighten(top, 0.06)
	var mid := top.lerp(bottom, 0.42)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [tw, th, tw, th]
	svg += '<defs>'
	svg += '<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#%s"/><stop offset="0.45" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient>' % [top_l.to_html(false), mid.to_html(false), bottom.to_html(false)]
	svg += _radial_def("g1", c1, 0.34 * intensity)
	svg += _radial_def("g2", accent, 0.24 * intensity)
	svg += _radial_def("g3", c3, 0.38 * intensity)
	svg += '</defs>'
	svg += '<rect x="0" y="0" width="%d" height="%d" fill="url(#bg)"/>' % [tw, th]
	# glow 1 centred at (W*0.12, 140) r 640; glow 2 (W*0.96, 720) r 540; glow 3 (W*0.08, H*0.84) r 620
	svg += '<circle cx="%.2f" cy="%.2f" r="%.2f" fill="url(#g1)"/>' % [W * 0.12 / scale, 140.0 / scale, 640.0 / scale]
	svg += '<circle cx="%.2f" cy="%.2f" r="%.2f" fill="url(#g2)"/>' % [W * 0.96 / scale, 720.0 / scale, 540.0 / scale]
	svg += '<circle cx="%.2f" cy="%.2f" r="%.2f" fill="url(#g3)"/>' % [W * 0.08 / scale, float(H) * 0.84 / scale, 620.0 / scale]
	svg += '</svg>'
	var img := Image.new()
	var err := img.load_svg_from_string(svg, 1.0)
	var tex: Texture2D
	if err == OK and not img.is_empty():
		tex = ImageTexture.create_from_image(img)
	else:
		tex = gradient_tex(top, bottom)
	if _backdrop_tex.size() >= 24:
		_backdrop_tex.clear()
	_backdrop_tex[key] = tex
	return tex

func _radial_def(id: String, color: Color, alpha: float) -> String:
	return '<radialGradient id="%s" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#%s" stop-opacity="%.3f"/><stop offset="0.45" stop-color="#%s" stop-opacity="%.3f"/><stop offset="1" stop-color="#%s" stop-opacity="0"/></radialGradient>' % [id, color.to_html(false), alpha, color.to_html(false), alpha * 0.45, color.to_html(false)]

## 96x96 staggered dot-grid tile (the old per-frame draw loop drew ~1100 circles).
func dot_tile(color: Color, radius: float = 2.1) -> Texture2D:
	var key := "%s:%.2f" % [color.to_html(true), radius]
	if _dot_tex.has(key):
		return _dot_tex[key]
	var hex := "#" + color.to_html(false)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">'
	for c in [Vector2(36, 36), Vector2(84, 36), Vector2(12, 84), Vector2(60, 84)]:
		svg += '<circle cx="%.1f" cy="%.1f" r="%.2f" fill="%s" fill-opacity="%.3f"/>' % [c.x, c.y, radius, hex, color.a]
	svg += '</svg>'
	var img := Image.new()
	var err := img.load_svg_from_string(svg, 1.0)
	var tex: Texture2D
	if err == OK and not img.is_empty():
		tex = ImageTexture.create_from_image(img)
	else:
		var flat := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		flat.fill(Color(0, 0, 0, 0))
		tex = ImageTexture.create_from_image(flat)
	_dot_tex[key] = tex
	return tex

# ---------------------------------------------------------------- dimensional panel + button styleboxes
func _build_panel_image(color: Color, mode: String, kind: String) -> Image:
	# Rasterise the dimensional panel as an SVG with Godot's native SVG backend. This is ~100x
	# faster than hand-shading 96x96 pixels in GDScript (0.1 ms vs 20 ms per style), so opening a
	# map or turning a Story Book page no longer hitches on phones.
	var img := Image.new()
	var err := img.load_svg_from_string(_panel_svg(color, mode, kind), 1.0)
	if err != OK or img.is_empty():
		push_warning("Panel SVG rasterisation failed (%s)" % str(err))
		var fb := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		fb.fill(color if mode != "disabled" else FOG)
		return fb
	return img

func _panel_svg(color: Color, mode: String, kind: String) -> String:
	var N := 96.0
	var fill := color
	if mode == "hover":
		fill = lighten(color, 0.06)
	elif mode == "pressed":
		fill = darken(color, 0.05)
	elif mode == "disabled":
		fill = FOG
	var outline := Color("#6F617E") if mode == "disabled" else INK
	var is_btn := kind == "button"
	var radius := 25.0 if is_btn else 23.0
	var lip := 7.0 if is_btn else 5.0
	var shadow_dy := 8.0 if is_btn else 7.0
	var face_top := 2.0
	var face_bottom := N - 2.0 - lip - 2.0
	var shift := 0.0
	var shadow_a := 0.20
	if mode == "pressed":
		shift = 4.0 if is_btn else 2.0
		lip = 3.0
		shadow_dy = 5.0
		shadow_a = 0.14
		face_top += shift
		face_bottom = N - 2.0 - lip - shadow_dy
	elif mode == "flat":
		lip = 0.0
		shadow_dy = 0.0
		shadow_a = 0.0
		face_bottom = N - 2.0
	var top_c := lighten(fill, 0.30 if mode == "hover" else 0.24)
	var bot_c := darken(fill, 0.07 if mode != "pressed" else 0.13)
	var lip_c := darken(fill, 0.30 if mode != "disabled" else 0.14)
	if mode == "pressed":
		lip_c = darken(fill, 0.38)
	elif mode == "hover":
		lip_c = darken(fill, 0.25)
	var face_rect := Rect2(2.0, face_top, 92.0, face_bottom - face_top)
	var lip_bottom := face_bottom + lip
	var lip_rect := Rect2(2.0, face_top + 2.0 + shift, 92.0, lip_bottom - (face_top + 2.0 + shift))
	var face_in := face_rect.grow(-3.3)
	var face_hi := face_rect.grow(-5.4)
	var border := 3.4
	var ink_h := "#" + outline.to_html(false)
	var gloss_a := 0.42 * (0.55 if mode == "pressed" else 1.0)
	var gloss_y2 := face_rect.position.y + face_rect.size.y * 0.62
	var glint_cx := face_rect.position.x + face_rect.size.x * 0.23
	var glint_cy := face_rect.position.y + 10.5
	var glint_rx := face_rect.size.x * 0.22
	var shade_c := darken(fill, 0.22).to_html(false)
	var p := PackedStringArray()
	p.append('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">')
	p.append('<defs>')
	p.append('<linearGradient id="fg" gradientUnits="userSpaceOnUse" x1="0" y1="%.2f" x2="0" y2="%.2f">' % [face_rect.position.y, face_rect.end.y])
	p.append('<stop offset="0" stop-color="#%s"/>' % top_c.to_html(false))
	p.append('<stop offset="0.42" stop-color="#%s"/>' % fill.to_html(false))
	p.append('<stop offset="1" stop-color="#%s"/>' % bot_c.to_html(false))
	p.append('</linearGradient>')
	p.append('<linearGradient id="gg" gradientUnits="userSpaceOnUse" x1="0" y1="%.2f" x2="0" y2="%.2f">' % [face_rect.position.y, gloss_y2])
	p.append('<stop offset="0" stop-color="#ffffff" stop-opacity="%.3f"/>' % gloss_a)
	p.append('<stop offset="1" stop-color="#ffffff" stop-opacity="0"/>')
	p.append('</linearGradient>')
	p.append('<radialGradient id="gl" cx="0.5" cy="0.5" r="0.5">')
	p.append('<stop offset="0" stop-color="#ffffff" stop-opacity="0.17"/>')
	p.append('<stop offset="0.6" stop-color="#ffffff" stop-opacity="0.06"/>')
	p.append('<stop offset="1" stop-color="#ffffff" stop-opacity="0"/>')
	p.append('</radialGradient>')
	p.append('<linearGradient id="sh" gradientUnits="userSpaceOnUse" x1="0" y1="%.2f" x2="0" y2="%.2f">' % [face_rect.end.y - 16.0, face_rect.end.y])
	p.append('<stop offset="0" stop-color="#%s" stop-opacity="0"/>' % shade_c)
	p.append('<stop offset="1" stop-color="#%s" stop-opacity="0.35"/>' % shade_c)
	p.append('</linearGradient>')
	p.append('<clipPath id="ci"><rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="%.2f"/></clipPath>' % [face_in.position.x, face_in.position.y, face_in.size.x, face_in.size.y, maxf(1.0, radius - 3.3)])
	p.append('</defs>')
	if shadow_a > 0.0:
		p.append('<rect x="4.5" y="%.2f" width="87" height="86" rx="%.2f" fill="%s" fill-opacity="%.3f"/>' % [2.0 + shadow_dy, radius, ink_h, shadow_a])
	if lip > 0.0:
		var lo := lip_rect.grow(-border * 0.5)
		p.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="%.2f" fill="#%s" stroke="%s" stroke-width="%.2f"/>' % [lo.position.x, lo.position.y, lo.size.x, lo.size.y, maxf(1.0, radius - border * 0.5), lip_c.to_html(false), ink_h, border])
	var fo := face_rect.grow(-border * 0.5)
	p.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="%.2f" fill="url(#fg)" stroke="%s" stroke-width="%.2f"/>' % [fo.position.x, fo.position.y, fo.size.x, fo.size.y, maxf(1.0, radius - border * 0.5), ink_h, border])
	p.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="%.2f" fill="url(#gg)"/>' % [face_in.position.x, face_in.position.y, face_in.size.x, face_in.size.y, maxf(1.0, radius - 3.3)])
	if mode != "pressed" and mode != "disabled":
		p.append('<g clip-path="url(#ci)"><ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="4.8" fill="url(#gl)"/></g>' % [glint_cx, glint_cy, glint_rx])
	p.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="%.2f" fill="url(#sh)"/>' % [face_hi.position.x, face_hi.position.y, face_hi.size.x, face_hi.size.y, maxf(1.0, radius - 5.0)])
	p.append('</svg>')
	return "".join(p)

func panel_style(color: Color, mode: String = "normal", kind: String = "card") -> StyleBoxTexture:
	var key := "%s:%s:%s" % [color.to_html(false), mode, kind]
	if mode == "disabled":
		# Disabled panels always use FOG + the muted outline, so one cached texture serves every button.
		key = "disabled:%s" % kind
	if _panel_tex.has(key):
		return _panel_tex[key]
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(_build_panel_image(color, mode, kind))
	sb.texture_margin_left = 44
	sb.texture_margin_right = 44
	sb.texture_margin_top = 44
	sb.texture_margin_bottom = 44
	if kind == "button":
		sb.content_margin_left = 30
		sb.content_margin_right = 30
		if mode == "pressed":
			sb.content_margin_top = 22
			sb.content_margin_bottom = 20
		else:
			sb.content_margin_top = 14
			sb.content_margin_bottom = 28
	else:
		sb.content_margin_left = 28
		sb.content_margin_right = 28
		sb.content_margin_top = 22
		sb.content_margin_bottom = 28
	_panel_tex[key] = sb
	return sb

# ---------------------------------------------------------------- cards and buttons
func card(color: Color = CREAM, radius: int = 40, border: int = 8, shadow: bool = true) -> Card:
	var c := Card.new()
	c.fill_color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _apply_btn_styles(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("normal", panel_style(color, "normal", "button"))
	b.add_theme_stylebox_override("hover", panel_style(color, "hover", "button"))
	b.add_theme_stylebox_override("pressed", panel_style(color, "pressed", "button"))
	b.add_theme_stylebox_override("disabled", panel_style(color, "disabled", "button"))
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

func _attach_sheen(b: Button) -> void:
	if b.has_meta("sheen"):
		return
	b.clip_contents = true
	var sheen := ColorRect.new()
	sheen.color = Color(1, 1, 1, 0.26)
	sheen.size = Vector2(40, maxf(b.size.y, 80.0) * 2.2)
	sheen.pivot_offset = sheen.size * 0.5
	sheen.rotation = deg_to_rad(20)
	sheen.position = Vector2(-110, -b.size.y * 0.7)
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheen.modulate.a = 0.0
	b.add_child(sheen)
	b.set_meta("sheen", sheen)

func _sweep_sheen(b: Button) -> void:
	if not b.has_meta("sheen"):
		return
	var sheen: ColorRect = b.get_meta("sheen")
	if sheen == null or not is_instance_valid(sheen):
		return
	var w := maxf(b.size.x, 80.0)
	var tw := sheen.create_tween()
	sheen.position.x = -100.0
	sheen.modulate.a = 0.9
	tw.set_parallel(true)
	tw.tween_property(sheen, "position:x", w + 40.0, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(sheen, "modulate:a", 0.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _hover_scale(b: BaseButton) -> float:
	return 1.0 if b.disabled else 1.025

func attach_pop(b: BaseButton, strength: float = 0.95) -> void:
	_attach_sheen(b)
	b.pivot_offset = b.size * 0.5
	# Hover lift only on desktop pointer devices; on touchscreens a hover state can stick after a tap.
	if not OS.has_feature("mobile"):
		b.mouse_entered.connect(func():
			if b.disabled or b.button_pressed:
				return
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2.ONE * 1.025, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_sweep_sheen(b)
		)
		b.mouse_exited.connect(func():
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		)
	b.button_down.connect(func():
		if b.disabled:
			return
		UI.haptic(6)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(strength, strength), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_sweep_sheen(b)
	)
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if b.has_meta("icon_rect"):
			var ic: TextureRect = b.get_meta("icon_rect")
			if ic != null and is_instance_valid(ic):
				ic.pivot_offset = ic.size * 0.5
				var itw := ic.create_tween()
				itw.tween_property(ic, "scale", Vector2(1.14, 1.14), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				itw.tween_property(ic, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)

func button(text: String, icon_id: String = "", color: Color = CORAL, btn_size: Vector2 = Vector2(860, 148), font_size: int = 48, icon_px: int = 72, text_color: Color = INK) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = btn_size
	b.size = btn_size
	b.pivot_offset = btn_size * 0.5
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font(font_size, 600, "Display"))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_constant_override("h_separation", 16)
	b.add_theme_constant_override("outline_size", 0)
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
	icon.position = Vector2((diameter - isz) * 0.5, (diameter - isz) * 0.5 - diameter * 0.025)
	icon.pivot_offset = icon.size * 0.5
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

# ---------------------------------------------------------------- animation helpers
func pop_in(ctrl: Control, delay: float = 0.0, from_scale: float = 0.92, dur: float = 0.42) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	# Keep entrances snappy: every element settles inside ~0.42s so screens never feel sluggish.
	var d := clampf(delay, 0.0, 0.12)
	var du := clampf(dur, 0.12, 0.30)
	var target_a := ctrl.modulate.a
	if target_a <= 0.001:
		target_a = 1.0
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(from_scale, from_scale)
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween()
	if d > 0.0:
		tw.tween_interval(d)
	tw.set_parallel(true)
	tw.tween_property(ctrl, "scale", Vector2.ONE, du).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", target_a, du * 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func fade_in(ctrl: Control, delay: float = 0.0, dur: float = 0.28) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	var d := clampf(delay, 0.0, 0.12)
	var du := clampf(dur, 0.1, 0.3)
	var target_a := ctrl.modulate.a
	if target_a <= 0.001:
		target_a = 1.0
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween()
	if d > 0.0:
		tw.tween_interval(d)
	tw.tween_property(ctrl, "modulate:a", target_a, du).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func bob(node: Control, amp: float = 8.0, period: float = 1.2, phase: float = 0.0) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	var base_y := node.position.y
	var tw := node.create_tween().set_loops()
	if phase > 0.0:
		tw.tween_interval(phase)
	tw.tween_property(node, "position:y", base_y - amp, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "position:y", base_y, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

func breathe(node: Control, lo: float = 1.0, hi: float = 1.04, period: float = 1.6) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	node.pivot_offset = node.size * 0.5
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "scale", Vector2(hi, hi), period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "scale", Vector2(lo, lo), period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

func wiggle(node: Control, amount: float = 0.04, period: float = 2.4) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	node.pivot_offset = node.size * 0.5
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "rotation", amount, period * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "rotation", -amount, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "rotation", 0.0, period * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

# ---------------------------------------------------------------- ambient backdrop
func attach_atmosphere(screen: Control, top: Color, bottom: Color, accent: Color = Color.TRANSPARENT, motif: String = "sparkles", intensity: float = 1.0) -> CozyBackdrop:
	var layer := CozyBackdrop.new()
	layer.name = "Atmosphere"
	layer.setup(top, bottom, accent, motif, intensity)
	layer.size = Vector2(W, H)
	layer.position = Vector2.ZERO
	layer.set_meta("safe_cover", true)
	layer.z_index = -1
	screen.add_child(layer)
	screen.move_child(layer, 0)
	return layer

# ---------------------------------------------------------------- static backdrop (used by _draw + overlays)
func gradient_tex(top: Color, bottom: Color, bands: int = 14) -> GradientTexture2D:
	var key := "%s:%s:%d" % [top.to_html(false), bottom.to_html(false), bands]
	if _grad_tex.has(key):
		return _grad_tex[key]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([lighten(top, 0.06), top.lerp(bottom, 0.42), bottom])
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
	if accent.a <= 0.0:
		accent = CORAL
	# warm sunlight glow top-left + accent bounce bottom-right
	draw_glow(canvas, Vector2(W * 0.14, 170), 620, Color(1.0, 0.98, 0.9, 0.30))
	draw_glow(canvas, Vector2(W * 0.94, 660), 500, alpha(accent, 0.22))
	draw_glow(canvas, Vector2(W * 0.08, H * 0.82), 560, alpha(lighten(bottom, 0.25), 0.35))
	# soft dot grid
	var dot_c := alpha(INK, 0.055)
	var gy := 36.0
	var row := 0
	while gy < H:
		var gx := 36.0 if row % 2 == 0 else 60.0
		while gx < W:
			canvas.draw_circle(Vector2(gx, gy), 2.2, dot_c)
			gx += 48.0
		gy += 48.0
		row += 1
	# corner sparkles (animated versions live in CozyBackdrop)
	for s in [[56, 92, 16, alpha(CREAM, 0.85)], [1022, 146, 13, alpha(GOLD, 0.85)], [72, H - 170, 12, alpha(alpha(MINT if accent != MINT else SKY, 1.0), 0.7)], [1010, H - 250, 15, alpha(CREAM, 0.75)]]:
		draw_sparkle(canvas, Vector2(float(s[0]), float(s[1])), float(s[2]), s[3])

func draw_sparkle(canvas: CanvasItem, pos: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var ang := rot + float(k) * PI / 4.0
		var rr := r if k % 2 == 0 else r * 0.34
		pts.append(pos + Vector2(cos(ang), sin(ang)) * rr)
	canvas.draw_colored_polygon(pts, col)

func draw_paw(canvas: CanvasItem, pos: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	# one main pad + four toe beans, rotated by rot
	var toes := [
		[Vector2(0, 0.16), 0.50, 0.42],
		[Vector2(-0.58, -0.28), 0.28, 0.36],
		[Vector2(-0.2, -0.72), 0.28, 0.38],
		[Vector2(0.22, -0.72), 0.28, 0.38],
		[Vector2(0.6, -0.26), 0.28, 0.36],
	]
	for t in toes:
		var p: Vector2 = (t[0] as Vector2).rotated(rot) * r
		canvas.draw_set_transform(pos + p, rot, Vector2(float(t[1]), float(t[2])))
		canvas.draw_circle(Vector2.ZERO, r * 0.5, col)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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
