class_name TidySort
extends BaseMode
## Tidy Sort: drag scattered items into their matching pixel bins.

const BOARD_RECT := Rect2(36, 262, 1008, 780)
const TRAY_TOP := 1064
const TRAY_H := 716
const ITEM_CENTER_AREA := Rect2(122, 348, 836, 608)

const THEME_BG := {
	"kitchen": ["#FFE7A8", "#FFC987", "#7CC7FF", "#FFD45C"],
	"bedroom": ["#D9C4FF", "#B79BFF", "#FFD45C", "#FFD45C"],
	"wardrobe": ["#F5D9B8", "#E5B98C", "#FF7A8A", "#FF9FB4"],
	"desk": ["#B9F0DA", "#7FD8C4", "#7CC7FF", "#7FE3C0"],
	"bathroom": ["#B9E2FF", "#7CC7FF", "#FFF3D6", "#7FE3C0"],
	"storeroom": ["#FFD0A6", "#FFA878", "#6ED47C", "#FFD45C"],
	"yard": ["#D9F2C8", "#A6D9A0", "#FFD45C", "#6ED47C"],
	"cafe": ["#FFC4CF", "#FF93A8", "#FFD45C", "#FF9FB4"],
	"vanity": ["#F3D2EC", "#D9A7C2", "#B79BFF", "#FF9FB4"],
}

var _item_nodes: Array[TextureRect] = []
var _home: Dictionary = {}
var _zone_cards: Dictionary = {}
var _zone_defs: Dictionary = {}
var _placed_count: Dictionary = {}
var _expected: Dictionary = {}
var _history: Array = []
var _drag_item: TextureRect = null
var _drag_offset := Vector2.ZERO
var _item_size := 150.0
var _total := 0
var _placed_total := 0
var _finishing := false
## VISUAL-POLISH PROTOTYPE (Level 53 only, gated in CosyProto.wanted): 1.0 / null on every other level.
var _chunk := 1.0
var _proto: CosyProto = null

func _mode_setup() -> void:
	var c: Dictionary = level.get("config", {})
	var theme := str(c.get("theme", "kitchen"))
	var cols: Array = THEME_BG.get(theme, THEME_BG["kitchen"])
	bg_top = Color(cols[0])
	bg_bottom = Color(cols[1])
	bg_accent = Color(cols[2])
	progress_color = Color(cols[3])
	ba_fit = true
	if CosyProto.wanted(level):
		_chunk = CosyProto.CHUNK

func _get_ba_rect() -> Rect2:
	return BOARD_RECT  # messy room -> tidy room is the payoff

func build_mode() -> void:
	var zones: Array = cfg.get("zones", [])
	var items: Array = cfg.get("items", [])
	_total = items.size()
	_item_size = 160.0 if _total <= 8 else (150.0 if _total <= 12 else (144.0 if _total <= 16 else 136.0))
	for z in zones:
		var zid := str(z["id"])
		_zone_defs[zid] = z
		_placed_count[zid] = 0
		_expected[zid] = 0
	for it in items:
		var zid2 := str(it["zone"])
		_expected[zid2] = int(_expected.get(zid2, 0)) + 1

	# room background (pixel asset) with a hard pixel shadow strip
	var shadow := ColorRect.new()
	shadow.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22)
	shadow.position = BOARD_RECT.position + Vector2(10, 10)
	shadow.size = BOARD_RECT.size
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.z_index = 0
	add_child(shadow)
	var bg_tex := Assets.tex(str(cfg.get("bg", "room_kitchen")))
	var bg := TextureRect.new()
	bg.texture = bg_tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.position = BOARD_RECT.position
	bg.size = BOARD_RECT.size
	bg.clip_contents = true
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.z_index = 1
	add_child(bg)

	_build_zone_cards(zones)
	_build_items(items, zones)
	_set_progress("Tidied 0 / %d" % _total, 0.0)
	if _chunk != 1.0:
		_proto = CosyProto.new()
		_proto.mode = self
		_proto.z_index = 1
		add_child(_proto)
		var sticker := ShaderMaterial.new()
		sticker.shader = load("res://assets/sticker_outline.gdshader")
		for node in _item_nodes:
			node.material = sticker

func _build_zone_cards(zones: Array) -> void:
	var n := zones.size()
	var gap := 16.0
	var specs: Array = []  # [zone_index, rect]
	if n <= 3:
		var cw := (1008.0 - gap * float(n - 1)) / float(max(1, n))
		for i in n:
			specs.append([i, Rect2(36.0 + float(i) * (cw + gap), float(TRAY_TOP), cw, float(TRAY_H))])
	elif n == 4:
		var cw2 := (1008.0 - gap) * 0.5
		var ch2 := (float(TRAY_H) - gap) * 0.5
		for i in 4:
			specs.append([i, Rect2(36.0 + float(i % 2) * (cw2 + gap), float(TRAY_TOP) + float(i / 2) * (ch2 + gap), cw2, ch2)])
	else:
		var top_w := (1008.0 - gap * 2.0) / 3.0
		var bot_w := (1008.0 - gap) * 0.5
		var ch5 := (float(TRAY_H) - gap) * 0.5
		for i in range(0, mini(3, n)):
			specs.append([i, Rect2(36.0 + float(i) * (top_w + gap), float(TRAY_TOP), top_w, ch5)])
		for i in range(3, n):
			specs.append([i, Rect2(36.0 + float(i - 3) * (bot_w + gap), float(TRAY_TOP) + ch5 + gap, bot_w, ch5)])
	for sp in specs:
		var zi: int = sp[0]
		var rect: Rect2 = sp[1]
		var z: Dictionary = zones[zi]
		var zid := str(z["id"])
		var expected := int(_expected.get(zid, 1))
		var card := TidyZoneCard.new()
		card.zone_id = zid
		card.zone_label = str(z["label"])
		card.zone_color = Color(str(z["color"]))
		card.expected = expected
		card.proto = _chunk != 1.0
		card.position = rect.position
		card.size = rect.size
		card.z_index = 2
		# slot grid inside the card, below the header
		var header := 96.0
		var avail_w := rect.size.x - 30.0
		var avail_h := rect.size.y - header - 16.0
		var cols := 1
		if rect.size.y > 500.0:
			cols = 1 if expected <= 3 else 2
		elif rect.size.x >= 420.0:
			cols = clampi(expected, 1, 4)
		else:
			cols = 1 if expected == 1 else 2
		var rows: int = int(ceil(float(expected) / float(cols)))
		var pitch_x := avail_w / float(cols)
		var pitch_y := avail_h / float(rows)
		var pitch: float = min(pitch_x, pitch_y)
		var slot_size: float = min(176.0 if rect.size.y > 500.0 else 124.0, pitch * 0.88)
		card.slot_size = slot_size
		var grid_w := pitch_x * float(cols)
		var grid_h := pitch_y * float(rows)
		var start_x := 15.0 + (avail_w - grid_w) * 0.5 + pitch_x * 0.5
		var start_y := header + 8.0 + (avail_h - grid_h) * 0.5 + pitch_y * 0.5
		var centers: Array[Vector2] = []
		for k in expected:
			var cx := start_x + float(k % cols) * pitch_x
			var cy := start_y + float(k / cols) * pitch_y
			centers.append(Vector2(cx, cy))
		card.slot_centers = centers
		add_child(card)
		_zone_cards[zid] = card

func _build_items(items: Array, _zones: Array) -> void:
	var n := items.size()
	var cols := 3
	if n <= 6:
		cols = 3
	elif n <= 8:
		cols = 4
	elif n <= 16:
		cols = 4
	else:
		cols = 5
	var rows: int = int(ceil(float(n) / float(cols)))
	var cell_w := ITEM_CENTER_AREA.size.x / float(cols)
	var cell_h := ITEM_CENTER_AREA.size.y / float(rows)
	var centers: Array[Vector2] = []
	for r in rows:
		for c in cols:
			if centers.size() < n:
				centers.append(ITEM_CENTER_AREA.position + Vector2((float(c) + 0.5) * cell_w, (float(r) + 0.5) * cell_h))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(level.get("id", "tidy"))) + 31
	for i in range(centers.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := centers[i]
		centers[i] = centers[j]
		centers[j] = tmp
	var jx: float = max(0.0, (cell_w - _item_size) * 0.3)
	var jy: float = max(0.0, (cell_h - _item_size) * 0.26)
	for i in n:
		var data: Dictionary = items[i]
		var node := TextureRect.new()
		node.texture = Assets.tex(str(data["art"]))
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		node.size = Vector2(_item_size, _item_size)
		node.pivot_offset = node.size * 0.5
		node.scale = Vector2(_chunk, _chunk)
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.mouse_filter = Control.MOUSE_FILTER_STOP
		node.mouse_default_cursor_shape = Control.CURSOR_DRAG
		node.z_index = 10
		node.set_meta("data", data)
		node.set_meta("placed", false)
		var center: Vector2 = centers[i] + Vector2(rng.randf_range(-jx, jx), rng.randf_range(-jy, jy))
		var rot := rng.randf_range(-7.0, 7.0)
		node.position = center - node.size * 0.5
		node.rotation_degrees = rot
		node.gui_input.connect(_on_item_gui.bind(node))
		add_child(node)
		_item_nodes.append(node)
		_home[node] = {"center": center, "rot": rot}
	_update_tidy_progress()

func _draw_progress() -> void:
	_update_tidy_progress()

func _update_tidy_progress() -> void:
	var txt := "Tidied %d / %d" % [_placed_total, _total]
	_set_progress(txt, float(_placed_total) / float(max(1, _total)))

func _has_undo() -> bool:
	return _history.size() > 0

func _on_item_gui(event: InputEvent, node: TextureRect) -> void:
	if completed_flag or _finishing or not _can_run():
		return
	if node.get_meta("placed", false):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _drag_item != null:
			return
		_drag_item = node
		var mouse := get_local_mouse_position()
		var center: Vector2 = node.position + node.size * 0.5
		# lift the item slightly above the fingertip
		_drag_offset = center - mouse - Vector2(0, 26)
		node.z_index = 40
		node.set_meta("pre_drag_z", 10)
		var tw := node.create_tween()
		tw.set_parallel(true)
		tw.tween_property(node, "scale", Vector2(1.12 * _chunk, 1.12 * _chunk), 0.07)
		tw.tween_property(node, "rotation_degrees", 0.0, 0.07)
		Audio.play("tap", 1.15, -8.0)
		UI.haptic(8)

func _input(event: InputEvent) -> void:
	if _drag_item == null:
		return
	if not is_instance_valid(_drag_item):
		_drag_item = null
		_set_hover("")
		return
	if event is InputEventMouseMotion:
		var mouse := get_local_mouse_position()
		_drag_item.position = mouse + _drag_offset - _drag_item.size * 0.5
		_set_hover(_zone_at(mouse))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var pos := get_local_mouse_position()
		_end_drag(pos)
		get_viewport().set_input_as_handled()

## Light up whichever home is under the finger, right or wrong, so the drop target is never a guess.
func _set_hover(zid: String) -> void:
	for k in _zone_cards.keys():
		_zone_cards[k].set_hover(str(k) == zid)

func _end_drag(pointer: Vector2) -> void:
	_set_hover("")
	var node := _drag_item
	_drag_item = null
	if node == null or not is_instance_valid(node):
		return
	var data: Dictionary = node.get_meta("data")
	var zid := _zone_at(pointer)
	if zid != "" and zid == str(data["zone"]):
		_place(node, zid)
	else:
		if zid != "":
			boo_boos += 1
			Audio.play("wrong", 1.0, -6.0)
			UI.haptic(18)
			_wobble_zone(zid)
			if _proto != null:
				_proto.on_wrong()
		_bounce_home(node)

func _zone_at(pos: Vector2) -> String:
	for zid in _zone_cards.keys():
		var card: TidyZoneCard = _zone_cards[zid]
		if Rect2(card.position, card.size).has_point(pos):
			return str(zid)
	return ""

func _bounce_home(node: TextureRect) -> void:
	var h: Dictionary = _home.get(node, {"center": node.position + node.size * 0.5, "rot": 0.0})
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "position", Vector2(h["center"]) - node.size * 0.5, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "rotation_degrees", float(h["rot"]), 0.28)
	tw.tween_property(node, "scale", Vector2(_chunk, _chunk), 0.22)
	tw.chain().tween_callback(func(): node.z_index = 10)

func _wobble_zone(zid: String) -> void:
	if not _zone_cards.has(zid):
		return
	var card: TidyZoneCard = _zone_cards[zid]
	var base := card.position
	var tw := card.create_tween()
	tw.tween_property(card, "position", base + Vector2(-8, 0), 0.05)
	tw.tween_property(card, "position", base + Vector2(8, 0), 0.06)
	tw.tween_property(card, "position", base, 0.06)

func _place(node: TextureRect, zid: String) -> void:
	if node.get_meta("placed", false):
		return
	if not _zone_cards.has(zid):
		return
	var card: TidyZoneCard = _zone_cards[zid]
	var idx: int = int(_placed_count.get(zid, 0))
	if card.slot_centers.is_empty():
		return
	var slot: Vector2 = card.slot_centers[mini(idx, card.slot_centers.size() - 1)]
	var center_before: Vector2 = node.position + node.size * 0.5
	var h: Dictionary = _home.get(node, {"center": center_before, "rot": node.rotation_degrees})
	_history.append({"node": node, "zone": zid, "center": h["center"], "rot": h["rot"]})
	node.set_meta("placed", true)
	node.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_placed_count[zid] = idx + 1
	_placed_total += 1
	card.set_count(idx + 1)
	_update_tidy_progress()
	_refresh_undo()
	var s: float = (card.slot_size * 0.9) / _item_size * _chunk
	var target_pos: Vector2 = card.position + slot - node.size * 0.5
	node.z_index = 15
	if node.has_meta("place_tween"):
		var old = node.get_meta("place_tween")
		if old != null and old is Tween and old.is_valid():
			old.kill()
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "position", target_pos, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2(s, s), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "rotation_degrees", 0.0, 0.16)
	tw.chain().tween_callback(_on_place_landed.bind(node, zid, s))
	node.set_meta("place_tween", tw)

func _on_place_landed(node: TextureRect, zid: String, s: float) -> void:
	if not is_instance_valid(node) or not bool(node.get_meta("placed", false)):
		return
	var card: TidyZoneCard = _zone_cards[zid]
	var center: Vector2 = node.position + node.size * 0.5
	var fx_at := fx_pos(center)
	UI.burst(fx_at, card.zone_color.lerp(UI.VANILLA, 0.35), 10, "sparkle", 0.8)
	UI.burst(fx_at, UI.VANILLA, 5, "circle", 0.6)
	Audio.play("pop", 1.0 + min(float(_placed_total), 12.0) * 0.02, -4.0)
	UI.haptic(12)
	if _proto != null:
		_proto.on_placed(node, zid, card, _placed_total, _total)
	if _placed_total >= _total and not _finishing and not completed_flag:
		_finishing = true
		# The last item is home: stop the clock now, so the closing animation can never cost a star or time out.
		running = false
		call_deferred("_finish_tidy_soon")

func _finish_tidy_soon() -> void:
	await get_tree().create_timer(0.32 if _proto == null else CosyProto.FINISH_HOLD, true, false, true).timeout
	if _placed_total >= _total and not completed_flag:
		if _proto != null:
			_proto.end_celebration()  # keep the banner out of the "after" picture
		finish_level()
	else:
		_finishing = false
		running = true

func _hint() -> void:
	if _finishing:
		return
	var target: TextureRect = null
	for node in _item_nodes:
		if not bool(node.get_meta("placed", false)):
			target = node
			break
	if target == null:
		return
	if _drag_item == target:
		_drag_item = null
	elif _drag_item != null:
		_bounce_home(_drag_item)
		_drag_item = null
	_set_hover("")
	hints_used += 1
	Audio.play("hint", 1.0, -5.0)
	var data: Dictionary = target.get_meta("data")
	_place(target, str(data["zone"]))

func _undo() -> void:
	if _drag_item != null:
		var d := _drag_item
		_drag_item = null
		_bounce_home(d)
		_set_hover("")
	if _history.is_empty():
		return
	var e: Dictionary = _history.pop_back()
	var node: TextureRect = e["node"]
	if not is_instance_valid(node):
		_refresh_undo()
		return
	if node.has_meta("place_tween"):
		var t = node.get_meta("place_tween")
		if t != null and t is Tween and t.is_valid():
			t.kill()
	node.set_meta("placed", false)
	node.mouse_default_cursor_shape = Control.CURSOR_DRAG
	var zid := str(e["zone"])
	_placed_count[zid] = max(0, int(_placed_count.get(zid, 1)) - 1)
	_placed_total = max(0, _placed_total - 1)
	_finishing = false
	var h: Dictionary = _home.get(node, {"center": e["center"], "rot": e["rot"]})
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "position", Vector2(h["center"]) - node.size * 0.5, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "rotation_degrees", float(h["rot"]), 0.24)
	tw.tween_property(node, "scale", Vector2(_chunk, _chunk), 0.22)
	tw.chain().tween_callback(func(): node.z_index = 10)
	_zone_cards[zid].set_count(int(_placed_count[zid]))
	_update_tidy_progress()
	_refresh_undo()
	Audio.play("undo", 1.0, -4.0)
	UI.haptic(8)
