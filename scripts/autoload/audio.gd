extends Node
## All sound is generated locally (assets/audio). Respects the Sound and Music settings.

const SFX := {
	"tap": "res://assets/audio/sfx_tap.wav",
	"pop": "res://assets/audio/sfx_pop.wav",
	"wrong": "res://assets/audio/sfx_wrong.wav",
	"undo": "res://assets/audio/sfx_undo.wav",
	"hint": "res://assets/audio/sfx_hint.wav",
	"star1": "res://assets/audio/sfx_star1.wav",
	"star2": "res://assets/audio/sfx_star2.wav",
	"star3": "res://assets/audio/sfx_star3.wav",
	"win": "res://assets/audio/sfx_win.wav",
	"unlock": "res://assets/audio/sfx_unlock.wav",
	"sand_clear": "res://assets/audio/sfx_sand_clear.wav",
	"shelf_clear": "res://assets/audio/sfx_shelf_clear.wav",
	"scrub": "res://assets/audio/sfx_scrub.wav",
	"sparkle": "res://assets/audio/sfx_sparkle.wav",
	"merge": "res://assets/audio/sfx_merge.wav",
	"box": "res://assets/audio/sfx_box.wav",
	"shuffle": "res://assets/audio/sfx_shuffle.wav",
	"meow1": "res://assets/audio/sfx_meow1.wav",
	"meow2": "res://assets/audio/sfx_meow2.wav",
	"meow3": "res://assets/audio/sfx_meow3.wav",
	"purr": "res://assets/audio/sfx_purr.wav",
}
const MUSIC_PATH := "res://assets/audio/music_cozy_loop.mp3"
const SFX_VOICES := 12

var _sfx_cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -11.0
	add_child(_music)
	if ResourceLoader.exists(MUSIC_PATH):
		var st = load(MUSIC_PATH)
		if st is AudioStreamMP3:
			st.loop = true
			_music.stream = st
	Game.settings_changed.connect(_on_setting_changed)
	_apply_music()

func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "music":
		_apply_music()

func _apply_music() -> void:
	var want: bool = bool(Game.settings.get("music", true))
	if _music.stream == null:
		return
	if want:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()

func play(sfx_name: String, pitch: float = 1.0, volume_db: float = -3.0) -> void:
	if not bool(Game.settings.get("sound", true)):
		return
	if not SFX.has(sfx_name):
		return
	if not _sfx_cache.has(sfx_name):
		var path: String = SFX[sfx_name]
		if not ResourceLoader.exists(path):
			return
		_sfx_cache[sfx_name] = load(path)
	var stream = _sfx_cache.get(sfx_name)
	if stream == null:
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = volume_db
	p.play()

func play_delayed(sfx_name: String, delay: float, pitch: float = 1.0, volume_db: float = -3.0) -> void:
	var t := get_tree().create_timer(delay, true, false, true)
	t.timeout.connect(func(): play(sfx_name, pitch, volume_db))

func meow(which: String = "random") -> void:
	var name := which
	if name == "random":
		name = ["meow1", "meow2", "meow3"][randi() % 3]
	play(name, randf_range(0.96, 1.05), -1.0)

func stop_all_sfx() -> void:
	for p in _players:
		p.stop()
