class_name SandBlock
extends BaseMode
## Sand Block: tap 3+ touching same-colour sand blocks to dig, gravity drops the rest,
## clear the board to reveal the pixel surprise underneath. When no group is left the sand
## remixes in place; only the last few blocks that cannot make a 3 are swept away.

const SAND_COLORS := ["#FF7A8A", "#7CC7FF", "#7FE3C0", "#FFD45C", "#B79BFF", "#FF9F5A"]
const SAND_NAMES := ["Coral", "Sky", "Mint", "Butter", "Lilac", "Tangerine"]

var cols := 6
var rows := 7
var cell := 150
var board_pos := Vector2.ZERO
var board_size := Vector2.ZERO
var grid: Array = []
var _nodes: Array = []
var _board_holder: Control
var _cover: _SandCover
var _total := 0
var _remaining := 0
var _cleared := 0
var _undo_stack: Array = []
var _busy := false
var remixes := 0
var swept := 0  # blocks cleared by the final sweep instead of the player
var _rng := RandomNumberGenerator.new()

func _mode_setup() -> void:
	var c: Dictionary = level.get("config", {})
	bg_top = Color("#FFE7A8")
	bg_bottom = Color("#FFB98A")
	bg_accent = UI.SKY
	progress_color = UI.CORAL
	cols = int(c.get("cols", 6))
	rows = int(c.get("rows", 7))
	cell = int(floor(min(960.0 / float(cols), 1400.0 / float(rows))))
	cell = max(72, cell)
	board_size = Vector2(cols * cell, rows * cell)
	board_pos = Vector2(int((UI.W - board_size.x) * 0.5), 292)
	ba_fit = true
	_rng.seed = hash(str(level.get("id", "sand"))) + 9

func _get_ba_rect() -> Rect2:
	return Rect2(board_pos, board_size)

func build_mode() -> void:
	# Board backdrop (visible at the stepped pixel corners of the reveal art)
	var frame_color := Color(str(cfg.get("bg", "#FFE7A8"))).lerp(UI.VANILLA, 0.25)
	_add_shadow(Rect2(board_pos, board_size))
	var under := UI.card(frame_color)
	under.position = board_pos
	under.size = board_size
	under.z_index = 0
	add_child(under)
	# Hidden reveal picture
	_board_holder = Control.new()
	_board_holder.position = board_pos
	_board_holder.size = board_size
	_board_holder.clip_contents = true
	_board_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_holder.z_index = 1
	add_child(_board_holder)
	var reveal := TextureRect.new()
	reveal.texture = Assets.tex(str(cfg.get("reveal", "reveal_kairi")))
	reveal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reveal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	reveal.position = Vector2.ZERO
	reveal.size = board_size
	reveal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_holder.add_child(reveal)

	# grid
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
	_cover = _SandCover.new()
	_cover.grid_ref = grid
	_cover.cols = cols
	_cover.rows = rows
	_cover.cell = cell
	_cover.board_pos = board_pos
	_cover.position = Vector2.ZERO
	_cover.size = Vector2(UI.W, UI.H)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.z_index = 2
	add_child(_cover)
	_cover.queue_redraw()
	_total = cols * rows
	_remaining = _total
	_cleared = 0
	for r in rows:
		for c in cols:
			_create_block(r, c, int(grid[r][c]), false)
	_set_progress("Sand left %d / %d" % [_remaining, _total], 0.0)
	_build_tip_card()

func _add_shadow(rect: Rect2) -> void:
	var sh := ColorRect.new()
	sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.24)
	sh.position = rect.position + Vector2(10, 10)
	sh.size = rect.size
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.z_index = 0
	add_child(sh)

func _build_tip_card() -> void:
	var top := int(board_pos.y + board_size.y + 30)
	top = min(top, 1850 - 176)
	if top < 1400:
		top = 1400
	var card := UI.card(UI.CREAM)
	card.position = Vector2(56, top)
	card.size = Vector2(968, 176)
	card.z_index = 3
	add_child(card)
	var icon := UI.icon_rect("ui_mode_sand", 104)
	icon.position = Vector2(78, top + 36)
	icon.size = Vector2(104, 104)
	icon.z_index = 4
	add_child(icon)
	var coach := UI.label(str(level.get("coach", "Tap 3+ matching sand blocks to dig!")), 31, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, true)
	coach.position = Vector2(202, top + 16)
	coach.size = Vector2(786, 144)
	coach.z_index = 4
	add_child(coach)

func _block_pos(r: int, c: int) -> Vector2:
	return board_pos + Vector2(float(c) * float(cell), float(r) * float(cell))

func _create_block(r: int, c: int, color_idx: int, pop_in: bool) -> void:
	var bs := cell
	var node := TextureRect.new()
	node.texture = Assets.tex("sand_%d" % color_idx)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.size = Vector2(bs, bs)
	node.pivot_offset = node.size * 0.5
	node.position = _block_pos(r, c)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.z_index = 5
	node.set_meta("cell", Vector2i(c, r))
	node.gui_input.connect(_on_block_gui.bind(node))
	add_child(node)
	_nodes[r][c] = node
	if pop_in:
		node.scale = Vector2(0.4, 0.4)
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_block_gui(event: InputEvent, node: TextureRect) -> void:
	if completed_flag or _busy or not _can_run():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_tap_cell(node.get_meta("cell"))

func _tap_cell(cell_pos: Vector2i) -> void:
	if _busy or completed_flag or not _can_run():
		return
	var c := cell_pos.x
	var r := cell_pos.y
	if r < 0 or r >= rows or c < 0 or c >= cols:
		return
	var color_idx := int(grid[r][c])
	if color_idx < 0:
		return
	var group := _group_at(r, c)
	if group.size() < 3:
		boo_boos += 1
		_shake_node(_nodes[r][c])
		Audio.play("wrong", 1.0, -6.0)
		UI.haptic(12)
		return
	_push_undo()
	_clear_group(group)

func _group_at(r: int, c: int) -> Array:
	var color_idx := int(grid[r][c])
	if color_idx < 0:
		return []
	var seen := {Vector2i(c, r): true}
	var stack: Array[Vector2i] = [Vector2i(c, r)]
	var out: Array = []
	while not stack.is_empty():
		var cur: Vector2i = stack.pop_back()
		out.append(cur)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + d
			if nxt.x < 0 or nxt.x >= cols or nxt.y < 0 or nxt.y >= rows:
				continue
			if seen.has(nxt):
				continue
			if int(grid[nxt.y][nxt.x]) == color_idx:
				seen[nxt] = true
				stack.append(nxt)
	return out

func _largest_group() -> Array:
	var seen := {}
	var best: Array = []
	for r in rows:
		for c in cols:
			if int(grid[r][c]) < 0 or seen.has(Vector2i(c, r)):
				continue
			var grp := _group_at(r, c)
			for g in grp:
				seen[g] = true
			if grp.size() > best.size():
				best = grp
	if best.size() < 3:
		return []
	return best

func _shake_node(node: TextureRect) -> void:
	if node == null:
		return
	var base := node.position
	var tw := node.create_tween()
	tw.tween_property(node, "position", base + Vector2(-7, 0), 0.045)
	tw.tween_property(node, "position", base + Vector2(7, 0), 0.055)
	tw.tween_property(node, "position", base, 0.055)

func _push_undo() -> void:
	_undo_stack.append({"grid": grid.duplicate(true), "cleared": _cleared, "remaining": _remaining})
	if _undo_stack.size() > 18:
		_undo_stack.pop_front()
	_refresh_undo()

func _has_undo() -> bool:
	return _undo_stack.size() > 0 and not _busy

func _pop_block(node: TextureRect, color_idx: int) -> void:
	if node == null:
		return
	var center := node.position + node.size * 0.5
	var fx_at := fx_pos(center)
	UI.burst(fx_at, Color(SAND_COLORS[clampi(color_idx, 0, SAND_COLORS.size() - 1)]), 9, "circle", 0.85)
	UI.burst(fx_at, Color(SAND_COLORS[clampi(color_idx, 0, SAND_COLORS.size() - 1)]).lerp(UI.VANILLA, 0.4), 5, "sparkle", 0.7)
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "scale", Vector2(0.1, 0.1), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "rotation_degrees", 28.0 if color_idx % 2 == 0 else -28.0, 0.15)
	tw.chain().tween_callback(node.queue_free)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _clear_group(cells: Array, _from_hint: bool = false) -> void:
	_busy = true
	var first: Vector2i = cells[0]
	var color_idx := int(grid[first.y][first.x])
	var count := cells.size()
	for cp in cells:
		var p: Vector2i = cp
		if int(grid[p.y][p.x]) < 0:
			continue
		grid[p.y][p.x] = -1
		var node: TextureRect = _nodes[p.y][p.x]
		_nodes[p.y][p.x] = null
		_pop_block(node, color_idx)
	_remaining -= count
	_cleared += count
	if _cover != null:
		_cover.queue_redraw()
	Audio.play("sand_clear", 1.0 + min(0.5, float(count - 3) * 0.035), -3.0)
	UI.haptic(15)
	if count >= 5:
		var mid := Vector2.ZERO
		for cp2 in cells:
			mid += _block_pos(cp2.y, cp2.x) + Vector2(cell, cell) * 0.5
		var cheer := "Nice dig!" if count < 8 else ("Super dig!" if count < 12 else "WOW! %d at once!" % count)
		UI.float_text(fx_pos(mid / float(count)), cheer, UI.GOLD if count >= 8 else UI.CREAM, 50 if count < 8 else 60)
	_set_progress("Sand left %d / %d" % [max(0, _remaining), _total], float(_cleared) / float(max(1, _total)))
	_refresh_undo()
	await get_tree().create_timer(0.16, true, false, true).timeout
	_apply_gravity_animated()
	await get_tree().create_timer(0.25, true, false, true).timeout
	if _remaining <= 0:
		_set_progress("Reveal complete!", 1.0)
		_busy = false
		_refresh_undo()
		finish_level()
		return
	if _largest_group().is_empty():
		if not await _remix():
			await _auto_sweep()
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
						tw.tween_property(node, "position", _block_pos(write, c), 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				write -= 1
		while write >= 0:
			grid[write][c] = -1
			_nodes[write][c] = null
			write -= 1
	if _cover != null:
		_cover.queue_redraw()

## No group left: shuffle the remaining blocks among the cells they already fill (so the picture
## stays as revealed), picking the mix with the most to dig. False when no 3 can ever be made.
func _remix() -> bool:
	var cells: Array[Vector2i] = []
	var items: Array = []
	var counts := {}
	for r in rows:
		for c in cols:
			var v := int(grid[r][c])
			if v >= 0:
				cells.append(Vector2i(c, r))
				items.append([v, _nodes[r][c]])
				counts[v] = int(counts.get(v, 0)) + 1
	var triple_color := -1
	for k in counts.keys():
		if int(counts[k]) >= 3 and (triple_color < 0 or int(counts[k]) > int(counts[triple_color])):
			triple_color = int(k)
	var triple := _open_triple()
	if triple_color < 0 or triple.is_empty():
		return false
	_busy = true
	var best: Array = []
	var best_score := 0
	for attempt in 24:
		_shuffle_items(items)
		_write_colors(cells, items)
		var score := _diggable()
		if score > best_score:
			best_score = score
			best = items.duplicate()
	if best.is_empty():
		# guaranteed fallback: put three of the commonest colour side by side
		for cell_want in triple:
			var at := cells.find(cell_want)
			for i in items.size():
				if int(items[i][0]) == triple_color and not triple.has(cells[i]):
					if int(items[at][0]) != triple_color:
						var tmp = items[at]
						items[at] = items[i]
						items[i] = tmp
					break
		best = items
	_write_colors(cells, best)
	remixes += 1
	UI.toast("Sand shuffle! Keep digging", "ui_mode_sand")
	Audio.play("shuffle", 1.0, -4.0)
	for i in cells.size():
		var p: Vector2i = cells[i]
		var node: TextureRect = best[i][1]
		_nodes[p.y][p.x] = node
		if node == null:
			continue
		node.set_meta("cell", p)
		var tw := node.create_tween()
		tw.tween_property(node, "position", _block_pos(p.y, p.x), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.36, true, false, true).timeout
	return true

func _shuffle_items(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp

func _write_colors(cells: Array[Vector2i], items: Array) -> void:
	for i in cells.size():
		grid[cells[i].y][cells[i].x] = int(items[i][0])

## How many blocks sit in groups big enough to dig.
func _diggable() -> int:
	var seen := {}
	var total := 0
	for r in rows:
		for c in cols:
			if int(grid[r][c]) < 0 or seen.has(Vector2i(c, r)):
				continue
			var grp := _group_at(r, c)
			for g in grp:
				seen[g] = true
			if grp.size() >= 3:
				total += grp.size()
	return total

## Any three connected cells that still hold sand, whatever their colours.
func _open_triple() -> Array:
	for r in rows:
		for c in cols:
			if int(grid[r][c]) < 0:
				continue
			var near: Array = [Vector2i(c, r)]
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(c, r) + d
				if n.x >= 0 and n.x < cols and n.y >= 0 and n.y < rows and int(grid[n.y][n.x]) >= 0:
					near.append(n)
			if near.size() >= 3:
				return near.slice(0, 3)
	return []

func _auto_sweep() -> void:
	_busy = true
	swept = _remaining
	UI.toast("Sand magic sweep!", "ui_sparkle" if false else "ui_star")
	Audio.play("sparkle", 1.0, -3.0)
	await get_tree().create_timer(0.3, true, false, true).timeout
	var todo: Array[Vector2i] = []
	for r in rows:
		for c in cols:
			if int(grid[r][c]) >= 0:
				todo.append(Vector2i(c, r))
	for i in todo.size():
		var cellp: Vector2i = todo[i]
		var ci := int(grid[cellp.y][cellp.x])
		grid[cellp.y][cellp.x] = -1
		if _cover != null:
			_cover.queue_redraw()
		var node: TextureRect = _nodes[cellp.y][cellp.x]
		_nodes[cellp.y][cellp.x] = null
		_pop_block(node, ci)
		if i % 5 == 4:
			await get_tree().create_timer(0.03, true, false, true).timeout
	_remaining = 0
	_cleared = _total
	_set_progress("Reveal complete!", 1.0)
	await get_tree().create_timer(0.4, true, false, true).timeout
	_busy = false
	_refresh_undo()
	finish_level()

func _hint() -> void:
	if _busy:
		return
	var grp := _largest_group()
	hints_used += 1
	Audio.play("hint", 1.0, -5.0)
	if grp.is_empty():
		if not await _remix():
			await _auto_sweep()
		_busy = false
		_refresh_undo()
		return
	_push_undo()
	_clear_group(grp, true)

func _undo() -> void:
	if _busy or _undo_stack.is_empty():
		return
	var snap: Dictionary = _undo_stack.pop_back()
	_restore_snapshot(snap)
	Audio.play("undo", 1.0, -4.0)
	UI.haptic(8)

func _restore_snapshot(snap: Dictionary) -> void:
	for r in rows:
		for c in cols:
			var node = _nodes[r][c]
			if node != null and is_instance_valid(node):
				node.queue_free()
			_nodes[r][c] = null
	grid = snap["grid"].duplicate(true)
	if _cover != null:
		_cover.grid_ref = grid
		_cover.queue_redraw()
	_cleared = int(snap["cleared"])
	_remaining = int(snap["remaining"])
	for r in rows:
		for c in cols:
			if int(grid[r][c]) >= 0:
				_create_block(r, c, int(grid[r][c]), true)
	_set_progress("Sand left %d / %d" % [_remaining, _total], float(_cleared) / float(max(1, _total)))
	_refresh_undo()


class _SandCover extends Control:
	## Opaque sand-sheet cells drawn above the hidden picture and below the blocks, so the
	## surprise stays hidden in every gap until a cell is actually cleared.
	var grid_ref: Array = []
	var cols := 6
	var rows := 7
	var cell := 150
	var board_pos := Vector2.ZERO

	func _draw() -> void:
		for r in rows:
			for c in cols:
				if r >= grid_ref.size() or c >= (grid_ref[r] as Array).size():
					continue
				if int(grid_ref[r][c]) < 0:
					continue
				var rect := Rect2(board_pos + Vector2(float(c) * float(cell), float(r) * float(cell)), Vector2(float(cell), float(cell)))
				var base := Color("#F3D7A4") if (r + c) % 2 == 0 else Color("#EDCF98")
				draw_rect(rect, base)
				# pixel sand grain
				if (r * 3 + c * 5) % 4 == 0:
					draw_rect(Rect2(rect.position + Vector2(float(cell) * 0.18, float(cell) * 0.72), Vector2(9, 9)), Color("#DFB67C"))
				if (r * 5 + c * 2) % 3 == 0:
					draw_rect(Rect2(rect.position + Vector2(float(cell) * 0.68, float(cell) * 0.2), Vector2(7, 7)), Color("#F8E4BC"))
