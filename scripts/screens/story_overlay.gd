extends Control
## Story page reward (after a first-time win) and Story Book reader (from menu / map / reward card).

signal next_requested
signal closed
signal book_requested

var mode := "reward"          # "reward" | "book"
var page_index := 1
var next_id := ""
var _page := 1
var _turning := false

var _dim: ColorRect
var _title_lbl: Label
var _chapter_lbl: Label
var _art: TextureRect
var _meta_lbl: Label
var _page_title: Label
var _text_lbl: Label
var _col_icon: TextureRect
var _col_cap: Label
var _col_name: Label
var _col_check: TextureRect
var _new_badge: Control
var _primary_btn: Button
var _book_btn: Button
var _prev_btn: Button
var _next_btn: Button
var _close_btn: Button

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 49
	_dim = ColorRect.new()
	_dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.74)
	_dim.position = Vector2.ZERO
	_dim.size = Vector2(UI.W, UI.H)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	var sh := ColorRect.new()
	sh.color = Color(0, 0, 0, 0.35)
	sh.position = Vector2(64, 180)
	sh.size = Vector2(972, 1520)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(54, 170)
	panel.size = Vector2(972, 1520)
	add_child(panel)

	_title_lbl = UI.label("", 40, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	_title_lbl.position = Vector2(82, 188)
	_title_lbl.size = Vector2(700, 60)
	_title_lbl.clip_text = true
	add_child(_title_lbl)
	_chapter_lbl = UI.label("", 25, UI.DUSTY, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	_chapter_lbl.position = Vector2(82, 252)
	_chapter_lbl.size = Vector2(900, 36)
	add_child(_chapter_lbl)

	# art with pixel frame
	var art_sh := ColorRect.new()
	art_sh.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.22)
	art_sh.position = Vector2(128, 316)
	art_sh.size = Vector2(840, 468)
	add_child(art_sh)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.position = Vector2(120, 308)
	_art.size = Vector2(840, 468)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

	_meta_lbl = UI.label("", 24, UI.DUSTY, 600, "Pixel")
	_meta_lbl.position = Vector2(120, 786)
	_meta_lbl.size = Vector2(840, 32)
	add_child(_meta_lbl)
	_page_title = UI.label("", 36, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	_page_title.position = Vector2(120, 822)
	_page_title.size = Vector2(840, 48)
	_page_title.clip_text = true
	add_child(_page_title)
	_text_lbl = UI.label("", 29, UI.INK, 600, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, true)
	_text_lbl.position = Vector2(120, 876)
	_text_lbl.size = Vector2(840, 160)
	_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(_text_lbl)

	# collectible card
	var ccard := UI.card(Color("#FFF0B8"))
	ccard.position = Vector2(120, 1052)
	ccard.size = Vector2(840, 144)
	ccard.z_index = 1
	add_child(ccard)
	_col_icon = UI.icon_rect("ui_star", 104)
	_col_icon.position = Vector2(138, 1072)
	_col_icon.size = Vector2(104, 104)
	_col_icon.z_index = 2
	add_child(_col_icon)
	_col_cap = UI.label("", 24, UI.DUSTY, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	_col_cap.position = Vector2(262, 1070)
	_col_cap.size = Vector2(560, 34)
	_col_cap.z_index = 2
	add_child(_col_cap)
	_col_name = UI.label("", 36, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_LEFT, false)
	_col_name.position = Vector2(260, 1102)
	_col_name.size = Vector2(600, 50)
	_col_name.z_index = 2
	add_child(_col_name)
	_col_check = UI.icon_rect("ui_check", 46)
	_col_check.position = Vector2(884, 1100)
	_col_check.size = Vector2(46, 46)
	_col_check.z_index = 2
	add_child(_col_check)

	# NEW badge (reward mode)
	_new_badge = Control.new()
	_new_badge.position = Vector2(0, 0)
	_new_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_new_badge)
	var nb := UI.card(UI.CORAL)
	nb.position = Vector2(800, 198)
	nb.size = Vector2(142, 70)
	_new_badge.add_child(nb)
	var nbl := UI.label("NEW!", 32, UI.INK, 700, "Pixel")
	nbl.position = Vector2(800, 198)
	nbl.size = Vector2(142, 64)
	_new_badge.add_child(nbl)

	if mode == "reward":
		_primary_btn = UI.button("Next Level" if next_id != "" else "Back to Map", "ui_play" if next_id != "" else "ui_home", UI.MINT, Vector2(840, 132), 48, 78)
		_primary_btn.position = Vector2(120, 1220)
		_primary_btn.pressed.connect(func(): next_requested.emit())
		add_child(_primary_btn)
		_book_btn = UI.button("Story Book", "ui_story", UI.SKY, Vector2(840, 108), 38, 64)
		_book_btn.position = Vector2(120, 1372)
		_book_btn.pressed.connect(func(): book_requested.emit())
		add_child(_book_btn)
	else:
		_prev_btn = UI.button("Prev", "ui_back", UI.BUTTER, Vector2(408, 104), 36, 62)
		_prev_btn.position = Vector2(120, 1220)
		_prev_btn.pressed.connect(_on_prev)
		add_child(_prev_btn)
		_next_btn = UI.button("Next", "ui_play", UI.BUTTER, Vector2(408, 104), 36, 62)
		_next_btn.position = Vector2(552, 1220)
		_next_btn.pressed.connect(_on_next)
		add_child(_next_btn)
		_close_btn = UI.button("Close", "ui_close", UI.FOG, Vector2(840, 108), 38, 64)
		_close_btn.position = Vector2(120, 1348)
		_close_btn.pressed.connect(func(): closed.emit())
		add_child(_close_btn)

	UI.shift_content(self, UI.v_extra() * 0.5, [_dim])
	var start := page_index if page_index >= 1 else Game.latest_story_page_index()
	if start < 1:
		start = 1
	if mode == "reward":
		if page_index >= 1 and Game.is_story_page_unlocked(page_index):
			_show_page(page_index)
		else:
			_show_locked()
		Audio.play("unlock", 1.0, -4.0)
		Audio.meow("random")
		UI.confetti(52)
		UI.haptic(22)
	else:
		if _unlocked_pages().is_empty():
			_show_locked()
		else:
			_show_page(start)

func _unlocked_pages() -> Array[int]:
	var out: Array[int] = []
	for p in Game.story_pages:
		var idx := int(p.get("index", 0))
		if Game.has_story_page(str(p.get("level_id", ""))):
			out.append(idx)
	out.sort()
	return out

func _show_locked() -> void:
	_chapter_lbl.text = "Your story starts with the first tidy room"
	_art.texture = Assets.tex("story_cover")
	_meta_lbl.text = "0 of %d pages unlocked" % Game.story_pages.size()
	_page_title.text = "No story pages yet"
	_text_lbl.text = "Finish any room for the first time to unlock its story page and a little collectible. Every 10 rooms opens a new story beat, and every page is saved on this device."
	_col_icon.texture = Assets.tex("ui_story")
	_col_cap.text = "Collectibles"
	_col_name.text = "Waiting for your first keepsake"
	_col_check.visible = false
	_title_lbl.text = Game.story_title if mode == "book" else "Story Page Unlocked!"
	_new_badge.visible = false
	if mode == "book":
		if _prev_btn != null: UI.set_btn_enabled(_prev_btn, false)
		if _next_btn != null: UI.set_btn_enabled(_next_btn, false)
	queue_redraw()

func _show_page(idx: int) -> void:
	if not Game.is_story_page_unlocked(idx):
		return
	_page = idx
	page_index = idx
	var p := Game.get_story_page(idx)
	var ch := Game.get_story_chapter(int(p.get("chapter", 1)))
	_chapter_lbl.text = "Chapter %d · %s" % [int(p.get("chapter", 1)), str(ch.get("title", ""))]
	_art.texture = Assets.tex(str(ch.get("art", "story_ch0")))
	_meta_lbl.text = "Page %d of %d  ·  Beat %d of 10  ·  Level %d" % [idx, Game.story_pages.size(), int(p.get("page_in_chapter", 1)), idx]
	_page_title.text = str(p.get("title", ""))
	_text_lbl.text = str(p.get("text", ""))
	var col: Dictionary = p.get("collectible", {})
	_col_icon.texture = Assets.tex(str(col.get("art", "ui_star")))
	_col_cap.text = "Collectible %d of %d  ·  saved on this device" % [idx, Game.story_pages.size()]
	_col_name.text = str(col.get("name", "Keepsake"))
	_col_check.visible = true
	if mode == "reward":
		_title_lbl.text = "Story Page Unlocked!"
		_new_badge.visible = true
	else:
		_title_lbl.text = "The Adventures of a Street Cat"
		_new_badge.visible = false
		var unlocked := _unlocked_pages()
		var pos := unlocked.find(idx)
		UI.set_btn_enabled(_prev_btn, pos > 0)
		UI.set_btn_enabled(_next_btn, pos >= 0 and pos < unlocked.size() - 1)
	queue_redraw()

func _on_prev() -> void:
	var unlocked := _unlocked_pages()
	var pos := unlocked.find(_page)
	if pos > 0:
		Audio.play("tap", 1.05, -5.0)
		_show_page(unlocked[pos - 1])

func _on_next() -> void:
	var unlocked := _unlocked_pages()
	var pos := unlocked.find(_page)
	if pos >= 0 and pos < unlocked.size() - 1:
		Audio.play("tap", 1.05, -5.0)
		_show_page(unlocked[pos + 1])
