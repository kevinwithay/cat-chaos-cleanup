extends Node
## Prototype capture / perf driver for the Level 53 visual-polish slice.
## Loaded by autoplay.gd for `--autoplay=proto`. Args (after `--`):
##   --proto-out=<abs dir>   where screenshots go (default res://overnight-qa-2026-12-23/prototype/shots)
##   --proto-job=shots|perf  default shots
##   --proto-cosy            enables the CosyProto layer for tidy_c06_03 (see CosyProto.wanted)
## Run with the same args with/without --proto-cosy for before/after pairs.

const LEVEL_ID := "tidy_c06_03"

var ap = null
var out_dir := ""
var job := "shots"
var _proto_on := false
var level_id := LEVEL_ID

func run(autoplay_node) -> void:
	ap = autoplay_node
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--proto-out="):
			out_dir = a.substr("--proto-out=".length())
		elif a.begins_with("--proto-job="):
			job = a.substr("--proto-job=".length())
		elif a.begins_with("--proto-level="):
			level_id = a.substr("--proto-level=".length())
		elif a == "--proto-cosy":
			_proto_on = true
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://overnight-qa-2026-12-23/prototype/shots")
	if job == "perf":
		await _run_perf()
	else:
		await _run_shots()

func _shot(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("PROTO_SHOT_SKIPPED ", name)
		return
	if img.get_width() != 1080 or img.get_height() != 1920:
		img.resize(1080, 1920, Image.INTERPOLATE_BILINEAR)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("PROTO_SHOT ", path, " proto=", _proto_on)

func _run_shots() -> void:
	await ap._wait_menu(10.0)
	await ap._wait(0.3)
	ap.app.start_level_by_id(level_id)
	await ap._wait(0.85)
	var mode = ap.app.current_mode
	print("PROTO_LEVEL id=%s proto_active=%s items=%d zones=%d" % [level_id, str(mode._chunk != 1.0), mode._item_nodes.size(), mode._zone_cards.size()])
	await _shot("01_start")
	# mid-sort: place 8 of 16, capture the juice frame then the settled counts
	var placed := 0
	for node in mode._item_nodes:
		if placed >= 8:
			break
		if bool(node.get_meta("placed", false)):
			continue
		mode._place(node, str(node.get_meta("data")["zone"]))
		placed += 1
		await ap._wait(0.17)
	await ap._wait(0.10)
	await _shot("02_mid_sort")
	await ap._wait(0.62)
	await _shot("03_mid_settled")
	# finish: place the remaining 8 quickly, capture the clear celebration, then the win overlay
	for node in mode._item_nodes:
		if bool(node.get_meta("placed", false)):
			continue
		mode._place(node, str(node.get_meta("data")["zone"]))
		await ap._wait(0.14)
	await ap._wait(0.34)
	await _shot("04_clear")
	await ap._wait_until(func(): return ap.app.win_overlay != null and is_instance_valid(ap.app.win_overlay), 6.0)
	await ap._wait(0.62)
	await _shot("05_win")
	await ap._wait(0.2)

func _sample(label: String, secs: float, tick: Callable = Callable()) -> void:
	var frames := 0
	var t0 := Time.get_ticks_usec()
	var deltas: Array[float] = []
	var proc_sum := 0.0
	var phys_sum := 0.0
	var last := t0
	while Time.get_ticks_usec() - t0 < int(secs * 1000000.0):
		if tick.is_valid():
			tick.call()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		deltas.append(float(now - last) / 1000.0)
		last = now
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS)
		phys_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		frames += 1
	var elapsed := float(Time.get_ticks_usec() - t0) / 1e6
	deltas.sort()
	var avg := elapsed / float(max(1, frames)) * 1000.0
	var p50: float = deltas[deltas.size() / 2] if deltas.size() > 0 else 0.0
	var p95: float = deltas[int(deltas.size() * 0.95)] if deltas.size() > 0 else 0.0
	var p99: float = deltas[int(deltas.size() * 0.99)] if deltas.size() > 0 else 0.0
	var mx: float = deltas[deltas.size() - 1] if deltas.size() > 0 else 0.0
	print("PROTO_PERF|%s|proto=%s|frames=%d|secs=%.2f|fps=%.1f|frame_ms_avg=%.2f|p50=%.2f|p95=%.2f|p99=%.2f|max=%.2f|process_ms=%.3f|physics_ms=%.3f|draw_calls=%.0f|prims=%.0f|static_mem_mb=%.1f|video_mem_mb=%.1f" % [
		label, str(_proto_on), frames, elapsed, float(frames) / elapsed, avg, p50, p95, p99, mx,
		proc_sum / float(max(1, frames)) * 1000.0, phys_sum / float(max(1, frames)) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])

func _run_perf() -> void:
	print("PROTO_PERF_META|proto=%s|display=%s|renderer=%s|viewport=%s|window=%s" % [str(_proto_on), DisplayServer.get_name(), str(RenderingServer.get_video_adapter_name()), str(get_viewport().get_visible_rect().size), str(DisplayServer.window_get_size())])
	await ap._wait_menu(10.0)
	await ap._wait(0.8)
	ap.app.start_level_by_id(level_id)
	await ap._wait(1.0)
	var mode = ap.app.current_mode
	print("PROTO_PERF_LEVEL id=%s proto_active=%s" % [level_id, str(mode._chunk != 1.0)])
	await _sample("idle_start", 2.5)
	# place 8 items, settle, then measure a settled mid-sort board
	var placed := 0
	for node in mode._item_nodes:
		if placed >= 8:
			break
		if bool(node.get_meta("placed", false)):
			continue
		mode._place(node, str(node.get_meta("data")["zone"]))
		placed += 1
		await ap._wait(0.06)
	await ap._wait(0.9)
	await _sample("mid_settled", 2.0)
	# one placement every 0.26 s while sampling -> measures the juice (bursts / mascot / card bump) cost
	var queue: Array = []
	for node in mode._item_nodes:
		if not bool(node.get_meta("placed", false)):
			queue.append(node)
	var state := {"i": 0, "next": Time.get_ticks_usec()}
	var tick := func():
		var now := Time.get_ticks_usec()
		if now >= int(state["next"]) and int(state["i"]) < queue.size():
			state["next"] = now + 260000
			var nd = queue[int(state["i"])]
			state["i"] = int(state["i"]) + 1
			if is_instance_valid(nd) and not bool(nd.get_meta("placed", false)):
				mode._place(nd, str(nd.get_meta("data")["zone"]))
	await _sample("burst_place_clear", 2.6, tick)
	await ap._wait_until(func(): return ap.app.win_overlay != null and is_instance_valid(ap.app.win_overlay), 6.0)
	await ap._wait(0.15)
	await _sample("win_celebration", 2.0)
