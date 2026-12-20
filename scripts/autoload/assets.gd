extends Node
## Asset resolver. Reads assets/asset_manifest.json and always serves the `active` path,
## falling back to the placeholder if the active file is missing.

var manifest: Dictionary = {}
var entries: Dictionary = {}
var _cache: Dictionary = {}

func _ready() -> void:
	var f := FileAccess.open("res://assets/asset_manifest.json", FileAccess.READ)
	if f == null:
		push_error("asset_manifest.json is missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		manifest = parsed
		entries = manifest.get("entries", {})
	else:
		push_error("asset_manifest.json could not be parsed")

func tex(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var path := ""
	if entries.has(id):
		var e: Dictionary = entries[id]
		path = str(e.get("active", ""))
		if path == "" or not ResourceLoader.exists(path):
			path = str(e.get("placeholder", ""))
		if (path == "" or not ResourceLoader.exists(path)) and str(e.get("gemini", "")) != "":
			path = str(e.get("gemini", ""))
	if path != "" and ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			_cache[id] = res
			return res
	# Loud but safe fallback so a missing file never crashes a level.
	push_warning("Missing asset: %s" % id)
	var fallback := _fallback_tex()
	_cache[id] = fallback
	return fallback

func _fallback_tex() -> Texture2D:
	if not _cache.has("__fallback"):
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color("#FF8FA3"))
		_cache["__fallback"] = ImageTexture.create_from_image(img)
	return _cache["__fallback"]

func entry(id: String) -> Dictionary:
	return entries.get(id, {})

func status(id: String) -> String:
	return str(entries.get(id, {}).get("status", "missing"))
