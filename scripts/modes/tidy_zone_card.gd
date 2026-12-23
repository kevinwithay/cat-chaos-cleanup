class_name TidyZoneCard
extends Control
## Soft rounded bin card used by Tidy Sort: header, count pill and rounded item slots.

var zone_id := ""
var zone_label := ""
var zone_color := Color("#FFD45C")
var expected := 0
var count := 0
var slot_size := 110.0
var slot_centers: Array[Vector2] = []
var hover := false
# VISUAL-POLISH PROTOTYPE (Level 53 only): basket skin + count pop, enabled by CosyProto.
var proto := false
var bump := 0.0
var _bump_tw: Tween = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func set_hover(on: bool) -> void:
	if hover == on:
		return
	hover = on
	queue_redraw()

## Gold rim + glow while an item is held over this home.
func _draw_hover() -> void:
	if hover:
		draw_style_box(UI.flat_style(UI.alpha(UI.GOLD, 0.14), 30, 9, UI.GOLD, 16, UI.alpha(UI.GOLD, 0.5)), Rect2(Vector2.ZERO, size).grow(-1))

func set_count(n: int) -> void:
	if proto and n != count:
		bump = 1.0
		if _bump_tw != null and _bump_tw.is_valid():
			_bump_tw.kill()
		_bump_tw = create_tween()
		_bump_tw.tween_method(_set_bump, 1.0, 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	count = n
	queue_redraw()

func _set_bump(v: float) -> void:
	bump = v
	queue_redraw()

func _draw() -> void:
	if proto:
		CosyProto.draw_basket(self)
		_draw_hover()
		return
	var w := size.x
	var h := size.y
	var fill := zone_color.lerp(UI.VANILLA, 0.62)
	draw_style_box(UI.panel_style(fill, "normal", "card"), Rect2(0, 0, w, h))
	# rounded item slots
	for c in slot_centers:
		var s: float = slot_size * 0.9
		var r := Rect2(c.x - s * 0.5, c.y - s * 0.5, s, s)
		draw_style_box(UI.flat_style(UI.alpha(UI.INK, 0.10), 22), r)
		var ri := r.grow(-5.0)
		draw_style_box(UI.flat_style(fill.lerp(Color.WHITE, 0.55), 18, 2, UI.alpha(UI.darken(zone_color, 0.12), 0.35)), ri)
		draw_style_box(UI.flat_style(Color(1, 1, 1, 0.55), 12), Rect2(ri.position.x + 10.0, ri.position.y + 8.0, ri.size.x - 20.0, 12.0))
	# header label (shrinks to fit beside the count chip)
	var accent_bar := UI.flat_style(zone_color, 6)
	draw_style_box(accent_bar, Rect2(20, 22, 8, 34))
	var label_x := 36.0
	var label_w := w - 154.0
	var fs := 38
	var f := UI.font(fs, 600, "Display")
	while fs > 24 and f.get_string_size(zone_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > label_w:
		fs -= 2
		f = UI.font(fs, 600, "Display")
	var tw := f.get_string_size(zone_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(label_x + (label_w - tw) * 0.5 + 1, 50), zone_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
	# count chip
	var chip := Rect2(w - 104, 17, 82, 44)
	draw_style_box(UI.flat_style(UI.INK, 22), chip)
	draw_style_box(UI.flat_style(zone_color, 19), chip.grow(-3.5))
	draw_style_box(UI.flat_style(Color(1, 1, 1, 0.32), 13), Rect2(chip.position.x + 12, chip.position.y + 7, chip.size.x - 24, 12))
	var cf := UI.font(26, 600, "Display")
	var ctxt := "%d/%d" % [count, expected]
	var cw := cf.get_string_size(ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(cf, Vector2(chip.position.x + (chip.size.x - cw) * 0.5, chip.position.y + 31), ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.INK)
	# slim progress track under the header
	draw_style_box(UI.flat_style(UI.alpha(UI.INK, 0.10), 4), Rect2(label_x, 68, label_w, 8))
	var pw := label_w * (float(count) / float(max(1, expected)))
	if pw > 2.0:
		draw_style_box(UI.flat_style(UI.darken(zone_color, 0.16), 4), Rect2(label_x, 68, maxf(8.0, pw), 8))
	_draw_hover()
