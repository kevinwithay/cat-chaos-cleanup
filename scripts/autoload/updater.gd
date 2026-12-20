extends Node
## In-app updater: checks the public GitHub Releases feed for cat-chaos-cleanup, downloads the
## newest APK inside the app, then hands it to Android's package installer (via Godot's FileProvider).
## The only network use in the game is this update check/download; no analytics, no accounts.

signal check_finished(status: String, info: Dictionary)
signal update_available(release: Dictionary)
signal download_progress(ratio: float, received: int, total: int)
signal update_ready(path: String)
signal update_failed(message: String)

const REPO := "kevinwithay/cat-chaos-cleanup"
const RELEASES_URL := "https://api.github.com/repos/kevinwithay/cat-chaos-cleanup/releases?per_page=10"
const DOWNLOAD_PREFIX := "https://github.com/kevinwithay/cat-chaos-cleanup/releases/download/"
const MIN_APK_BYTES := 5000000

var status := "idle"  # idle | checking | available | downloading | ready | up_to_date | error | offline
var available: Dictionary = {}
var progress := 0.0
var downloaded_path := ""
var last_error := ""

var _check_http: HTTPRequest
var _dl_http: HTTPRequest
var _fallback_total := 0
var _check_manual := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_check_http = HTTPRequest.new()
	_check_http.timeout = 15.0
	add_child(_check_http)
	_check_http.request_completed.connect(_on_check_completed)
	_dl_http = HTTPRequest.new()
	_dl_http.timeout = 180.0
	_dl_http.download_chunk_size = 65536
	add_child(_dl_http)
	_dl_http.request_completed.connect(_on_download_completed)
	set_process(false)
	if DisplayServer.get_name() != "headless" and not ("--no-update-check" in OS.get_cmdline_user_args()):
		call_deferred("_auto_check")

func _auto_check() -> void:
	await get_tree().create_timer(1.0, true, false, true).timeout
	if bool(Game.settings.get("update_check", true)):
		check_for_update(false)

func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))

func check_for_update(manual: bool = false) -> void:
	if status == "checking" or status == "downloading":
		return
	_check_manual = manual
	status = "checking"
	last_error = ""
	var headers := ["User-Agent: CatChaosCleanup-Updater", "Accept: application/vnd.github+json"]
	var err := _check_http.request(RELEASES_URL, headers)
	if err != OK:
		_check_fail("offline", "Could not reach GitHub right now.", manual)

func _check_fail(new_status: String, message: String, manual: bool) -> void:
	status = new_status
	last_error = message
	check_finished.emit(status, {"manual": manual, "message": message})

func _on_check_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_check_fail("offline", "No connection — check again when you're online.", _check_manual)
		return
	if code == 404:
		_check_fail("offline", "Update feed not published yet.", _check_manual)
		return
	if code != 200:
		_check_fail("offline", "GitHub replied %d — try again later." % code, _check_manual)
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not (data is Array):
		_check_fail("offline", "Unexpected reply from GitHub.", _check_manual)
		return
	var rel := _pick_release(data)
	if rel.is_empty():
		status = "up_to_date"
		check_finished.emit(status, {"manual": _check_manual, "message": "You're on the newest version (%s)." % current_version(), "latest": current_version()})
		return
	if _is_newer(str(rel["version"]), current_version()):
		available = rel
		status = "available"
		progress = 0.0
		check_finished.emit(status, {"manual": _check_manual, "release": rel})
		update_available.emit(rel)
	else:
		available = {}
		status = "up_to_date"
		check_finished.emit(status, {"manual": _check_manual, "message": "You're on the newest version (%s)." % current_version(), "latest": str(rel["version"])})

func _pick_release(list: Array) -> Dictionary:
	for raw in list:
		if not (raw is Dictionary):
			continue
		var r: Dictionary = raw
		if bool(r.get("draft", false)):
			continue
		var tag := str(r.get("tag_name", ""))
		var ver := tag.trim_prefix("v").trim_prefix("V")
		if ver == "":
			ver = str(r.get("name", "")).trim_prefix("v")
		if ver == "":
			continue
		var apk := {}
		var assets = r.get("assets", [])
		if assets is Array:
			for a in assets:
				if a is Dictionary and str(a.get("name", "")).to_lower().ends_with(".apk"):
					apk = a
					break
		if apk.is_empty():
			continue
		var url := str(apk.get("browser_download_url", ""))
		if not url.begins_with(DOWNLOAD_PREFIX):
			continue
		return {
			"version": ver, "tag": tag, "name": str(r.get("name", "Cat Chaos Cleanup " + ver)),
			"notes": str(r.get("body", "")), "page_url": str(r.get("html_url", "")),
			"apk_url": url, "size": int(apk.get("size", 0)), "published_at": str(r.get("published_at", "")),
		}
	return {}

func _parse_ver(v: String) -> Dictionary:
	var s := v.strip_edges().trim_prefix("v").trim_prefix("V")
	var main := s
	var suffix := ""
	var dash := s.find("-")
	if dash >= 0:
		main = s.substr(0, dash)
		suffix = s.substr(dash + 1)
	var parts := main.split(".")
	var nums: Array[int] = [0, 0, 0]
	for i in 3:
		if i < parts.size() and parts[i].is_valid_int():
			nums[i] = int(parts[i])
	return {"nums": nums, "suffix": suffix}

func _is_newer(latest: String, current: String) -> bool:
	var a := _parse_ver(latest)
	var b := _parse_ver(current)
	var an: Array = a["nums"]
	var bn: Array = b["nums"]
	for i in 3:
		if int(an[i]) != int(bn[i]):
			return int(an[i]) > int(bn[i])
	var asuf := str(a["suffix"])
	var bsuf := str(b["suffix"])
	if asuf == bsuf:
		return false
	if bsuf == "":
		# current is a full release; a prerelease with the same numbers is not newer
		return false
	if asuf == "":
		return true
	return asuf > bsuf

func download_and_install() -> void:
	if available.is_empty():
		return
	if status == "downloading":
		return
	var url := str(available.get("apk_url", ""))
	if not url.begins_with(DOWNLOAD_PREFIX):
		_fail("This update link looks wrong. Please try again later.")
		return
	var dir := "user://updates"
	var abs_dir := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var fname := "CatChaosCleanup-%s.apk" % str(available.get("version", "update")).replace("/", "_")
	downloaded_path = abs_dir.path_join(fname)
	if FileAccess.file_exists(downloaded_path):
		DirAccess.remove_absolute(downloaded_path)
	_fallback_total = int(available.get("size", 0))
	progress = 0.0
	last_error = ""
	status = "downloading"
	_dl_http.download_file = downloaded_path
	set_process(true)
	var err := _dl_http.request(url, ["User-Agent: CatChaosCleanup-Updater"])
	if err != OK:
		set_process(false)
		_fail("Could not start the download. Check your connection and try again.")

func _fail(message: String) -> void:
	status = "error"
	last_error = message
	set_process(false)
	update_failed.emit(message)

func _process(_delta: float) -> void:
	if status != "downloading" or _dl_http == null:
		return
	var got := _dl_http.get_downloaded_bytes()
	var total := _dl_http.get_body_size()
	if total <= 0:
		total = _fallback_total
	if total > 0:
		progress = clampf(float(got) / float(total), 0.0, 1.0)
	download_progress.emit(progress, got, total)

func _on_download_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	set_process(false)
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("Download didn't finish. Check your connection and try again.")
		return
	if code != 200 and code != 206:
		_fail("GitHub couldn't send the update (code %d)." % code)
		return
	if not FileAccess.file_exists(downloaded_path):
		_fail("The update file didn't save. Please try again.")
		return
	var size := 0
	var f := FileAccess.open(downloaded_path, FileAccess.READ)
	if f != null:
		size = f.get_length()
		f.close()
	if size < MIN_APK_BYTES:
		_fail("The update file was incomplete. Please try again.")
		return
	progress = 1.0
	status = "ready"
	download_progress.emit(1.0, size, size)
	update_ready.emit(downloaded_path)
	install_downloaded()

func install_downloaded() -> void:
	if downloaded_path == "" or not FileAccess.file_exists(downloaded_path):
		return
	if OS.get_name() == "Android":
		# Absolute paths are routed through Godot's FileProvider, which gives the installer read access.
		var err := OS.shell_open(downloaded_path)
		if err != OK:
			var page := str(available.get("page_url", ""))
			if page != "":
				OS.shell_open(page)
	else:
		var page2 := str(available.get("page_url", ""))
		if page2 != "":
			OS.shell_open(page2)
