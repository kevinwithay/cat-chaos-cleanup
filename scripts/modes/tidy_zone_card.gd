class_name TidyZoneCard
extends Control
## Pixel bin card used by Tidy Sort: header, count chip and dotted item slots.

var zone_id := ""
var zone_label := ""
var zone_color := Color("#FFD45C")
var expected := 0
var count := 0
var slot_size := 110.0
var slot_centers: Array[Vector2] = []
var highlight := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func set_count(n: int) -> void:
	count = n
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var fill := zone_color.lerp(UI.VANILLA, 0.55)
	draw_style_box(UI.panel_style(fill, "normal"), Rect2(0, 0, w, h))
	# slots
	for c in slot_centers:
		var s: float = slot_size * 0.9
		var r := Rect2(c.x - s * 0.5, c.y - s * 0.5, s, s)
		draw_rect(r, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.25))
		var ri := r.grow(-5.0)
		draw_rect(ri, fill.lerp(UI.VANILLA, 0.5))
		draw_rect(Rect2(ri.position, Vector2(ri.size.x, 5)), UI.lighten(fill, 0.5))
		# small corner pixels
		for corner in [ri.position, ri.position + Vector2(ri.size.x - 8, 0), ri.position + Vector2(0, ri.size.y - 8), ri.position + ri.size - Vector2(8, 8)]:
			draw_rect(Rect2(corner, Vector2(8, 8)), fill.lerp(UI.INK, 0.25))
	# header label (shrinks to fit beside the count chip)
	var label_x := 16.0
	var label_w := w - 112.0
	var fs := 38
	var f := UI.font(fs, 700, "Pixel")
	while fs > 24 and f.get_string_size(zone_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > label_w:
		fs -= 2
		f = UI.font(fs, 700, "Pixel")
	var tw := f.get_string_size(zone_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(label_x + (label_w - tw) * 0.5 + 2, 54), zone_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
	# count chip
	var chip := Rect2(w - 96, 20, 78, 42)
	draw_rect(chip, UI.INK)
	draw_rect(chip.grow(-5.0), zone_color)
	draw_rect(Rect2(chip.position + Vector2(5, 5), Vector2(chip.size.x - 10, 4)), UI.lighten(zone_color, 0.4))
	var cf := UI.font(26, 700, "Pixel")
	var ctxt := "%d/%d" % [count, expected]
	var cw := cf.get_string_size(ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(cf, Vector2(chip.position.x + (chip.size.x - cw) * 0.5, chip.position.y + 31), ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.INK)
	# little progress pixels under the label
	var px := label_x
	var ptw := label_w
	var pw := int(ptw * (float(count) / float(max(1, expected))))
	if pw > 0:
		draw_rect(Rect2(px, 72, pw, 6), zone_color.lerp(UI.TEAL, 0.25))
		draw_rect(Rect2(px, 72, pw, 2), UI.lighten(zone_color, 0.5))
