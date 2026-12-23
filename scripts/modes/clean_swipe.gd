class_name CleanSwipe
extends BaseMode
## Clean Swipe: rub procedural mud/soap/dust blobs off a pixel object with one finger.
## Percent clean is weighted by blob size; foam particles and bubbles confirm the scrub.

var stage_pos := Vector2(90, 318)
const STAGE_SIZE := 900.0
const TARGET_DEFAULT := 0.95

var canvas: CleanCanvas
var _undo_stack: Array = []
var _target := 0.95
var _finishing := false
var _last_progress := 0.0
var _scrub_sfx_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _kind_colors := {"mud": Color("#8B5A36"), "soap": Color("#DDF2FF"), "dust": Color("#C9B8AE"), "leaf": Color("#6E9A52")}

func _mode_setup() -> void:
	var c: Dictionary = level.get("config", {})
	if str(level.get("id", "")) == "clean_bathroom" or str(c.get("object_art", "")) == "clean_bathroom":
		bg_top = Color("#B9E2FF")
		bg_bottom = Color("#7CC7FF")
		bg_accent = UI.PEACH
	else:
		bg_top = Color("#B9F0DA")
		bg_bottom = Color("#7FD8C4")
		bg_accent = UI.SKY
	progress_color = UI.MINT
	if not show_tips():
		stage_pos.y = 420.0
	ba_fit = true
	_target = float(c.get("target", TARGET_DEFAULT))
	_rng.seed = hash(str(level.get("id", "clean"))) + 5

func _get_ba_rect() -> Rect2:
	return Rect2(stage_pos.x, stage_pos.y, STAGE_SIZE, STAGE_SIZE)

func build_mode() -> void:
	var stage_rect := Rect2(stage_pos.x, stage_pos.y, STAGE_SIZE, STAGE_SIZE)
	# pixel shadow + stage background
	var sh := ColorRect.new()
	sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.24)
	sh.position = stage_rect.position + Vector2(10, 10)
	sh.size = stage_rect.size
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.z_index = 0
	add_child(sh)
	var stage_col := Color(str(cfg.get("bg", "#DDEFFF"))).lerp(UI.VANILLA, 0.35)
	var bg := UI.card(stage_col)
	bg.position = stage_rect.position
	bg.size = stage_rect.size
	bg.z_index = 0
	add_child(bg)
	# decorations in the stage corners (pixel bubbles)
	for d in [[70, 90, 26], [820, 110, 34], [110, 800, 22], [810, 790, 20]]:
		var bub := UI.icon_rect("ui_star", int(d[2]))
		bub.position = stage_rect.position + Vector2(float(d[0]), float(d[1]))
		bub.size = Vector2(float(d[2]), float(d[2]))
		bub.modulate = Color(1, 1, 1, 0.5)
		bub.z_index = 1
		add_child(bub)
	# clean object art (transparent hi-bit PNG)
	var obj := TextureRect.new()
	obj.texture = Assets.tex(str(cfg.get("object_art", "clean_helmet")))
	obj.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	obj.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	obj.position = stage_rect.position
	obj.size = stage_rect.size
	obj.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj.z_index = 2
	add_child(obj)
	# dirt canvas
	canvas = CleanCanvas.new()
	canvas.position = stage_rect.position
	canvas.size = stage_rect.size
	canvas.z_index = 3
	add_child(canvas)
	canvas.setup(int(cfg.get("seed", 11)), int(cfg.get("blob_count", 30)), cfg.get("rect", [0.22, 0.25, 0.56, 0.48]), cfg.get("blob_kinds", ["mud", "soap", "dust"]))
	canvas.changed.connect(_on_canvas_changed)
	canvas.stroke_started.connect(_on_stroke_started)
	canvas.stroke_ended.connect(_on_stroke_ended)
	canvas.blob_popped.connect(_on_blob_popped)
	_build_below_stage()
	_update_progress_from_canvas()

func _build_below_stage() -> void:
	var top := int(stage_pos.y + STAGE_SIZE + 36.0)
	# coach card
	var card := UI.card(UI.CREAM)
	card.position = Vector2(56, top)
	card.size = Vector2(968, 164)
	card.z_index = 4
	add_child(card)
	var icon := UI.icon_rect("ui_mode_clean", 100)
	icon.position = Vector2(80, top + 32)
	icon.size = Vector2(100, 100)
	icon.z_index = 5
	add_child(icon)
	var coach := UI.label(str(level.get("coach", "Rub the dirt away with your finger!")), 31, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, true)
	coach.position = Vector2(200, top + 14)
	coach.size = Vector2(786, 136)
	coach.z_index = 5
	add_child(coach)
	if not show_tips():
		return
	# how-to chips
	var tips := [["ui_hand", "Rub the dirt"], ["ui_mode_clean", "Foam = clean"], ["ui_star", "Shine it up!"]]
	var cw := (960.0 - 28.0) / 3.0
	var ty := top + 192.0
	if ty + 172.0 > 1846.0:
		ty = 1846.0 - 172.0
	for i in 3:
		var tc := UI.card([Color("#FFE7A8"), Color("#B9F0DA"), Color("#FFC4CF")][i].lerp(UI.VANILLA, 0.25))
		tc.position = Vector2(60.0 + float(i) * (cw + 14.0), float(ty))
		tc.size = Vector2(cw, 172)
		tc.z_index = 4
		add_child(tc)
		var ti := UI.icon_rect(str(tips[i][0]), 70)
		ti.position = Vector2(tc.position.x + (cw - 70.0) * 0.5, float(ty) + 16.0)
		ti.size = Vector2(70, 70)
		ti.z_index = 5
		add_child(ti)
		var tl := UI.label(str(tips[i][1]), 28, UI.INK, 600, "Display")
		tl.position = Vector2(tc.position.x + 6.0, float(ty) + 96.0)
		tl.size = Vector2(cw - 12.0, 54)
		tl.z_index = 5
		add_child(tl)

func _process(delta: float) -> void:
	super._process(delta)
	if _finishing:
		return
	if canvas != null and canvas.is_scrubbing():
		_scrub_sfx_timer -= delta
		if _scrub_sfx_timer <= 0.0:
			_scrub_sfx_timer = 0.17
			Audio.play("scrub", _rng.randf_range(0.9, 1.14), -7.0)

func _update_progress_from_canvas() -> void:
	if canvas == null:
		return
	_last_progress = canvas.progress()
	var pct := int(round(_last_progress * 100.0))
	_set_progress("Clean %d%%" % pct, _last_progress)

func _on_canvas_changed() -> void:
	if _finishing or completed_flag:
		return
	_update_progress_from_canvas()
	if canvas.progress() >= _target:
		_finish_cleaning()

func _on_stroke_started() -> void:
	if _finishing or completed_flag:
		return
	_undo_stack.append(canvas.snapshot())
	if _undo_stack.size() > 16:
		_undo_stack.pop_front()
	_refresh_undo()

func _on_stroke_ended() -> void:
	if _finishing or completed_flag:
		return
	# if the stroke did not change the clean percentage, drop its snapshot
	if not _undo_stack.is_empty() and canvas.progress() <= _last_progress + 0.0001:
		if _undo_stack.size() > 0:
			var snap = _undo_stack.back()
			# only pop when the top snapshot still matches the current state (no cleaning happened)
			if snap is PackedFloat32Array and _snapshots_equal(snap, canvas.snapshot()):
				_undo_stack.pop_back()
	_refresh_undo()

func _snapshots_equal(a: PackedFloat32Array, b: PackedFloat32Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if absf(a[i] - b[i]) > 0.0001:
			return false
	return true

func _has_undo() -> bool:
	return _undo_stack.size() > 0 and not _finishing and not completed_flag

func _on_blob_popped(world_pos: Vector2, kind: String) -> void:
	if completed_flag and _finishing:
		# still show sparkles during final rinse, but keep audio gentle
		pass
	var col: Color = _kind_colors.get(kind, Color("#FFE39A"))
	if kind == "soap":
		UI.burst(world_pos, Color("#FFFDF8"), 10, "foam", 0.9)
		UI.burst(world_pos, UI.SKY, 5, "circle", 0.7)
	else:
		UI.burst(world_pos, col, 10, "circle", 0.85)
		UI.burst(world_pos, col.lerp(UI.VANILLA, 0.45), 5, "sparkle", 0.7)
	var pitch := 1.08 + fposmod(world_pos.x + world_pos.y, 90.0) / 300.0
	Audio.play("pop", pitch, -6.0)
	UI.haptic(10)

func _finish_cleaning() -> void:
	if _finishing or completed_flag:
		return
	_finishing = true
	canvas.set_enabled(false)
	_set_progress("Sparkling clean! 100%", 1.0)
	Audio.play("sparkle", 1.0, -3.0)
	# final rinse: pop the last few specks with bubbles
	canvas.magic_clean(Vector2(STAGE_SIZE * 0.5, STAGE_SIZE * 0.5), 2000.0)
	var sparkle_at := fx_pos(stage_pos + Vector2(450, 450))
	UI.burst(sparkle_at, UI.GOLD, 28, "sparkle", 1.15)
	UI.burst(sparkle_at, UI.VANILLA, 18, "foam", 1.0)
	UI.haptic(30)
	_refresh_undo()
	await get_tree().create_timer(0.42, true, false, true).timeout
	finish_level()

func _hint() -> void:
	if _finishing:
		return
	var best: Dictionary = {}
	var best_score := -1.0
	for b in canvas.blobs:
		var hp := float(b["hp"])
		if hp <= 0.0:
			continue
		var score := float(b["weight"]) * hp
		if score > best_score:
			best_score = score
			best = b
	if best.is_empty():
		_finish_cleaning()
		return
	_undo_stack.append(canvas.snapshot())
	if _undo_stack.size() > 16:
		_undo_stack.pop_front()
	hints_used += 1
	Audio.play("hint", 1.0, -5.0)
	canvas.magic_clean(best["pos"], 175.0)
	_refresh_undo()
	_update_progress_from_canvas()

func _undo() -> void:
	if _finishing or _undo_stack.is_empty():
		return
	var snap = _undo_stack.pop_back()
	if snap is PackedFloat32Array:
		canvas.restore(snap)
	_refresh_undo()
	_update_progress_from_canvas()
	Audio.play("undo", 1.0, -4.0)
	UI.haptic(8)
