class_name MergeRoom
extends BaseMode
## Merge Room: tap the Goodie Box for new tier-1 items, merge two matching items to upgrade,
## deliver the three makeover wishes to restore the room. No energy or cooldowns.

const COLS_DEFAULT := 5
const ROWS_DEFAULT := 4
const PREVIEW_RECT := Rect2(60, 258, 960, 460)
const GOALS_Y := 738.0
const CELL := 186

var cols := 5
var rows := 4
var cell := 186
var origin := Vector2(75, 884)
var chains: Dictionary = {}
var chain_order: Array = []
var goals: Array = []
var grid: Array = []
var _nodes: Dictionary = {}
var _selected := -1
var _box_idx := 0
var box_cycle: Array = []
var _undo_stack: Array = []
var _busy := false
var _stages: Array = []
var _stage_names: Array = []
var _preview_stage := 0
var _preview_tex: TextureRect
var _preview_mat: ShaderMaterial
var _preview_tw: Tween = null
var _restored := 0.0
var _stage_lbl: Label
var _goals_row: Control
var _box_btn: Button
var _max_tier := 3

func _mode_setup() -> void:
	var c: Dictionary = level.get("config", {})
	cols = int(c.get("cols", COLS_DEFAULT))
	rows = int(c.get("rows", ROWS_DEFAULT))
	cell = CELL
	origin = Vector2(int((UI.W - cols * cell) * 0.5), 884)
	_stages = c.get("stages", ["merge_studio_0", "merge_studio_1", "merge_studio_2", "merge_studio_3"])
	_stage_names = c.get("stage_names", ["Empty Room", "Warm Glow", "Leafy Corner", "Cosy Studio"])
	chains.clear()
	chain_order.clear()
	for ch in c.get("chains", []):
		var cid := str(ch["id"])
		chains[cid] = ch
		chain_order.append(cid)
		_max_tier = max(_max_tier, (ch["tiers"] as Array).size())
	goals.clear()
	for g in c.get("goals", []):
		goals.append({"chain": str(g["chain"]), "tier": int(g["tier"]), "label": str(g["label"]), "done": false})
	box_cycle = c.get("box_cycle", ["lamp", "plant", "cushion"])
	grid.clear()
	for i in cols * rows:
		grid.append(null)
	for si in c.get("start_items", []):
		var idx := int(si["cell"])
		if idx >= 0 and idx < grid.size():
			grid[idx] = {"chain": str(si["chain"]), "tier": int(si["tier"])}
	bg_top = Color("#D4BEFF")
	bg_bottom = Color("#A98CFF")
	bg_accent = UI.GOLD
	progress_color = UI.GOLD
	ba_fit = true

func _get_ba_rect() -> Rect2:
	return PREVIEW_RECT

func _done_count() -> int:
	var n := 0
	for g in goals:
		if bool(g["done"]):
			n += 1
	return n

func build_mode() -> void:
	# preview shadow + stage art
	var sh := ColorRect.new()
	sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.24)
	sh.position = PREVIEW_RECT.position + Vector2(10, 10)
	sh.size = PREVIEW_RECT.size
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.z_index = 0
	add_child(sh)
	_preview_tex = TextureRect.new()
	_preview_tex.texture = Assets.tex(str(_stages[_stages.size() - 1]))
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_tex.position = PREVIEW_RECT.position
	_preview_tex.size = PREVIEW_RECT.size
	_preview_tex.pivot_offset = PREVIEW_RECT.size * 0.5
	_preview_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_tex.z_index = 1
	_preview_mat = ShaderMaterial.new()
	_preview_mat.shader = load("res://assets/makeover.gdshader")
	_preview_tex.material = _preview_mat
	add_child(_preview_tex)
	_preview_stage = 0
	_set_restored(0.0)
	var frame := Panel.new()
	frame.position = PREVIEW_RECT.position - Vector2(5, 5)
	frame.size = PREVIEW_RECT.size + Vector2(10, 10)
	frame.add_theme_stylebox_override("panel", UI.flat_style(Color.TRANSPARENT, 14, 8, UI.INK))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_index = 2
	add_child(frame)
	var tag := UI.card(UI.CREAM)
	tag.position = PREVIEW_RECT.position + Vector2(16, 14)
	tag.size = Vector2(330, 62)
	tag.z_index = 3
	add_child(tag)
	_stage_lbl = UI.label("", 27, UI.INK, 600, "Display")
	_stage_lbl.position = tag.position
	_stage_lbl.size = Vector2(330, 56)
	_stage_lbl.z_index = 4
	add_child(_stage_lbl)
	_update_stage_tag()

	# board card + slots
	var board_rect := Rect2(origin.x - 22.0, origin.y - 18.0, cols * cell + 44.0, rows * cell + 38.0)
	var bsh := ColorRect.new()
	bsh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.24)
	bsh.position = board_rect.position + Vector2(8, 8)
	bsh.size = board_rect.size
	bsh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bsh.z_index = 0
	add_child(bsh)
	var board_card := UI.card(Color("#F3E6FC"))
	board_card.position = board_rect.position
	board_card.size = board_rect.size
	board_card.z_index = 1
	add_child(board_card)
	for idx in cols * rows:
		var center := _cell_center(idx)
		var slot := UI.card(Color("#FFF6E4"))
		slot.position = center - Vector2(83, 83)
		slot.size = Vector2(166, 166)
		slot.z_index = 2
		add_child(slot)

	_goals_row = Control.new()
	_goals_row.position = Vector2.ZERO
	_goals_row.size = Vector2(UI.W, 20)
	_goals_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_row.z_index = 7
	add_child(_goals_row)

	_rebuild_items(false)
	_refresh_goals()
	_update_merge_progress()

	_box_btn = UI.button("Open Goodie Box", "ui_box", UI.BUTTER, Vector2(620, 136), 44, 82)
	_box_btn.position = Vector2((UI.W - 620) * 0.5, 1682)
	_box_btn.z_index = 5
	_box_btn.pressed.connect(_on_box_pressed)
	add_child(_box_btn)

func _cell_center(idx: int) -> Vector2:
	var c := idx % cols
	var r := int(idx / cols)
	return origin + Vector2((float(c) + 0.5) * float(cell), (float(r) + 0.5) * float(cell))

func _chain_color(chain_id: String) -> Color:
	if chains.has(chain_id):
		return Color(str(chains[chain_id].get("color", "#FFD45C")))
	return UI.BUTTER

func _art_for(chain_id: String, tier: int) -> String:
	if not chains.has(chain_id):
		return "ui_star"
	var tiers: Array = chains[chain_id]["tiers"]
	var i: int = clampi(tier - 1, 0, tiers.size() - 1)
	return str(tiers[i]["art"])

func _name_for(chain_id: String, tier: int) -> String:
	if not chains.has(chain_id):
		return ""
	var tiers: Array = chains[chain_id]["tiers"]
	var i: int = clampi(tier - 1, 0, tiers.size() - 1)
	return str(tiers[i]["name"])

func _create_item_node(idx: int, item: Dictionary, pop_in: bool) -> void:
	var chain_id := str(item["chain"])
	var tier := int(item["tier"])
	var art := _art_for(chain_id, tier)
	var node := TextureRect.new()
	node.texture = Assets.tex(art)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.size = Vector2(cell - 20, cell - 20)
	node.pivot_offset = node.size * 0.5
	node.position = _cell_center(idx) - node.size * 0.5
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.z_index = 4
	node.set_meta("idx", idx)
	node.gui_input.connect(_on_item_gui.bind(node))
	add_child(node)
	_nodes[idx] = node
	if pop_in:
		node.scale = Vector2(0.35, 0.35)
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "scale", Vector2.ONE, 0.08)

func _rebuild_items(pop_in: bool) -> void:
	for k in _nodes.keys():
		var n = _nodes[k]
		if n != null and is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	for idx in grid.size():
		if grid[idx] != null:
			_create_item_node(idx, grid[idx], pop_in)

func _on_item_gui(event: InputEvent, node: TextureRect) -> void:
	if _busy or completed_flag or not _can_run():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_on_item_pressed(int(node.get_meta("idx")))

func _select(idx: int) -> void:
	_selected = idx
	_show_ring(_cell_center(idx), 172.0, 3)
	# matching partners give a little hop, so the pair to tap next is easy to spot
	for k in _nodes.keys():
		if int(k) != idx and grid[k] != null and grid[idx] != null and grid[k]["chain"] == grid[idx]["chain"] and int(grid[k]["tier"]) == int(grid[idx]["tier"]) and int(grid[idx]["tier"]) < _max_tier:
			var mate: TextureRect = _nodes[k]
			if mate != null and is_instance_valid(mate):
				var mtw := mate.create_tween()
				mtw.tween_property(mate, "scale", Vector2(1.14, 1.14), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				mtw.tween_property(mate, "scale", Vector2.ONE, 0.18)
	var node: TextureRect = _nodes.get(idx)
	if node != null and is_instance_valid(node):
		var tw := node.create_tween()
		tw.set_parallel(true)
		tw.tween_property(node, "scale", Vector2(1.1, 1.1), 0.1)
		tw.tween_property(node, "rotation_degrees", 3.0, 0.1)

func _deselect(animate: bool) -> void:
	_hide_ring()
	if _selected == -1:
		return
	var node: TextureRect = _nodes.get(_selected)
	if node != null and is_instance_valid(node):
		var tw := node.create_tween()
		tw.set_parallel(true)
		tw.tween_property(node, "scale", Vector2.ONE, 0.12 if animate else 0.06)
		tw.tween_property(node, "rotation_degrees", 0.0, 0.08)
	_selected = -1

func _on_item_pressed(idx: int) -> void:
	if _busy or completed_flag or not _can_run():
		return
	if idx < 0 or idx >= grid.size() or grid[idx] == null:
		return
	if _selected == -1:
		_select(idx)
		Audio.play("tap", 1.1, -6.0)
		return
	if _selected == idx:
		_deselect(true)
		Audio.play("tap", 0.92, -8.0)
		return
	var a := _selected
	var da: Dictionary = grid[a]
	var db: Dictionary = grid[idx]
	if str(da["chain"]) == str(db["chain"]) and int(da["tier"]) == int(db["tier"]) and int(da["tier"]) < _max_tier:
		_deselect(false)
		_push_undo()
		_perform_merge(a, idx)
	else:
		_deselect(false)
		_select(idx)
		Audio.play("tap", 1.05, -7.0)

func _perform_merge(a: int, b: int) -> void:
	if _busy or completed_flag:
		return
	_busy = true
	var da: Dictionary = grid[a]
	var chain_id := str(da["chain"])
	var new_tier := int(da["tier"]) + 1
	var center_a := _cell_center(a)
	var node_b: TextureRect = _nodes.get(b)
	if node_b != null and is_instance_valid(node_b):
		node_b.set_meta("idx", -1)
		var tw := node_b.create_tween()
		tw.tween_property(node_b, "position", center_a - node_b.size * 0.5, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node_b, "scale", Vector2(1.08, 1.08), 0.17)
	Audio.play("tap", 1.3, -8.0)
	await get_tree().create_timer(0.18, true, false, true).timeout
	# remove both source items
	for ci in [a, b]:
		var n = _nodes.get(ci)
		if n != null and is_instance_valid(n):
			n.queue_free()
		_nodes.erase(ci)
		grid[ci] = null
	grid[a] = {"chain": chain_id, "tier": new_tier}
	_create_item_node(a, grid[a], true)
	var col := _chain_color(chain_id)
	var fx_at := fx_pos(center_a)
	UI.burst(fx_at, col.lerp(UI.VANILLA, 0.3), 18, "sparkle", 1.05)
	UI.burst(fx_at, UI.VANILLA, 8, "circle", 0.8)
	var tname := _name_for(chain_id, new_tier)
	UI.float_text(fx_pos(center_a + Vector2(0, -70)), tname + "!", col.lerp(UI.VANILLA, 0.45), 44)
	Audio.play("merge", 1.0 + 0.06 * float(new_tier - 1), -3.0)
	UI.haptic(18)
	await get_tree().create_timer(0.16, true, false, true).timeout
	await _resolve_goals()

func _find_item_cell(chain_id: String, tier: int) -> int:
	for i in grid.size():
		if grid[i] == null:
			continue
		if str(grid[i]["chain"]) == chain_id and int(grid[i]["tier"]) >= tier:
			return i
	return -1

func _first_pending_goal() -> Dictionary:
	for g in goals:
		if not bool(g["done"]):
			return g
	return {}

func _resolve_goals() -> void:
	_busy = true
	while true:
		var g := _first_pending_goal()
		if g.is_empty():
			break
		var cell := _find_item_cell(str(g["chain"]), int(g["tier"]))
		if cell == -1:
			break
		g["done"] = true
		grid[cell] = null
		var node: TextureRect = _nodes.get(cell)
		var center := _cell_center(cell)
		if node != null and is_instance_valid(node):
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tw := node.create_tween()
			tw.set_parallel(true)
			tw.tween_property(node, "scale", Vector2(0.1, 0.1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_property(node, "rotation_degrees", 18.0, 0.2)
			tw.tween_property(node, "modulate", Color(1, 1, 1, 0.0), 0.2)
			tw.chain().tween_callback(node.queue_free)
		_nodes.erase(cell)
		var done := _done_count()
		_update_preview_stage(done, true)
		_refresh_goals()
		_update_merge_progress()
		var col := _chain_color(str(g["chain"]))
		var fx_at := fx_pos(center)
		UI.burst(fx_at, col.lerp(UI.VANILLA, 0.35), 20, "sparkle", 1.1)
		UI.burst(fx_at, UI.GOLD, 12, "star", 1.0)
		UI.float_text(fx_pos(center + Vector2(0, -80)), "Wish granted!", UI.GOLD, 48)
		Audio.play("unlock", 1.0, -3.0)
		Audio.play("sparkle", 1.0, -5.0)
		UI.haptic(25)
		await get_tree().create_timer(0.5, true, false, true).timeout
	if _done_count() >= goals.size():
		_busy = true
		await get_tree().create_timer(0.45, true, false, true).timeout
		_busy = false
		finish_level()
		return
	_busy = false
	_refresh_undo()

## The finished room painting is the makeover: dusty and moonlit at first, a third restored per wish.
func _update_preview_stage(stage_idx: int, animate: bool) -> void:
	stage_idx = clampi(stage_idx, 0, _stages.size() - 1)
	if stage_idx == _preview_stage:
		return
	_preview_stage = stage_idx
	var target := float(stage_idx) / float(maxi(1, _stages.size() - 1))
	if _preview_tw != null and _preview_tw.is_valid():
		_preview_tw.kill()
	if animate:
		_preview_tw = create_tween()
		_preview_tw.tween_method(_set_restored, _restored, target, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_set_restored(target)
	_update_stage_tag()

func _set_restored(v: float) -> void:
	_restored = v
	_preview_mat.set_shader_parameter("restored", v)

func _update_stage_tag() -> void:
	var last := _stages.size() - 1
	if _preview_stage <= 0:
		_stage_lbl.text = "Dusty and dark..."
	elif _preview_stage >= last:
		_stage_lbl.text = str(_stage_names[last]) if last < _stage_names.size() else "All done!"
	else:
		_stage_lbl.text = "Waking up  ·  %d of %d" % [_preview_stage, last]

func _refresh_goals() -> void:
	if _goals_row == null:
		return
	for ch in _goals_row.get_children():
		_goals_row.remove_child(ch)
		ch.queue_free()
	var n := goals.size()
	if n == 0:
		return
	var gap := 12.0
	var cw := (960.0 - gap * float(n - 1)) / float(n)
	var active_idx := -1
	for i in n:
		if not bool(goals[i]["done"]):
			active_idx = i
			break
	for i in n:
		var g: Dictionary = goals[i]
		var done := bool(g["done"])
		var active := i == active_idx
		var col := _chain_color(str(g["chain"]))
		var chip := Control.new()
		chip.position = Vector2(60.0 + float(i) * (cw + gap), GOALS_Y)
		chip.size = Vector2(cw, 112)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_goals_row.add_child(chip)
		var card := UI.card(Color("#CFF5D8") if done else col.lerp(UI.VANILLA, 0.55 if active else 0.72))
		card.position = Vector2.ZERO
		card.size = Vector2(cw, 112)
		chip.add_child(card)
		var icon := UI.icon_rect(_art_for(str(g["chain"]), int(g["tier"])), 78)
		icon.position = Vector2(10, 17)
		icon.size = Vector2(78, 78)
		if not done and not active:
			icon.modulate = Color(1, 1, 1, 0.62)
		chip.add_child(icon)
		var title := UI.label(str(g["label"]), 29, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
		title.position = Vector2(94, 14)
		title.size = Vector2(cw - 154.0, 44)
		title.clip_text = true
		chip.add_child(title)
		var status := "Done!" if done else ("Next up" if active else "To do")
		var sub := UI.label(status, 23, UI.DUSTY if not (done or active) else UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
		sub.position = Vector2(94, 58)
		sub.size = Vector2(cw - 150.0, 36)
		chip.add_child(sub)
		if done:
			var ck := UI.icon_rect("ui_check", 42)
			ck.position = Vector2(cw - 54.0, 34)
			ck.size = Vector2(42, 42)
			chip.add_child(ck)

func _update_merge_progress() -> void:
	var done := _done_count()
	_set_progress("Wishes %d / %d" % [done, goals.size()], float(done) / float(max(1, goals.size())))

func _has_undo() -> bool:
	return _undo_stack.size() > 0 and not _busy

func _first_empty_cell() -> int:
	for r in range(rows - 1, -1, -1):
		for c in cols:
			var idx := r * cols + c
			if grid[idx] == null:
				return idx
	return -1

func _on_box_pressed() -> void:
	if _busy or completed_flag or not _can_run():
		return
	var empty := _first_empty_cell()
	if empty == -1:
		Audio.play("wrong", 1.0, -6.0)
		UI.toast("Board is full — merge something!", "ui_mode_merge")
		var base := _box_btn.position
		var tw := _box_btn.create_tween()
		tw.tween_property(_box_btn, "position", base + Vector2(-8, 0), 0.05)
		tw.tween_property(_box_btn, "position", base + Vector2(8, 0), 0.06)
		tw.tween_property(_box_btn, "position", base, 0.06)
		return
	_push_undo()
	_spawn_from_box(empty)

func _spawn_from_box(empty: int) -> void:
	if box_cycle.is_empty():
		return
	var chain_id := str(box_cycle[_box_idx % box_cycle.size()])
	_box_idx += 1
	grid[empty] = {"chain": chain_id, "tier": 1}
	_create_item_node(empty, grid[empty], true)
	var center := _cell_center(empty)
	var fx_at := fx_pos(center)
	UI.burst(fx_at, UI.BUTTER.lerp(UI.VANILLA, 0.4), 10, "sparkle", 0.85)
	UI.burst(fx_at, UI.VANILLA, 5, "circle", 0.7)
	Audio.play("box", 1.0, -3.0)
	UI.haptic(12)
	_refresh_undo()

func _find_merge_pair(prefer_chain: String) -> Array:
	var best: Array = []
	for i in grid.size():
		if grid[i] == null:
			continue
		var a: Dictionary = grid[i]
		if int(a["tier"]) >= _max_tier:
			continue
		for j in range(i + 1, grid.size()):
			if grid[j] == null:
				continue
			var b: Dictionary = grid[j]
			if str(a["chain"]) == str(b["chain"]) and int(a["tier"]) == int(b["tier"]):
				if prefer_chain != "" and str(a["chain"]) == prefer_chain:
					return [i, j]
				if best.is_empty():
					best = [i, j]
	return best

func _hint() -> void:
	if _busy:
		return
	_deselect(false)
	var pending := _first_pending_goal()
	var prefer := str(pending.get("chain", "")) if not pending.is_empty() else ""
	var pair := _find_merge_pair(prefer)
	if pair.size() == 2:
		hints_used += 1
		Audio.play("hint", 1.0, -5.0)
		_push_undo()
		_perform_merge(pair[0], pair[1])
		return
	var empty := _first_empty_cell()
	if empty != -1:
		hints_used += 1
		Audio.play("hint", 1.0, -5.0)
		_push_undo()
		_spawn_from_box(empty)
		return
	Audio.play("wrong", 1.0, -8.0)
	UI.toast("No merges yet — try Undo!", "ui_mode_merge")

func _push_undo() -> void:
	_undo_stack.append(_snapshot_state())
	if _undo_stack.size() > 30:
		_undo_stack.pop_front()
	_refresh_undo()

func _snapshot_state() -> Dictionary:
	var g: Array = []
	for item in grid:
		g.append(null if item == null else {"chain": str(item["chain"]), "tier": int(item["tier"])})
	var gd: Array = []
	for goal in goals:
		gd.append(bool(goal["done"]))
	return {"grid": g, "goals_done": gd, "box_idx": _box_idx}

func _restore_state(snap: Dictionary) -> void:
	_selected = -1
	_hide_ring()
	var g: Array = snap["grid"]
	grid.clear()
	for item in g:
		grid.append(null if item == null else {"chain": str(item["chain"]), "tier": int(item["tier"])})
	var gd: Array = snap["goals_done"]
	for i in mini(gd.size(), goals.size()):
		goals[i]["done"] = bool(gd[i])
	_box_idx = int(snap["box_idx"])
	_rebuild_items(true)
	_refresh_goals()
	_update_merge_progress()
	_update_preview_stage(_done_count(), true)
	_refresh_undo()

func _undo() -> void:
	if _busy or _undo_stack.is_empty():
		return
	var snap: Dictionary = _undo_stack.pop_back()
	_restore_state(snap)
	Audio.play("undo", 1.0, -4.0)
	UI.haptic(8)
