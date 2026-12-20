extends Control
## Level map: Daily Tidy card + scrollable house path of 7 pixel room cards (21 levels).

signal back_requested
signal start_level_requested(level_id: String)
signal start_daily_requested

const TOP := Color("#FFE3BD")
const BOTTOM := Color("#B79BFF")
const CARD_H := 560.0
const CARD_GAP := 22.0

var _scroll: ScrollContainer
var _scroll_target := 0

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
	_build_header()
	_build_daily_card()
	_build_list()

func _draw() -> void:
	UI.draw_pixel_backdrop(self, TOP, BOTTOM, UI.CORAL)
	for s in [[34, 68, 14, UI.CREAM], [1032, 86, 12, UI.GOLD]]:
		draw_rect(Rect2(float(s[0]), float(s[1]), float(s[2]), float(s[2])), s[3])

func _build_header() -> void:
	var back := UI.icon_button("ui_back", UI.PEACH, 112, 0.56)
	back.position = Vector2(32, 46)
	back.pressed.connect(func(): back_requested.emit())
	add_child(back)
	var title := UI.label("Nora's Cozy House", 46, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	title.position = Vector2(164, 42)
	title.size = Vector2(640, 62)
	title.clip_text = true
	add_child(title)
	var sub := UI.label("Tidy one room at a time", 28, UI.INK, 600, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub.position = Vector2(166, 102)
	sub.size = Vector2(600, 40)
	sub.modulate = Color(1, 1, 1, 0.8)
	add_child(sub)
	var pill := UI.card(UI.CREAM)
	pill.position = Vector2(824, 46)
	pill.size = Vector2(220, 106)
	add_child(pill)
	var star := UI.icon_rect("ui_star", 62)
	star.position = Vector2(838, 68)
	star.size = Vector2(62, 62)
	star.z_index = 2
	add_child(star)
	var lbl := UI.label("%d/%d" % [Game.total_stars(), Game.max_stars()], 38, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	lbl.position = Vector2(906, 56)
	lbl.size = Vector2(128, 48)
	lbl.z_index = 2
	add_child(lbl)
	var sub2 := UI.label("stars", 24, UI.DUSTY, 600, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub2.position = Vector2(908, 102)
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
	var fill := Color("#D6F6E3") if done else Color("#FFF0B8")
	var sh := ColorRect.new()
	sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22)
	sh.position = Vector2(46, 180)
	sh.size = Vector2(1008, 158)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	var card := UI.card(fill)
	card.position = Vector2(36, 170)
	card.size = Vector2(1008, 158)
	card.z_index = 1
	add_child(card)
	var icon := UI.icon_rect("ui_paw", 86)
	icon.position = Vector2(62, 204)
	icon.size = Vector2(86, 86)
	icon.z_index = 2
	add_child(icon)
	var title := UI.label("Daily Tidy Challenge", 38, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	title.position = Vector2(170, 186)
	title.size = Vector2(640, 52)
	title.z_index = 2
	add_child(title)
	var sub_txt := ""
	if done:
		sub_txt = "Done today!  ·  %d-day streak  ·  best %d" % [streak, best]
	elif streak > 0:
		sub_txt = "%d things  ·  %d-day streak  ·  best %d" % [count, streak, best]
	else:
		sub_txt = "%d things  ·  Finish it to start a streak" % count
	var sub := UI.label(sub_txt, 27, UI.INK, 600, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub.position = Vector2(172, 242)
	sub.size = Vector2(660, 40)
	sub.modulate = Color(1, 1, 1, 0.84)
	sub.z_index = 2
	add_child(sub)
	var btn := UI.button("Replay" if done else "Play", "", UI.MINT if done else UI.CORAL, Vector2(172, 92), 36)
	btn.position = Vector2(842, 203)
	btn.z_index = 3
	btn.pressed.connect(func(): start_daily_requested.emit())
	add_child(btn)

func _build_list() -> void:
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0, 348)
	_scroll.size = Vector2(UI.W, 1560.0 + UI.v_extra())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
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
	for ci in Game.chapters.size():
		var ch: Dictionary = Game.chapters[ci]
		var ids := Game.chapter_level_ids(str(ch["id"]))
		for lid in ids:
			if lid == current_id:
				current_chapter = ci
		var card := _build_chapter_card(ch, ids)
		list.add_child(card)
	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(UI.W, 150)
	bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(bottom_spacer)
	_scroll_target = int(max(0.0, float(current_chapter) * (CARD_H + CARD_GAP) - 12.0))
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
	var sh := ColorRect.new()
	sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22)
	sh.position = Vector2(x0 + 8, 8)
	sh.size = Vector2(w, CARD_H)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(sh)
	var panel := UI.card(bg)
	panel.position = Vector2(x0, 0)
	panel.size = Vector2(w, CARD_H)
	card.add_child(panel)

	var centers: Array[Vector2] = [Vector2(260, 286), Vector2(540, 332), Vector2(820, 286)]
	var painter := _PathPainter.new()
	painter.position = Vector2(x0, 0)
	painter.size = Vector2(w, CARD_H)
	painter.points = centers
	painter.accent = accent
	painter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(painter)

	# chapter icon + title + subtitle + star tally
	var icon := UI.icon_rect(str(ch.get("icon", "ui_mode_tidy")), 74)
	icon.position = Vector2(x0 + 26, 20)
	icon.size = Vector2(74, 74)
	card.add_child(icon)
	var name_lbl := UI.label(str(ch["name"]), 40, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	name_lbl.position = Vector2(x0 + 108, 14)
	name_lbl.size = Vector2(560, 52)
	name_lbl.clip_text = true
	card.add_child(name_lbl)
	var sub_lbl := UI.label(str(ch.get("subtitle", "")), 26, UI.INK, 600, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	sub_lbl.position = Vector2(x0 + 110, 64)
	sub_lbl.size = Vector2(600, 36)
	sub_lbl.modulate = Color(1, 1, 1, 0.78)
	sub_lbl.clip_text = true
	card.add_child(sub_lbl)
	var ch_stars := 0
	for lid in ids:
		ch_stars += Game.stars_for(str(lid))
	var tally := UI.label("%d / %d stars" % [ch_stars, ids.size() * 3], 28, UI.DUSTY, 600, "Pixel", HORIZONTAL_ALIGNMENT_RIGHT, false)
	tally.position = Vector2(x0 + w - 250, 26)
	tally.size = Vector2(224, 40)
	card.add_child(tally)

	var current_id := Game.current_level_id()
	for i in mini(3, ids.size()):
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
		node.position = Vector2(x0 + centers[i].x - 95.0, centers[i].y - 95.0)
		node.z_index = 3
		card.add_child(node)
		var c_local := Vector2(x0, 0) + centers[i]
		node.node_pressed.connect(_on_node_pressed)
		var t_lbl := UI.label(str(lv.get("title", "")), 25, UI.INK, 600, "Pixel", HORIZONTAL_ALIGNMENT_CENTER, true)
		t_lbl.position = Vector2(c_local.x - 128.0, centers[i].y + 94.0)
		t_lbl.size = Vector2(256, 58)
		card.add_child(t_lbl)
		if node.state == "current":
			var tag := UI.label("PLAY", 24, Color("#7A3E00"), 700, "Press", HORIZONTAL_ALIGNMENT_CENTER, false)
			tag.position = Vector2(c_local.x - 80.0, centers[i].y - 148.0)
			tag.size = Vector2(160, 34)
			card.add_child(tag)
	return card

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
	var accent := Color("#FFD45C")
	func _draw() -> void:
		for i in range(points.size() - 1):
			var a: Vector2 = points[i]
			var b: Vector2 = points[i + 1]
			# pixel dotted path following a gentle bowed curve
			var mid := (a + b) * 0.5 + Vector2(0, 26)
			var steps := 16
			var prev := a
			for s in range(1, steps + 1):
				var t := float(s) / float(steps)
				var q := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
				if s % 2 == 0:
					var c := UI.INK if i == 0 else UI.INK
					var al := 0.34
					draw_rect(Rect2(q - Vector2(6, 6), Vector2(12, 12)), Color(c.r, c.g, c.b, al))
					draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), Color(1, 1, 1, 0.28))
				prev = q
