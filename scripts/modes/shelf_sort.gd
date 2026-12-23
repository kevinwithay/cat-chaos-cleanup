class_name ShelfSort
extends BaseMode
## Shelf Sort: tap two items to swap them; line up 3+ in a row or column to tidy them away.
## Items fall down, cascades resolve, deadlocks shuffle gently. Clear the target to finish.

const SHOP_THEME := {
	"food": ["#FFE7A8", "#FFB98A", "#FF7A8A", "#FFD45C"],
	"books": ["#B9F0DA", "#7FD8C4", "#7CC7FF", "#7FE3C0"],
	"cosmetics": ["#FFC4CF", "#FF93A8", "#FFD45C", "#FF9FB4"],
}

var rows := 4
var cols := 4
var cell := 190
var origin := Vector2.ZERO
var board_size := Vector2.ZERO
var shelf_rect := Rect2()
var types: Array = []
var target_clear := 9
var cleared := 0
var grid: Array = []
var _nodes: Array = []
var _selected = null  # Vector2i or null
var _undo_stack: Array = []
var _busy := false
var _rng := RandomNumberGenerator.new()
var _node_size := 163

func _mode_setup() -> void:
	var c: Dictionary = level.get("config", {})
	rows = int(c.get("rows", 4))
	cols = int(c.get("cols", 4))
	target_clear = int(c.get("target_clear", 9))
	types = c.get("types", [])
	var theme := str(c.get("theme", "food"))
	var th: Array = SHOP_THEME.get(theme, SHOP_THEME["food"])
	bg_top = Color(th[0])
	bg_bottom = Color(th[1])
	bg_accent = Color(th[2])
	progress_color = Color(th[3])
	var tips := show_tips()
	cell = int(floor(min(960.0 / float(cols), (760.0 if tips else 1000.0) / float(rows), 220.0)))
	_node_size = int(round(float(cell) * 0.86))
	board_size = Vector2(cols * cell, rows * cell)
	# without the how-to chips the shelf grows and sits in the middle of the screen
	var top_y := 360.0 if tips else clampf(294.0 + (1330.0 - board_size.y) * 0.4, 330.0, 520.0)
	origin = Vector2(int((UI.W - board_size.x) * 0.5), int(top_y))
	shelf_rect = Rect2(origin.x - 34, origin.y - 32, board_size.x + 68, board_size.y + 74)
	_rng.seed = hash(str(level.get("id", "shelf"))) + 77

func _get_ba_rect() -> Rect2:
	return shelf_rect

func build_mode() -> void:
	_build_shelf_backdrop()
	_build_grid_from_config()
	_build_tips()
	_update_shelf_progress()

func _build_shelf_backdrop() -> void:
	var sh := ColorRect.new()
	sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.24)
	sh.position = shelf_rect.position + Vector2(10, 10)
	sh.size = shelf_rect.size
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.z_index = 0
	add_child(sh)
	var shelf := UI.card(Color("#F5D9B8"))
	shelf.position = shelf_rect.position
	shelf.size = shelf_rect.size
	shelf.z_index = 0
	add_child(shelf)
	# shelf planks: one under each row of items, drawn behind them
	for r in rows:
		var py := origin.y + float(r + 1) * float(cell) - 12.0
		var px := shelf_rect.position.x + 16.0
		var pw := shelf_rect.size.x - 32.0
		var plank := ColorRect.new()
		plank.color = Color("#C98F63")
		plank.position = Vector2(px, py)
		plank.size = Vector2(pw, 18)
		plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plank.z_index = 2
		add_child(plank)
		var hi := ColorRect.new()
		hi.color = Color("#E8B98C")
		hi.position = Vector2(px, py)
		hi.size = Vector2(pw, 5)
		hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hi.z_index = 2
		add_child(hi)
		var lo := ColorRect.new()
		lo.color = UI.INK
		lo.position = Vector2(px, py + 13)
		lo.size = Vector2(pw, 5)
		lo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lo.z_index = 2
		add_child(lo)
	# side posts with pixel bolts
	for sx in [shelf_rect.position.x + 10.0, shelf_rect.end.x - 30.0]:
		var post := ColorRect.new()
		post.color = Color("#B8825B")
		post.position = Vector2(sx, shelf_rect.position.y + 14.0)
		post.size = Vector2(20, shelf_rect.size.y - 28.0)
		post.mouse_filter = Control.MOUSE_FILTER_IGNORE
		post.z_index = 3
		add_child(post)
		for r in rows:
			var bolt := ColorRect.new()
			bolt.color = UI.BUTTER
			bolt.position = Vector2(sx + 4.0, origin.y + float(r) * float(cell) + 30.0)
			bolt.size = Vector2(12, 12)
			bolt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bolt.z_index = 4
			add_child(bolt)

func _build_tips() -> void:
	var top := int(shelf_rect.end.y + 28.0)
	# coach card
	var card := UI.card(UI.CREAM)
	card.position = Vector2(56, top)
	card.size = Vector2(968, 160)
	card.z_index = 3
	add_child(card)
	var icon := UI.icon_rect("ui_mode_shelf", 100)
	icon.position = Vector2(80, top + 30)
	icon.size = Vector2(100, 100)
	icon.z_index = 4
	add_child(icon)
	var coach := UI.label(str(level.get("coach", "Tap two items to swap. Match 3 to tidy!")), 31, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, true)
	coach.position = Vector2(200, top + 14)
	coach.size = Vector2(786, 132)
	coach.z_index = 4
	add_child(coach)
	if not show_tips():
		return
	# three little how-to chips
	var tips := [["ui_paw", "Tap one"], ["ui_hand", "Tap its swap"], ["ui_star", "Match 3!"]]
	var cw := (960.0 - 28.0) / 3.0
	var ty := top + 190.0
	if ty + 176.0 > 1846.0:
		ty = 1846.0 - 176.0
	for i in 3:
		var tc := UI.card([Color("#FFE7A8"), Color("#B9F0DA"), Color("#FFC4CF")][i].lerp(UI.VANILLA, 0.25))
		tc.position = Vector2(60.0 + float(i) * (cw + 14.0), ty)
		tc.size = Vector2(cw, 176)
		tc.z_index = 3
		add_child(tc)
		var ti := UI.icon_rect(str(tips[i][0]), 72)
		ti.position = Vector2(tc.position.x + (cw - 72.0) * 0.5, ty + 18.0)
		ti.size = Vector2(72, 72)
		ti.z_index = 4
		add_child(ti)
		var tl := UI.label(str(tips[i][1]), 28, UI.INK, 600, "Display")
		tl.position = Vector2(tc.position.x + 8.0, ty + 98.0)
		tl.size = Vector2(cw - 16.0, 56)
		tl.z_index = 4
		add_child(tl)

func _build_grid_from_config() -> void:
	var raw: Array = cfg.get("grid", [])
	grid.clear()
	_nodes.clear()
	for r in rows:
		var row: Array = []
		var nrow: Array = []
		var line: String = str(raw[r]) if r < raw.size() else ""
		for c in cols:
			var v := int(line.substr(c, 1)) if c < line.length() else 0
			row.append(v)
			nrow.append(null)
		grid.append(row)
		_nodes.append(nrow)
	for r in rows:
		for c in cols:
			_create_node(r, c, int(grid[r][c]), false)

func _cell_center(c: int, r: int) -> Vector2:
	return origin + Vector2((float(c) + 0.5) * float(cell), (float(r) + 0.5) * float(cell))

func _type_color(idx: int) -> Color:
	if idx >= 0 and idx < types.size():
		return Color(str(types[idx].get("color", "#FF7A8A")))
	return UI.CORAL

func _create_node(r: int, c: int, type_idx: int, pop_in: bool) -> void:
	var node := TextureRect.new()
	node.texture = Assets.tex(str(types[type_idx]["art"])) if type_idx >= 0 and type_idx < types.size() else Assets.tex("ui_star")
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.size = Vector2(_node_size, _node_size)
	node.pivot_offset = node.size * 0.5
	node.position = _cell_center(c, r) - node.size * 0.5
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.z_index = 6
	node.set_meta("cell", Vector2i(c, r))
	node.gui_input.connect(_on_item_gui.bind(node))
	add_child(node)
	_nodes[r][c] = node
	if pop_in:
		node.scale = Vector2(0.4, 0.4)
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_item_gui(event: InputEvent, node: TextureRect) -> void:
	if completed_flag or _busy or not _can_run():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_on_item_pressed(node.get_meta("cell"))

func _on_item_pressed(cell_pos: Vector2i) -> void:
	if _busy or completed_flag or not _can_run():
		return
	var c := cell_pos.x
	var r := cell_pos.y
	if r < 0 or r >= rows or c < 0 or c >= cols or int(grid[r][c]) < 0:
		return
	if _selected == null:
		_select(cell_pos)
		Audio.play("tap", 1.12, -6.0)
		return
	if _selected == cell_pos:
		_deselect(true)
		Audio.play("tap", 0.92, -8.0)
		return
	var a: Vector2i = _selected
	_deselect(false)
	if int(grid[a.y][a.x]) == int(grid[r][c]):
		# Same kind can never match: keep things friendly and move the highlight.
		_select(cell_pos)
		Audio.play("tap", 1.05, -7.0)
		return
	_attempt_swap(a, cell_pos, false)

func _select(cell_pos: Vector2i) -> void:
	_selected = cell_pos
	_scale_node(cell_pos, 1.09, 3.0)
	_show_ring(_cell_center(cell_pos.x, cell_pos.y), float(cell) * 0.98, 5)

func _deselect(animate: bool) -> void:
	_hide_ring()
	if _selected == null:
		return
	var node: TextureRect = _nodes[_selected.y][_selected.x]
	if node != null and is_instance_valid(node):
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector2.ONE, 0.12 if animate else 0.08)
		tw.parallel().tween_property(node, "rotation_degrees", 0.0, 0.08)
	_selected = null

func _scale_node(cell_pos: Vector2i, s: float, rot: float) -> void:
	if cell_pos.y < 0 or cell_pos.y >= rows or cell_pos.x < 0 or cell_pos.x >= cols:
		return
	var node: TextureRect = _nodes[cell_pos.y][cell_pos.x]
	if node == null or not is_instance_valid(node):
		return
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "scale", Vector2(s, s), 0.1)
	tw.tween_property(node, "rotation_degrees", rot, 0.1)

func _copy_grid() -> Array:
	var out: Array = []
	for r in rows:
		var row: Array = []
		for c in cols:
			row.append(int(grid[r][c]))
		out.append(row)
	return out

func _find_matches(g: Array) -> Array:
	var found := {}
	# horizontal runs
	for r in rows:
		var c := 0
		while c < cols:
			var v := int(g[r][c])
			if v < 0:
				c += 1
				continue
			var c2 := c
			while c2 + 1 < cols and int(g[r][c2 + 1]) == v:
				c2 += 1
			if c2 - c + 1 >= 3:
				for k in range(c, c2 + 1):
					found[Vector2i(k, r)] = true
			c = c2 + 1
	# vertical runs
	for c in cols:
		var r := 0
		while r < rows:
			var v2 := int(g[r][c])
			if v2 < 0:
				r += 1
				continue
			var r2 := r
			while r2 + 1 < rows and int(g[r2 + 1][c]) == v2:
				r2 += 1
			if r2 - r + 1 >= 3:
				for k in range(r, r2 + 1):
					found[Vector2i(c, k)] = true
			r = r2 + 1
	return found.keys()

func _find_move() -> Array:
	var cells: Array[Vector2i] = []
	for r in rows:
		for c in cols:
			if int(grid[r][c]) >= 0:
				cells.append(Vector2i(c, r))
	for i in cells.size():
		for j in range(i + 1, cells.size()):
			var a: Vector2i = cells[i]
			var b: Vector2i = cells[j]
			if int(grid[a.y][a.x]) == int(grid[b.y][b.x]):
				continue
			var test := _copy_grid()
			var tmp = test[a.y][a.x]
			test[a.y][a.x] = test[b.y][b.x]
			test[b.y][b.x] = tmp
			if not _find_matches(test).is_empty():
				return [a, b]
	return []

func _has_undo() -> bool:
	return _undo_stack.size() > 0 and not _busy

func _update_shelf_progress() -> void:
	var shown: int = min(cleared, target_clear)
	_set_progress("Tidied %d / %d" % [shown, target_clear], float(shown) / float(max(1, target_clear)))

func _attempt_swap(a: Vector2i, b: Vector2i, from_hint: bool) -> void:
	if _busy or completed_flag:
		return
	var test := _copy_grid()
	var tmp = test[a.y][a.x]
	test[a.y][a.x] = test[b.y][b.x]
	test[b.y][b.x] = tmp
	if _find_matches(test).is_empty():
		boo_boos += 1
		Audio.play("wrong", 1.0, -6.0)
		UI.haptic(14)
		_bounce_pair(a, b)
		return
	_busy = true
	_undo_stack.append({"grid": _copy_grid(), "cleared": cleared})
	if _undo_stack.size() > 24:
		_undo_stack.pop_front()
	_refresh_undo()
	# real swap
	grid[a.y][a.x] = test[a.y][a.x]
	grid[b.y][b.x] = test[b.y][b.x]
	var na: TextureRect = _nodes[a.y][a.x]
	var nb: TextureRect = _nodes[b.y][b.x]
	_nodes[a.y][a.x] = nb
	_nodes[b.y][b.x] = na
	if na != null:
		na.set_meta("cell", b)
		var tw := na.create_tween()
		tw.set_parallel(true)
		tw.tween_property(na, "position", _cell_center(b.x, b.y) - na.size * 0.5, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(na, "scale", Vector2.ONE, 0.14)
		tw.tween_property(na, "rotation_degrees", 0.0, 0.12)
	if nb != null:
		nb.set_meta("cell", a)
		var tw2 := nb.create_tween()
		tw2.set_parallel(true)
		tw2.tween_property(nb, "position", _cell_center(a.x, a.y) - nb.size * 0.5, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.tween_property(nb, "scale", Vector2.ONE, 0.14)
		tw2.tween_property(nb, "rotation_degrees", 0.0, 0.12)
	Audio.play("tap", 1.28 if from_hint else 1.2, -8.0)
	await get_tree().create_timer(0.18, true, false, true).timeout
	await _resolve_board()

func _bounce_pair(a: Vector2i, b: Vector2i) -> void:
	for cp in [a, b]:
		var node: TextureRect = _nodes[cp.y][cp.x]
		if node == null:
			continue
		var base := _cell_center(cp.x, cp.y) - node.size * 0.5
		var tw := node.create_tween()
		tw.tween_property(node, "position", base + Vector2(-8, 0), 0.05)
		tw.tween_property(node, "position", base + Vector2(8, 0), 0.06)
		tw.tween_property(node, "position", base, 0.06)

func _pop_node(node: TextureRect, type_idx: int, delay_scale: float = 1.0) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := node.position + node.size * 0.5
	var col := _type_color(type_idx)
	var fx_at := fx_pos(center)
	UI.burst(fx_at, col, 10, "sparkle", 0.9 * delay_scale)
	UI.burst(fx_at, col.lerp(UI.VANILLA, 0.45), 6, "circle", 0.7 * delay_scale)
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "scale", Vector2(0.1, 0.1), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "rotation_degrees", 24.0, 0.16)
	tw.chain().tween_callback(node.queue_free)

func _resolve_board() -> void:
	var chain := 1
	while true:
		var matches := _find_matches(grid)
		if matches.is_empty():
			break
		for cp in matches:
			var p: Vector2i = cp
			var ti := int(grid[p.y][p.x])
			grid[p.y][p.x] = -1
			var node: TextureRect = _nodes[p.y][p.x]
			_nodes[p.y][p.x] = null
			_pop_node(node, ti, 1.0 + 0.15 * float(chain - 1))
		cleared += matches.size()
		_update_shelf_progress()
		Audio.play("shelf_clear", 1.0 + 0.1 * float(chain - 1), -3.0)
		UI.haptic(15)
		if chain > 1:
			UI.float_text(fx_pos(_cell_center(cols / 2, rows / 2) + Vector2(0, -40)), "Combo x%d!" % chain, UI.GOLD, 52)
		await get_tree().create_timer(0.18, true, false, true).timeout
		_apply_gravity_animated()
		await get_tree().create_timer(0.25, true, false, true).timeout
		chain += 1
	if cleared >= target_clear:
		await _sweep_and_finish()
		return
	if _find_move().is_empty():
		var ok := _shuffle_until_move()
		if not ok:
			await _sweep_and_finish()
			return
		await get_tree().create_timer(0.25, true, false, true).timeout
		if cleared >= target_clear:
			await _sweep_and_finish()
			return
	_busy = false
	_refresh_undo()

func _apply_gravity_animated() -> void:
	for c in cols:
		var write := rows - 1
		for r in range(rows - 1, -1, -1):
			var v := int(grid[r][c])
			if v >= 0:
				if write != r:
					grid[write][c] = v
					grid[r][c] = -1
					var node: TextureRect = _nodes[r][c]
					_nodes[r][c] = null
					_nodes[write][c] = node
					if node != null:
						node.set_meta("cell", Vector2i(c, write))
						var tw := node.create_tween()
						tw.tween_property(node, "position", _cell_center(c, write) - node.size * 0.5, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				write -= 1
		while write >= 0:
			grid[write][c] = -1
			_nodes[write][c] = null
			write -= 1

func _clear_all_nodes() -> void:
	for r in rows:
		for c in cols:
			var node = _nodes[r][c]
			if node != null and is_instance_valid(node):
				node.queue_free()
			_nodes[r][c] = null

func _rebuild_nodes_from_grid(pop_in: bool = true) -> void:
	_clear_all_nodes()
	for r in rows:
		for c in cols:
			if int(grid[r][c]) >= 0:
				_create_node(r, c, int(grid[r][c]), pop_in)

func _shuffle_until_move() -> bool:
	var cells: Array[Vector2i] = []
	var vals: Array[int] = []
	var counts := {}
	for r in rows:
		for c in cols:
			var v := int(grid[r][c])
			if v >= 0:
				cells.append(Vector2i(c, r))
				vals.append(v)
				counts[v] = int(counts.get(v, 0)) + 1
	var can_ever := false
	for k in counts.keys():
		if int(counts[k]) >= 3:
			can_ever = true
	if not can_ever:
		return false
	for attempt in 80:
		for i in range(vals.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp := vals[i]
			vals[i] = vals[j]
			vals[j] = tmp
		for i in cells.size():
			grid[cells[i].y][cells[i].x] = vals[i]
		if not _find_matches(grid).is_empty():
			continue
		if _find_move().is_empty():
			continue
		_rebuild_nodes_from_grid(true)
		UI.toast("Shelf shuffle!", "ui_mode_shelf")
		Audio.play("shuffle", 1.0, -4.0)
		return true
	return false

func _sweep_and_finish() -> void:
	_busy = true
	cleared = max(cleared, target_clear)
	_update_shelf_progress()
	Audio.play("sparkle", 1.0, -4.0)
	for r in rows:
		for c in cols:
			var v := int(grid[r][c])
			if v >= 0:
				grid[r][c] = -1
				var node: TextureRect = _nodes[r][c]
				_nodes[r][c] = null
				_pop_node(node, v, 1.0)
	_set_progress("Shelf sparkling!", 1.0)
	await get_tree().create_timer(0.36, true, false, true).timeout
	_busy = false
	_refresh_undo()
	finish_level()

func _hint() -> void:
	if _busy:
		return
	if _selected != null:
		_deselect(false)
	hints_used += 1
	Audio.play("hint", 1.0, -5.0)
	var mv := _find_move()
	if mv.is_empty():
		if _shuffle_until_move():
			return
		await _sweep_and_finish()
		return
	_attempt_swap(mv[0], mv[1], true)

func _undo() -> void:
	if _busy or _undo_stack.is_empty():
		return
	var snap: Dictionary = _undo_stack.pop_back()
	grid = snap["grid"]
	cleared = int(snap["cleared"])
	_selected = null
	_hide_ring()
	_rebuild_nodes_from_grid(true)
	_update_shelf_progress()
	_refresh_undo()
	Audio.play("undo", 1.0, -4.0)
	UI.haptic(8)
