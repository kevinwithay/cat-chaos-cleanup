extends Control
## House map: Daily Tidy card + scrollable story chapters (10 chapters x 10 level nodes, 100 levels).

signal back_requested
signal start_level_requested(level_id: String)
signal start_daily_requested
signal story_requested

const TOP := Color("#FFE3BD")
const BOTTOM := Color("#B79BFF")
const CARD_H := 660.0
const CARD_GAP := 22.0
const NODE_SCALE := 0.8

var _scroll: ScrollContainer
var _scroll_target := 0

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UI.attach_atmosphere(self, TOP, BOTTOM, UI.CORAL, "sparkles", 1.0)
	_build_header()
	_build_daily_card()
	_build_list()
	UI.fit_safe(self)
	UI.fade_in(_scroll, 0.08, 0.35)

func _build_header() -> void:
	var back := UI.icon_button("ui_back", UI.PEACH, 112, 0.56)
	back.position = Vector2(32, 46)
	back.pressed.connect(func(): back_requested.emit())
	add_child(back)
	var title := UI.label("Nora's Cozy House", 46, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	title.position = Vector2(160, 42)
	title.size = Vector2(540, 60)
	title.clip_text = true
	add_child(title)
	var sub := UI.label("100 puzzles  ·  10 story beats", 26, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub.position = Vector2(162, 104)
	sub.size = Vector2(520, 40)
	sub.modulate = Color(1, 1, 1, 0.72)
	add_child(sub)
	var story_btn := UI.icon_button("ui_story", UI.BUTTER, 104, 0.62)
	story_btn.position = Vector2(710, 50)
	story_btn.pressed.connect(func(): story_requested.emit())
	add_child(story_btn)
	var pill := UI.card(UI.CREAM)
	pill.position = Vector2(828, 46)
	pill.size = Vector2(216, 112)
	add_child(pill)
	var star := UI.icon_rect("ui_star", 58)
	star.position = Vector2(838, 70)
	star.size = Vector2(58, 58)
	star.z_index = 2
	add_child(star)
	var lbl := UI.label("%d/%d" % [Game.total_stars(), Game.max_stars()], 34, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	lbl.position = Vector2(898, 58)
	lbl.size = Vector2(142, 44)
	lbl.z_index = 2
	add_child(lbl)
	var sub2 := UI.label("stars", 23, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub2.position = Vector2(900, 102)
	sub2.size = Vector2(120, 32)
	sub2.z_index = 2
	add_child(sub2)

func _build_daily_card() -> void:
	var done := Game.daily_done_today()
	var streak := int(Game.daily.get("streak", 0))
	var best := int(Game.daily.get("best_streak", 0))
	var challenge := Game.get_daily_challenge()
	var count := 9
	if not challenge.is_empty():
		count = (challenge["config"]["items"] as Array).size()
	var fill := Color("#CFF3DF") if done else Color("#FFEBA8")
	var card := UI.card(fill)
	card.position = Vector2(36, 170)
	card.size = Vector2(1008, 162)
	add_child(card)
	# soft accent disc behind the paw
	var disc := Panel.new()
	disc.position = Vector2(58, 198)
	disc.size = Vector2(102, 102)
	disc.add_theme_stylebox_override("panel", UI.flat_style(Color("#FFF8E8"), 32))
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.z_index = 1
	add_child(disc)
	var icon := UI.icon_rect("ui_paw", 76)
	icon.position = Vector2(71, 211)
	icon.size = Vector2(76, 76)
	icon.z_index = 2
	add_child(icon)
	var title := UI.label("Daily Tidy Challenge", 40, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	title.position = Vector2(180, 184)
	title.size = Vector2(640, 52)
	title.z_index = 2
	add_child(title)
	var sub_txt := ""
	if done:
		sub_txt = "Done today!  ·  %d-day streak  ·  best %d" % [streak, best]
	elif streak > 0:
		sub_txt = "%d things · 50s clock · %d-day streak" % [count, streak]
	else:
		sub_txt = "%d things · 50s clock · finish it to start a streak" % count
	var sub := UI.label(sub_txt, 25, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub.position = Vector2(182, 242)
	sub.size = Vector2(660, 40)
	sub.modulate = Color(1, 1, 1, 0.78)
	sub.z_index = 2
	add_child(sub)
	var btn := UI.button("Replay" if done else "Play", "", UI.MINT if done else UI.CORAL, Vector2(172, 96), 38)
	btn.position = Vector2(842, 203)
	btn.z_index = 3
	btn.pressed.connect(func(): start_daily_requested.emit())
	add_child(btn)
	UI.pop_in(card, 0.06, 0.96, 0.4)
	UI.pop_in(btn, 0.14, 0.86, 0.4)
	UI.fade_in(title, 0.12, 0.3)
	UI.fade_in(sub, 0.16, 0.3)

func _build_list() -> void:
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0, 356)
	_scroll.size = Vector2(UI.W, maxf(1080.0, float(UI.H) - 356.0 - UI.safe_top - UI.safe_bottom))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = false
	add_child(_scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(UI.W, 0)
	list.add_theme_constant_override("separation", int(CARD_GAP))
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(list)
	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(UI.W, 6)
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(top_spacer)

	var current_id := Game.current_level_id()
	var current_chapter := 0
	var ci_run := 0
	for ci in Game.chapters.size():
		var ch: Dictionary = Game.chapters[ci]
		var ids := Game.chapter_level_ids(str(ch["id"]))
		for lid in ids:
			if lid == current_id:
				current_chapter = ci
		var ccard := _build_chapter_card(ch, ids)
		list.add_child(ccard)
		UI.pop_in(ccard, 0.08 + float(ci_run) * 0.035, 0.95, 0.4)
		ci_run += 1
	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(UI.W, 150)
	bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(bottom_spacer)
	_scroll_target = int(max(0.0, float(current_chapter) * (CARD_H + CARD_GAP) - 10.0))
	call_deferred("_apply_scroll")

func _apply_scroll() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = _scroll_target

func _build_chapter_card(ch: Dictionary, ids: Array) -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(UI.W, CARD_H)
	card.size = Vector2(UI.W, CARD_H)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var x0 := 34.0
	var w := 1012.0
	var bg := Color(str(ch.get("bg", "#FFF1CF")))
	var base := Color(str(ch.get("color", "#FFD45C")))
	var accent := Color(str(ch.get("accent", "#D98A2B")))
	var theme: Dictionary = {}
	var st_ch := Game.get_story_chapter(int(ch.get("index", 1)))
	if not st_ch.is_empty():
		theme = st_ch.get("theme", {})
	if not theme.is_empty():
		var tint_s := str(theme.get("tint", ""))
		if tint_s != "":
			bg = Color(tint_s)
		var acc_s := str(theme.get("accent", ""))
		if acc_s != "":
			base = Color(acc_s)
		var deep_s := str(theme.get("deep", ""))
		if deep_s != "":
			accent = Color(deep_s)
	var panel := UI.card(bg)
	panel.position = Vector2(x0, 0)
	panel.size = Vector2(w, CARD_H)
	card.add_child(panel)
	# header accent ribbon behind the icon
	var icon_bg := Panel.new()
	icon_bg.position = Vector2(x0 + 22, 16)
	icon_bg.size = Vector2(78, 78)
	icon_bg.add_theme_stylebox_override("panel", UI.flat_style(UI.lighten(base, 0.38), 24, 0, Color.TRANSPARENT, 5, UI.alpha(accent, 0.22), Vector2(0, 3)))
	icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_bg.z_index = 1
	card.add_child(icon_bg)

	# snake path: row 1 left->right, row 2 right->left, so the dotted trail never jumps across the card
	var pts: Array[Vector2] = []
	for i in 10:
		var x := (i * 180 + 120) if i < 5 else ((9 - i) * 180 + 120)
		pts.append(Vector2(x0 + x, 270.0 if i < 5 else 492.0))
	var painter := _PathPainter.new()
	painter.position = Vector2.ZERO
	painter.size = Vector2(UI.W, CARD_H)
	painter.points = pts
	painter.skip_from = 4
	painter.tint = UI.alpha(accent, 0.42)
	painter.z_index = 0
	painter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(painter)

	# chapter header
	var icon := UI.icon_rect(str(ch.get("icon", "ui_mode_tidy")), 60)
	icon.position = Vector2(x0 + 31, 25)
	icon.size = Vector2(60, 60)
	icon.z_index = 2
	card.add_child(icon)
	var ch_num := UI.label("BEAT %d" % int(ch.get("index", 1)), 21, accent, 800, "Caps", HORIZONTAL_ALIGNMENT_LEFT, false)
	ch_num.position = Vector2(x0 + 116, 10)
	ch_num.size = Vector2(260, 28)
	ch_num.z_index = 1
	card.add_child(ch_num)
	var name_lbl := UI.label(str(ch["name"]), 40, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	name_lbl.position = Vector2(x0 + 114, 34)
	name_lbl.size = Vector2(690, 50)
	name_lbl.clip_text = true
	name_lbl.z_index = 1
	card.add_child(name_lbl)
	var sub_lbl := UI.label(str(ch.get("subtitle", "")), 24, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub_lbl.position = Vector2(x0 + 116, 84)
	sub_lbl.size = Vector2(700, 34)
	sub_lbl.modulate = Color(1, 1, 1, 0.7)
	sub_lbl.clip_text = true
	sub_lbl.z_index = 1
	card.add_child(sub_lbl)
	var ch_stars := 0
	for lid in ids:
		ch_stars += Game.stars_for(str(lid))
	var tally := UI.label("%d / %d ★" % [ch_stars, ids.size() * 3], 28, accent, 600, "Display", HORIZONTAL_ALIGNMENT_RIGHT, false)
	tally.position = Vector2(x0 + w - 250, 14)
	tally.size = Vector2(220, 40)
	tally.z_index = 1
	card.add_child(tally)
	# slim chapter progress bar
	var bar := _BarPainter.new()
	bar.position = Vector2(x0 + 116, 127)
	bar.size = Vector2(w - 170, 10)
	bar.ratio = float(ch_stars) / float(max(1, ids.size() * 3))
	bar.fill = UI.alpha(accent, 0.75)
	bar.track = UI.alpha(UI.INK, 0.09)
	bar.z_index = 1
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bar)

	var current_id := Game.current_level_id()
	for i in mini(10, ids.size()):
		var lid := str(ids[i])
		var lv := Game.get_level(lid)
		var unlocked := Game.is_unlocked(lid)
		var done := Game.is_completed(lid)
		var node := LevelNode.new()
		node.level_id = lid
		node.level_title = str(lv.get("title", ""))
		node.number = Game.level_number(lid)
		node.mode_icon = _mode_icon(str(lv.get("mode", "tidy")))
		node.color = base
		node.stars = Game.stars_for(lid)
		node.state = "locked" if not unlocked else ("done" if done else "current")
		node.scale = Vector2(NODE_SCALE, NODE_SCALE)
		node.position = Vector2(pts[i].x - 95.0, pts[i].y - 95.0)
		node.z_index = 3
		card.add_child(node)
		node.node_pressed.connect(_on_node_pressed)
		var t_lbl := UI.label(_node_title(str(lv.get("title", ""))), 21, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_CENTER, true)
		t_lbl.add_theme_constant_override("line_spacing", -4)
		t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		t_lbl.position = Vector2(pts[i].x - 86.0, pts[i].y + 80.0)
		t_lbl.size = Vector2(172, 60)
		t_lbl.z_index = 4
		if str(lv.get("title", "")) == "":
			t_lbl.text = ""
		card.add_child(t_lbl)
	return card

## Two-line titles break at a space, never at a hyphen ("Kitchen / Warm-up").
func _node_title(t: String) -> String:
	if not t.contains("-") or UI.font(21, 700, "Body").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x <= 166.0:
		return t
	var cut := t.rfind(" ")
	return t if cut < 0 else t.substr(0, cut) + "\n" + t.substr(cut + 1)

func _mode_icon(mode: String) -> String:
	match mode:
		"sand": return "ui_mode_sand"
		"shelf": return "ui_mode_shelf"
		"clean": return "ui_mode_clean"
		"merge": return "ui_mode_merge"
		_: return "ui_mode_tidy"

func _on_node_pressed(node: LevelNode) -> void:
	var id := node.level_id
	if Game.is_unlocked(id):
		Audio.play("tap", 1.05, -4.0)
		start_level_requested.emit(id)
	else:
		Audio.play("wrong", 1.0, -7.0)
		UI.haptic(12)
		UI.toast("Tidy the room before this one!", "ui_lock")
		var base := node.position
		var tw := node.create_tween()
		tw.tween_property(node, "position", base + Vector2(-8, 0), 0.05)
		tw.tween_property(node, "position", base + Vector2(8, 0), 0.06)
		tw.tween_property(node, "position", base, 0.06)

class _PathPainter extends Control:
	var points: Array[Vector2] = []
	var skip_from := -1
	var tint: Color = Color(0.6, 0.5, 0.7, 0.4)
	func _draw() -> void:
		for i in range(points.size() - 1):
			if i == skip_from:
				continue
			var a: Vector2 = points[i]
			var b: Vector2 = points[i + 1]
			var dir := (b - a).normalized()
			var perp := Vector2(-dir.y, dir.x) * 5.0
			var steps := 8
			for s in range(1, steps):
				var q := a.lerp(b, float(s) / float(steps)) + perp * sin(float(s) / float(steps) * PI)
				draw_circle(q, 5.5, UI.alpha(tint, tint.a))
				draw_circle(q, 2.2, Color(1, 1, 1, 0.55))

class _BarPainter extends Control:
	var ratio := 0.0
	var fill: Color = Color(0.7, 0.5, 0.2, 0.7)
	var track: Color = Color(0, 0, 0, 0.08)
	func _draw() -> void:
		draw_style_box(UI.flat_style(track, int(size.y * 0.5)), Rect2(Vector2.ZERO, size))
		var fw: float = maxf(0.0, size.x * clampf(ratio, 0.0, 1.0))
		if fw > 1.0:
			draw_style_box(UI.flat_style(fill, int(size.y * 0.5)), Rect2(0, 0, maxf(float(size.y), fw), size.y))
			draw_style_box(UI.flat_style(Color(1, 1, 1, 0.32), max(2, int(size.y * 0.25))), Rect2(4, 2, maxf(0.0, maxf(float(size.y), fw) - 8.0), maxf(2.0, size.y * 0.25)))
