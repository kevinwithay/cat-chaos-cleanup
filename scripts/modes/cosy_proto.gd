extends Control
class_name CosyProto
## VISUAL-POLISH PROTOTYPE — Level 53 (tidy_c06_03, "Wardrobe Big Tidy") only, behind --proto-cosy.
## Placeholder-drawn cosy decor, basket-style zone cards, chunky item transform, mascot reactions
## and the completion celebration. Presentation only: no level data, timers, stars, moves or art files.
##
## Gating: wanted(level) is true only when the level id is TARGET_LEVEL *and* the launch args
## contain --proto-cosy. Every hook in tidy_sort.gd / tidy_zone_card.gd is a no-op otherwise.

const TARGET_LEVEL := "tidy_c06_03"
const CHUNK := 1.12

const WICKER_DARK := Color("#B26F3C")
const WICKER_MID := Color("#D8975A")
const WICKER_LIGHT := Color("#F2BE7E")
const WOOD_DARK := Color("#8A4A22")
const WOOD_MID := Color("#B36B35")
const HONEY := Color("#FFC65C")
const WARM_WASH := Color("#FF9C4A")
const CUSHION_PINK := Color("#FF9A8A")
const CUSHION_MINT := Color("#8FE0C2")
const CUSHION_SKY := Color("#8FC9F5")
## Time between the last item landing and the win screen; the level clock is already stopped.
const FINISH_HOLD := 1.4
const STREAK_MS := 2600
const CHEERS := {3: "Nice!", 5: "Purrfect!", 8: "Tidy storm!", 12: "Unstoppable!"}
## Set from the hidden playtest menu so the look can be tried on a phone.
static var forced := false
const BOARD_RECT := Rect2(36, 262, 1008, 780)

var mode = null
var _cats: Dictionary = {}
var _home_pos: Dictionary = {}
var _streak := 0
var _last_ms := -100000
var _celebrated := false
var _celebration: CosyCelebration = null
var _cheered := {}  # baskets already cheered; items landing together must not cheer twice

static func wanted(level: Dictionary) -> bool:
	if str(level.get("id", "")) != TARGET_LEVEL:
		return false
	if forced:
		return true
	for a in OS.get_cmdline_user_args():
		if a == "--proto-cosy":
			return true
	return false

func _ready() -> void:
	name = "CosyProto"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	_build_mascots()
	queue_redraw()

# ---------------------------------------------------------------- mascots (existing approved cat PNGs)
func _build_mascots() -> void:
	if mode == null:
		return
	# sized to stay fully on screen on a 9:16 phone (the mode root sits below any camera cutout)
	var specs := [
		["cat_kairi", Vector2(40, 1778), 132.0],
		["cat_flash", Vector2(758, 1790), 116.0],
		["cat_yoongi", Vector2(898, 1786), 122.0],
	]
	var i := 0
	for sp in specs:
		var cat := TextureRect.new()
		cat.texture = Assets.tex(str(sp[0]))
		cat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cat.position = sp[1]
		cat.size = Vector2(float(sp[2]), float(sp[2]))
		cat.z_index = 30
		mode.add_child(cat)
		_cats[str(sp[0])] = cat
		_home_pos[str(sp[0])] = sp[1]
		UI.pop_in(cat, 0.10 + float(i) * 0.06, 0.4, 0.32)
		i += 1

func _react(which: String, height: float, rot: float, dur: float = 0.34) -> void:
	var cat: TextureRect = _cats.get(which, null)
	if cat == null or not is_instance_valid(cat):
		return
	var base: Vector2 = _home_pos[which]
	if cat.has_meta("react_tw"):
		var old = cat.get_meta("react_tw")
		if old != null and old is Tween and old.is_valid():
			old.kill()
	cat.pivot_offset = cat.size * 0.5
	cat.scale = Vector2.ONE
	cat.rotation_degrees = 0.0
	cat.position = base
	var tw := cat.create_tween()
	tw.tween_interval(0.02)
	tw.set_parallel(true)
	tw.tween_property(cat, "position:y", base.y - height, dur * 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cat, "rotation_degrees", rot, dur * 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cat, "scale", Vector2(1.10, 0.94), dur * 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(cat, "position:y", base.y, dur * 0.58).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(cat, "rotation_degrees", 0.0, dur * 0.58).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cat, "scale", Vector2.ONE, dur * 0.58).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	cat.set_meta("react_tw", tw)

# ---------------------------------------------------------------- juice hooks (called from TidySort)
func on_placed(node: TextureRect, _zid: String, card: TidyZoneCard, placed_total: int, total: int) -> void:
	if node == null or not is_instance_valid(node):
		return
	# chunky pop on the landed item. Stored as place_tween so Undo can cancel it.
	var s := node.scale.x
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(s * 1.18, s * 1.18), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2(s, s), 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	node.set_meta("place_tween", tw)
	var g: Vector2 = mode.fx_pos(node.position + node.size * 0.5)
	var now := Time.get_ticks_msec()
	_streak = _streak + 1 if now - _last_ms <= STREAK_MS else 1
	_last_ms = now
	Audio.play("sparkle", 1.0 + minf(float(_streak), 10.0) * 0.05, -10.0)
	_react("cat_kairi", 20.0, 12.0 if placed_total % 2 == 0 else -12.0, 0.34)
	if placed_total >= total:
		if not _celebrated:
			_celebrated = true
			_celebrate()
	elif card.count >= card.expected and not _cheered.has(card):
		_cheered[card] = true
		_zone_done(card)
	elif CHEERS.has(_streak):
		UI.float_text(g + Vector2(0, -70), str(CHEERS[_streak]), UI.GOLD, 54)
		_react("cat_flash", 26.0, 16.0, 0.36)

## A finished basket is its own small win: gold shower, purr, sleepy nod from Yoongi.
func _zone_done(card: TidyZoneCard) -> void:
	var mid: Vector2 = mode.fx_pos(card.position + card.size * 0.5)
	for k in 5:
		UI.burst(mid + Vector2((float(k) - 2.0) * card.size.x * 0.2, 0), UI.GOLD, 5, "sparkle", 0.9)
	UI.float_text(mid + Vector2(0, -20), "%s tidy!" % card.zone_label, UI.CREAM, 52)
	Audio.play("star2", 1.0, -7.0)
	Audio.play_delayed("purr", 0.1, 1.0, -7.0)
	UI.haptic(20)
	_react("cat_yoongi", 14.0, 10.0, 0.42)

## Wrong basket: a curious head-tilt, never a telling-off.
func on_wrong() -> void:
	_streak = 0
	_react("cat_flash", 4.0, -20.0, 0.4)

func end_celebration() -> void:
	if is_instance_valid(_celebration):
		_celebration.hide()
		_celebration.queue_free()

func _celebrate() -> void:
	if mode == null or not is_instance_valid(mode):
		return
	_celebration = CosyCelebration.new()
	mode.add_child(_celebration)
	Audio.play("star3", 1.0, -5.0)
	Audio.play_delayed("purr", 0.16, 1.0, -5.0)
	_react("cat_kairi", 40.0, -10.0, 0.5)
	_react("cat_flash", 34.0, 18.0, 0.44)
	_react("cat_yoongi", 24.0, -12.0, 0.52)

# ---------------------------------------------------------------- drawn cosy room + mascot band
func _ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, ry / maxf(1.0, rx)))
	draw_circle(Vector2.ZERO, rx, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _yarn(center: Vector2, r: float, col: Color, tilt: float) -> void:
	draw_circle(center + Vector2(0, 5), r + 2.0, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22))
	draw_circle(center, r, col)
	draw_arc(center, r, 0.0, TAU, 28, UI.INK, 3.5, true)
	var dark := UI.darken(col, 0.22)
	draw_set_transform(center, tilt, Vector2(1.0, 0.52))
	draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 24, dark, 3.0, true)
	draw_set_transform(center, tilt + 0.9, Vector2(1.0, 0.52))
	draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 24, dark, 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(center + Vector2(-r * 0.3, -r * 0.34), r * 0.24, Color(1, 1, 1, 0.38))

func _draw() -> void:
	_draw_room_decor()
	_draw_mascot_band()

func _draw_room_decor() -> void:
	var br := BOARD_RECT
	# warm saturated-but-cosy wash + honey lamp glows over the room art (under the frame + items)
	draw_style_box(UI.flat_style(Color(WARM_WASH.r, WARM_WASH.g, WARM_WASH.b, 0.11), 24), br.grow(-6))
	UI.draw_glow(self, Vector2(184, 400), 580, Color(1.0, 0.84, 0.52, 0.26))
	UI.draw_glow(self, Vector2(920, 880), 500, Color(0.98, 0.56, 0.40, 0.20))
	draw_style_box(UI.flat_style(Color.TRANSPARENT, 24, 44, Color(0.34, 0.15, 0.14, 0.10)), br.grow(-6))

	# --- fairy-light garland across the top wall ---
	var anchors := [Vector2(64, 292), Vector2(300, 286), Vector2(540, 290), Vector2(780, 286), Vector2(1016, 292)]
	var bulb_cols := [UI.BUTTER, UI.CORAL, UI.MINT, UI.SKY, UI.ROSE, UI.GOLD]
	var bi := 0
	for a in anchors.size() - 1:
		var p0: Vector2 = anchors[a]
		var p1: Vector2 = anchors[a + 1]
		var pts := PackedVector2Array()
		var bulbs: Array[Vector2] = []
		for s in 11:
			var tt := float(s) / 10.0
			var pt := p0.lerp(p1, tt) + Vector2(0, sin(tt * PI) * 26.0)
			pts.append(pt)
			if s == 3 or s == 6 or s == 9:
				bulbs.append(pt + Vector2(0, 13))
		draw_polyline(pts, Color(0.42, 0.24, 0.16), 3.0, true)
		for bp in bulbs:
			var bc: Color = bulb_cols[bi % bulb_cols.size()]
			bi += 1
			UI.draw_glow(self, bp, 56, Color(bc.r, bc.g, bc.b, 0.45))
			draw_circle(bp, 11, bc)
			draw_arc(bp, 11, 0.0, TAU, 20, UI.INK, 3.0, true)
			draw_circle(bp + Vector2(-3, -4), 3.5, Color(1, 1, 1, 0.78))

	# --- chunky warm wooden frame ---
	draw_style_box(UI.flat_style(Color.TRANSPARENT, 30, 14, WOOD_DARK), br)
	draw_style_box(UI.flat_style(Color.TRANSPARENT, 26, 8, WOOD_MID), br.grow(-10))
	draw_style_box(UI.flat_style(Color.TRANSPARENT, 22, 3, Color(1.0, 0.86, 0.62, 0.55)), br.grow(-14))
	for cp in [br.position + Vector2(24, 24), br.position + Vector2(br.size.x - 24, 24), br.position + Vector2(24, br.size.y - 24), br.position + Vector2(br.size.x - 24, br.size.y - 24)]:
		draw_circle(cp, 9, HONEY)
		draw_arc(cp, 9, 0.0, TAU, 18, WOOD_DARK, 3.0, true)

func _draw_mascot_band() -> void:
	# cosy floor mat under the tray, where the three mascots live
	var mat := Rect2(22, 1812, 1036, 98)
	draw_style_box(UI.flat_style(Color("#F6B881"), 40, 5, UI.INK), mat)
	draw_style_box(UI.flat_style(Color("#FFD9A8"), 8), Rect2(mat.position.x + 30, mat.position.y + 14, mat.size.x - 60, 12))
	UI.draw_paw(self, Vector2(300, 1866), 17.0, UI.alpha(UI.CREAM, 0.6), -0.4)
	UI.draw_paw(self, Vector2(352, 1880), 14.0, UI.alpha(UI.CREAM, 0.5), 0.3)
	# cushions under each mascot
	for cu in [[106.0, CUSHION_PINK], [816.0, CUSHION_MINT], [959.0, CUSHION_SKY]]:
		_ellipse(Vector2(cu[0], 1892), 80.0, 20.0, UI.INK)
		_ellipse(Vector2(cu[0], 1890), 75.0, 16.0, cu[1])
	draw_style_box(UI.flat_style(Color("#FF7A8A"), 18, 4, UI.INK), Rect2(456, 1846, 132, 48))
	draw_style_box(UI.flat_style(Color("#FFE0B8"), 10), Rect2(468, 1853, 108, 13))
	_yarn(Vector2(656, 1870), 25.0, Color("#B79BFF"), 0.4)

# ---------------------------------------------------------------- basket-style zone card (placeholder skin)
static func _text_center(c: Control, f: Font, txt: String, fs: int, center: Vector2, col: Color) -> void:
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(f, Vector2(center.x - w * 0.5, center.y + float(fs) * 0.30), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

static func draw_basket(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	var zc: Color = c.zone_color
	var expected: int = maxi(1, int(c.expected))
	var count: int = int(c.count)
	var remaining: int = maxi(0, expected - count)
	var done: bool = remaining == 0
	var bump: float = float(c.bump)
	var ink := UI.INK
	var ink_a := Color(ink.r, ink.g, ink.b, 0.22)

	# chunky drop shadow + ink-outlined warm body
	c.draw_style_box(UI.flat_style(ink_a, 34), Rect2(8, 12, w, h))
	var body := zc.lerp(Color("#FFF0CF"), 0.56)
	c.draw_style_box(UI.flat_style(body, 30, 6, ink), Rect2(0, 0, w, h))

	# little wicker "ears" on the header sides
	c.draw_style_box(UI.flat_style(WICKER_MID, 12, 4, ink), Rect2(2, 34, 26, 46))
	c.draw_style_box(UI.flat_style(WICKER_MID, 12, 4, ink), Rect2(w - 28, 34, 26, 46))

	# ---- basket header: woven rim ----
	var band := Rect2(12, 12, w - 24, 84)
	c.draw_style_box(UI.flat_style(WICKER_DARK, 24), band)
	for r in 4:
		var ry := band.position.y + 8.0 + float(r) * 17.0
		var rx := band.position.x + 8.0 + (7.0 if r % 2 == 1 else 0.0)
		var rw := band.size.x - 16.0 - (14.0 if r % 2 == 1 else 0.0)
		c.draw_style_box(UI.flat_style(WICKER_LIGHT if r % 2 == 0 else WICKER_MID, 8), Rect2(rx, ry, rw, 14))
	# weave ticks on the rim rows (sparse placeholder pattern; final art bakes these)
	for ti in int((w - 60.0) / 68.0):
		var tx := 36.0 + float(ti) * 68.0
		c.draw_style_box(UI.flat_style(WICKER_MID, 4), Rect2(tx, band.position.y + 8.0, 10, 14))
		c.draw_style_box(UI.flat_style(WICKER_LIGHT, 4), Rect2(tx + 26.0, band.position.y + 25.0, 10, 14))
	# rim glint
	c.draw_style_box(UI.flat_style(Color(1, 1, 1, 0.38), 6), Rect2(band.position.x + 16.0, band.position.y + 2.0, band.size.x - 32.0, 8))

	# ---- count pill (right) ----
	var pill_w := clampf(w * 0.30, 126.0, 158.0)
	var pill_x := w - 24.0 - pill_w
	var pill_center := Vector2(pill_x + pill_w * 0.5, 54.0)
	var sc := 1.0 + 0.18 * bump
	c.draw_set_transform(pill_center, 0.0, Vector2(sc, sc))
	var pr := Rect2(-pill_w * 0.5, -30.0, pill_w, 60.0)
	c.draw_style_box(UI.flat_style(Color(ink.r, ink.g, ink.b, 0.28), 30), Rect2(pr.position.x, pr.position.y + 5.0, pr.size.x, pr.size.y))
	var pill_fill: Color = UI.MINT if done else zc.lerp(UI.BUTTER, 0.16)
	c.draw_style_box(UI.flat_style(pill_fill, 30, 4, ink), pr)
	c.draw_style_box(UI.flat_style(Color(1, 1, 1, 0.42), 12), Rect2(pr.position.x + 14.0, pr.position.y + 7.0, pr.size.x - 28.0, 12))
	var pill_txt := "Done" if done else "%d left" % remaining
	var pfs := 32
	var pf := UI.font(pfs, 600, "Display")
	var room_w := pill_w - (44.0 if done else 22.0)
	while pfs > 22 and pf.get_string_size(pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs).x > room_w:
		pfs -= 2
		pf = UI.font(pfs, 600, "Display")
	if done:
		var tw := pf.get_string_size(pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs).x
		var start_x := -(tw + 26.0) * 0.5
		# drawn tick mark
		c.draw_polyline(PackedVector2Array([Vector2(start_x, 1.0), Vector2(start_x + 10.0, 11.0), Vector2(start_x + 27.0, -10.0)]), ink, 5.0, true)
		_text_center(c, pf, pill_txt, pfs, Vector2(13.0, 0.0), ink)
	else:
		_text_center(c, pf, pill_txt, pfs, Vector2(0.0, 0.0), ink)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ---- zone label tag (left) ----
	var tag_x := 30.0
	var tag_w := pill_x - 12.0 - tag_x
	var tag := Rect2(tag_x, 32.0, tag_w, 48.0)
	c.draw_style_box(UI.flat_style(Color(ink.r, ink.g, ink.b, 0.24), 24), Rect2(tag.position.x, tag.position.y + 4.0, tag.size.x, tag.size.y))
	c.draw_style_box(UI.flat_style(UI.CREAM, 24, 4, ink), tag)
	c.draw_style_box(UI.flat_style(Color(1, 1, 1, 0.55), 10), Rect2(tag.position.x + 12.0, tag.position.y + 6.0, tag.size.x - 24.0, 9.0))
	var label: String = str(c.zone_label)
	var lfs := 34
	var lf := UI.font(lfs, 600, "Display")
	while lfs > 22 and lf.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x > tag_w - 30.0:
		lfs -= 2
		lf = UI.font(lfs, 600, "Display")
	_text_center(c, lf, label, lfs, Vector2(tag.position.x + tag_w * 0.5, tag.position.y + 27.0), ink)

	# ---- slim progress track under the rim ----
	var track := Rect2(30, 102, w - 60, 10)
	c.draw_style_box(UI.flat_style(Color(ink.r, ink.g, ink.b, 0.14), 5), track)
	var pw := (w - 60.0) * (float(count) / float(expected))
	if pw > 2.0:
		c.draw_style_box(UI.flat_style(zc.lerp(ink, 0.12), 5), Rect2(track.position.x, track.position.y, maxf(16.0, pw), 10))

	# ---- woven strip along the bottom edge ----
	for row in 2:
		var yy := h - 34.0 + float(row) * 14.0
		var xx := 34.0 + (10.0 if row % 2 == 1 else 0.0)
		while xx < w - 72.0:
			c.draw_style_box(UI.flat_style(WICKER_MID if row == 0 else WICKER_LIGHT, 6), Rect2(xx, yy, 38, 10))
			xx += 56.0

	# ---- rounded basket pockets for the slots ----
	var s: float = float(c.slot_size) * 0.9
	var k := 0
	for ctr in c.slot_centers:
		var outer := Rect2(ctr.x - s * 0.5, ctr.y - s * 0.5, s, s)
		c.draw_style_box(UI.flat_style(ink_a, 24), Rect2(outer.position.x, outer.position.y + 5.0, s, s))
		if k < count:
			c.draw_style_box(UI.flat_style(zc.lerp(Color("#FFF6E0"), 0.32), 22, 4, zc.lerp(ink, 0.28)), outer)
		else:
			c.draw_style_box(UI.flat_style(Color("#FFF8E4"), 22, 4, Color(zc.r, zc.g, zc.b, 0.85)), outer)
			UI.draw_sparkle(c, ctr, s * 0.17, Color(zc.r, zc.g, zc.b, 0.55))
		c.draw_style_box(UI.flat_style(Color(1, 1, 1, 0.5), 10), Rect2(outer.position.x + 12.0, outer.position.y + 8.0, s - 24.0, 8))
		k += 1
