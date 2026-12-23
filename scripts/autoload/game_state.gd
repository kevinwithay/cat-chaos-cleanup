extends Node
## Local-only save data, progression, settings and seeded daily challenge.

signal settings_changed(key: String, value: Variant)

const SAVE_VERSION := 2

var save_path := "user://cat_chaos_save.json"
var backup_path := "user://cat_chaos_save.backup.json"

## Playtest tools stay hidden from players: tap the version line in Settings 7 times, or launch with --debug-menu.
var debug_tools := false

var data: Dictionary = {}
var settings: Dictionary = {}
var daily: Dictionary = {}
var stars: Dictionary = {}

var _doc: Dictionary = {}
var levels: Array = []
var chapters: Array = []
var daily_pools: Array = []
var story_title := "The Adventures of a Street Cat"
var story_chapters: Array = []
var story_pages: Array = []
var _story_doc: Dictionary = {}
var level_index: Dictionary = {}
var chapter_index: Dictionary = {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--test-save" in args:
		save_path = "user://cat_chaos_selftest_save.json"
		backup_path = "user://cat_chaos_selftest_save.backup.json"
	# Separate save per parallel test shard.
	for a in args:
		if a.begins_with("--save-tag="):
			var tag := a.substr("--save-tag=".length()).validate_filename()
			save_path = "user://cat_chaos_selftest_%s.json" % tag
			backup_path = "user://cat_chaos_selftest_%s.backup.json" % tag
	if "--fresh-save" in args:
		_delete_save_files()
	_load_levels()
	_load_save()
	debug_tools = "--debug-menu" in args
	set_process(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if not data.is_empty():
			save_game()

# ---------------------------------------------------------------- data
func _load_levels() -> void:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	if f == null:
		push_error("data/levels.json is missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_error("data/levels.json could not be parsed")
		return
	_doc = parsed
	levels = _doc.get("levels", [])
	chapters = _doc.get("chapters", [])
	daily_pools = _doc.get("daily_pools", [])
	story_title = str(_doc.get("story_title", "The Adventures of a Street Cat"))
	_load_story()
	level_index.clear()
	for i in levels.size():
		level_index[str(levels[i]["id"])] = i
	chapter_index.clear()
	for i in chapters.size():
		chapter_index[str(chapters[i]["id"])] = i

func _load_story() -> void:
	var f := FileAccess.open("res://data/story.json", FileAccess.READ)
	if f == null:
		push_warning("data/story.json is missing")
		story_chapters = []; story_pages = []
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_warning("data/story.json could not be parsed")
		return
	_story_doc = parsed
	story_title = str(parsed.get("title", story_title))
	story_chapters = parsed.get("chapters", [])
	story_pages = parsed.get("pages", [])

func get_story_page(page_index: int) -> Dictionary:
	if page_index >= 1 and page_index <= story_pages.size():
		return story_pages[page_index - 1]
	return {}

func get_story_chapter(chapter_index_1: int) -> Dictionary:
	if chapter_index_1 >= 1 and chapter_index_1 <= story_chapters.size():
		return story_chapters[chapter_index_1 - 1]
	return {}

func has_story_page(level_id: String) -> bool:
	return bool(data.get("story_pages", {}).get(level_id, false))

func total_story_pages() -> int:
	var n := 0
	for k in data.get("story_pages", {}).keys():
		if bool(data["story_pages"][k]):
			n += 1
	return n

func total_collectibles() -> int:
	var n := 0
	for k in data.get("collectibles", {}).keys():
		if bool(data["collectibles"][k]):
			n += 1
	return n

func latest_story_page_index() -> int:
	for i in range(story_pages.size() - 1, -1, -1):
		if has_story_page(str(story_pages[i].get("level_id", ""))):
			return int(story_pages[i].get("index", i + 1))
	return 0

func is_story_page_unlocked(page_index: int) -> bool:
	var p := get_story_page(page_index)
	return (not p.is_empty()) and has_story_page(str(p["level_id"]))

func get_level(id: String) -> Dictionary:
	if level_index.has(id):
		return levels[int(level_index[id])]
	return {}

func level_number(id: String) -> int:
	if level_index.has(id):
		return int(level_index[id]) + 1
	return 0

func next_level_id(id: String) -> String:
	if not level_index.has(id):
		return ""
	var i := int(level_index[id])
	if i + 1 < levels.size():
		return str(levels[i + 1]["id"])
	return ""

func chapter_level_ids(chapter_id: String) -> Array:
	var out: Array = []
	for lv in levels:
		if str(lv.get("chapter", "")) == chapter_id:
			out.append(str(lv["id"]))
	return out

func chapter_position(level_id: String) -> int:
	for ch in chapters:
		var arr := chapter_level_ids(str(ch["id"]))
		for i in arr.size():
			if arr[i] == level_id:
				return i
	return 0

# ---------------------------------------------------------------- save / load
func _default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"stars": {},
		"settings": {"sound": true, "music": true, "haptics": true, "left_hand": false, "update_check": true},
		"daily": {"last_completed": "", "streak": 0, "best_streak": 0, "history": {}},
		"story_pages": {}, "collectibles": {},
		"intro_seen": false,
	}

func _delete_save_files() -> void:
	for p in [save_path, backup_path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _load_save() -> void:
	var loaded = _read_json(save_path)
	if not (loaded is Dictionary):
		loaded = _read_json(backup_path)
	if not (loaded is Dictionary):
		loaded = _default_data()
	data = _normalize(loaded)
	_apply_data_refs()
	save_game()

func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed

# Type guards for save values: wrong-typed entries must never crash normalization or lose the rest of the save.
func _save_int(v: Variant, fallback: int = 0) -> int:
	if v is int or v is float:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return int(v)
	return fallback

func _save_flag(v: Variant) -> bool:
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	return false

## Unknown level ids are dropped, unless the level list itself failed to load (then keep everything).
func _known_level(id: String) -> bool:
	return level_index.is_empty() or level_index.has(id)

func _normalize(raw: Dictionary) -> Dictionary:
	var d := _default_data()
	d["version"] = SAVE_VERSION
	if raw.get("stars") is Dictionary:
		for k in raw["stars"].keys():
			var v := _save_int(raw["stars"][k])
			if v > 0:
				d["stars"][str(k)] = clampi(v, 1, 3)
	if raw.get("settings") is Dictionary:
		var rs: Dictionary = raw["settings"]
		for k in d["settings"].keys():
			if rs.has(k):
				var sv = rs[k]
				# Type guard: a wrong-typed value (e.g. a string) must never
				# crash normalization; it falls back to the default instead.
				if sv is bool:
					d["settings"][k] = sv
				elif sv is int or sv is float:
					d["settings"][k] = sv != 0
				# anything else keeps the default
	if raw.get("daily") is Dictionary:
		var rd: Dictionary = raw["daily"]
		d["daily"]["last_completed"] = rd["last_completed"] if rd.get("last_completed") is String else ""
		d["daily"]["streak"] = maxi(0, _save_int(rd.get("streak", 0)))
		d["daily"]["best_streak"] = maxi(0, _save_int(rd.get("best_streak", 0)))
		if rd.get("history") is Dictionary:
			for k in rd["history"].keys():
				var hv := _save_int(rd["history"][k])
				if hv > 0:
					d["daily"]["history"][str(k)] = clampi(hv, 1, 3)
	if raw.get("story_pages") is Dictionary:
		for k in raw["story_pages"].keys():
			if _known_level(str(k)) and _save_flag(raw["story_pages"][k]): d["story_pages"][str(k)] = true
	if raw.get("collectibles") is Dictionary:
		for k in raw["collectibles"].keys():
			if _known_level(str(k)) and _save_flag(raw["collectibles"][k]): d["collectibles"][str(k)] = true
	# Migration: anyone with saved stars from an older build already earned that story page + collectible.
	for k in d["stars"].keys():
		if level_index.has(str(k)):
			d["story_pages"][str(k)] = true
			d["collectibles"][str(k)] = true
	d["intro_seen"] = _save_flag(raw.get("intro_seen", false))
	return d

func _apply_data_refs() -> void:
	settings = data["settings"]
	daily = data["daily"]
	stars = data["stars"]
	# If the levels file changed, keep only known ids for progress math (unknown ids stay harmless).
	for k in stars.keys():
		if not _known_level(str(k)):
			stars.erase(k)

func _apply_loaded(loaded: Dictionary) -> void:
	data = _normalize(loaded)
	_apply_data_refs()

func save_game() -> void:
	if data.is_empty():
		return
	if FileAccess.file_exists(save_path):
		var old_text := FileAccess.get_file_as_string(save_path)
		# Rotation guard: only move a parseable save into the backup slot.
		# A corrupt/truncated main save must never overwrite a good backup.
		if old_text != "" and JSON.parse_string(old_text) is Dictionary:
			var b := FileAccess.open(backup_path, FileAccess.WRITE)
			if b != null:
				b.store_string(old_text)
				b.close()
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write save file: %s" % save_path)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

# Used by the self-test to prove save -> reload persistence.
func reload_save_from_disk() -> void:
	var loaded = _read_json(save_path)
	if loaded is Dictionary:
		_apply_loaded(loaded)

# ---------------------------------------------------------------- settings
func set_setting(key: String, value: bool) -> void:
	if not settings.has(key):
		return
	settings[key] = value
	save_game()
	settings_changed.emit(key, value)

func toggle_setting(key: String) -> bool:
	var v := not bool(settings.get(key, false))
	set_setting(key, v)
	return v

# ---------------------------------------------------------------- progression
func stars_for(id: String) -> int:
	return int(stars.get(id, 0))

func total_stars() -> int:
	var total := 0
	for lv in levels:
		total += int(stars.get(str(lv["id"]), 0))
	return total

func max_stars() -> int:
	return levels.size() * 3

func is_unlocked(id: String) -> bool:
	if not level_index.has(id):
		return false
	if stars_for(id) >= 1:
		return true
	var idx := int(level_index[id])
	if idx == 0:
		return true
	var prev_id := str(levels[idx - 1]["id"])
	return stars_for(prev_id) >= 1

func is_completed(id: String) -> bool:
	return stars_for(id) >= 1

func current_level_id() -> String:
	for lv in levels:
		var id := str(lv["id"])
		if stars_for(id) == 0 and is_unlocked(id):
			return id
	if levels.size() > 0:
		# everything done: point at the last level
		return str(levels[levels.size() - 1]["id"])
	return ""

func chapter_id_of(level_id: String) -> String:
	var lv := get_level(level_id)
	return str(lv.get("chapter", ""))

func complete_level(level: Dictionary, stars_earned: int, _info: Dictionary = {}) -> Dictionary:
	var earned := clampi(stars_earned, 1, 3)
	var res := {
		"best": earned, "improved": false, "unlocked_next": false, "next_id": "",
		"daily_new": false, "streak": int(daily.get("streak", 0)), "daily_done": false,
	}
	if bool(level.get("is_daily", false)):
		var dstr := str(level.get("daily_date", today_str()))
		var first_today: bool = str(daily.get("last_completed", "")) != dstr
		var hist: Dictionary = daily["history"]
		var prev_best := int(hist.get(dstr, 0))
		hist[dstr] = max(prev_best, earned)
		if first_today:
			var last := str(daily.get("last_completed", ""))
			if last != "" and _is_yesterday(last, dstr):
				daily["streak"] = int(daily.get("streak", 0)) + 1
			else:
				daily["streak"] = 1
			daily["last_completed"] = dstr
			daily["best_streak"] = max(int(daily.get("best_streak", 0)), int(daily.get("streak", 1)))
			res["daily_new"] = true
		# keep the history compact
		if hist.size() > 90:
			var keys := hist.keys()
			keys.sort()
			while keys.size() > 90:
				hist.erase(keys[0])
				keys.pop_front()
		res["best"] = int(hist[dstr])
		res["streak"] = int(daily.get("streak", 0))
		res["daily_done"] = true
	else:
		var id := str(level.get("id", ""))
		var old := stars_for(id)
		if earned > old:
			stars[id] = earned
			res["improved"] = true
		res["best"] = stars_for(id)
		res["new_story"] = false
		res["story_page"] = int(level.get("index", 0))
		res["collectible_id"] = "col_%03d" % int(level.get("index", 0))
		if old == 0 and earned >= 1:
			var pages: Dictionary = data["story_pages"]
			var cols: Dictionary = data["collectibles"]
			if not bool(pages.get(id, false)) or not bool(cols.get(id, false)):
				pages[id] = true
				cols[id] = true
				res["new_story"] = true
		var nid := str(level.get("next", ""))
		res["next_id"] = nid
		if old == 0 and earned >= 1 and nid != "":
			res["unlocked_next"] = true
	save_game()
	return res

# ---------------------------------------------------------------- dates + daily
func today_str() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]

func _date_to_unix(dstr: String) -> int:
	var parts := dstr.split("-")
	if parts.size() != 3:
		return 0
	return int(Time.get_unix_time_from_datetime_dict({
		"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]),
		"hour": 12, "minute": 0, "second": 0,
	}))

func _is_yesterday(last: String, today: String) -> bool:
	return _date_to_unix(today) - _date_to_unix(last) == 86400

func daily_done_today() -> bool:
	return str(daily.get("last_completed", "")) == today_str()

func daily_stars_for(date_str: String) -> int:
	var hist: Dictionary = daily.get("history", {})
	return int(hist.get(date_str, 0))

func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

func get_daily_challenge(date_str: String = "") -> Dictionary:
	var d := date_str if date_str != "" else today_str()
	var parts := d.split("-")
	var seed_num: int = 7919
	if parts.size() == 3:
		seed_num = int(parts[0]) * 10000 + int(parts[1]) * 100 + int(parts[2])
		seed_num = seed_num * 31 + 17
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_num
	if daily_pools.is_empty():
		return {}
	var pool: Dictionary = daily_pools[rng.randi_range(0, daily_pools.size() - 1)]
	var zones: Array = pool["zones"].duplicate(true)
	_shuffle(zones, rng)
	zones = zones.slice(0, 3)
	var items: Array = []
	for zone in zones:
		var z_id := str(zone["id"])
		var candidates: Array = []
		for it in pool["items"]:
			if str(it["zone"]) == z_id:
				candidates.append(it)
		_shuffle(candidates, rng)
		var take: int = min(3, candidates.size())
		for k in take:
			items.append({"art": str(candidates[k]["art"]), "label": str(candidates[k]["label"]), "zone": z_id})
	_shuffle(items, rng)
	return {
		"id": "daily_" + d, "mode": "tidy", "mode_name": "Daily Tidy", "title": "Daily Tidy",
		"room": "Daily Challenge", "par_time": 35, "time_limit": 50,
		"coach": "Today's surprise tidy from the %s! Beat the clock and drag each thing home." % str(pool["name"]),
		"index": 0, "chapter": "daily", "is_daily": true, "daily_date": d,
		"daily_pool": str(pool["name"]), "next": "",
		"config": {"bg": str(pool["bg"]), "theme": str(pool["theme"]), "zones": zones, "items": items},
	}

# ---------------------------------------------------------------- debug menu helpers
func debug_unlock_all() -> void:
	for lv in levels:
		var id := str(lv["id"])
		if stars_for(id) < 1:
			stars[id] = 1
	save_game()

func debug_give_all_stars() -> void:
	for lv in levels:
		stars[str(lv["id"])] = 3
	save_game()

func debug_lock_all() -> void:
	stars.clear()
	save_game()

func debug_reset_progress() -> void:
	stars.clear()
	daily = {"last_completed": "", "streak": 0, "best_streak": 0, "history": {}}
	data["daily"] = daily
	data["stars"] = stars
	data["story_pages"] = {}
	data["collectibles"] = {}
	save_game()
