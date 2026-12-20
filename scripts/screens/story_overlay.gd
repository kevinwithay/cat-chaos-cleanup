extends Control
## Story page reward (after a first-time win) and Story Book reader (from menu / map / reward card).
## Each chapter has its own paper tint, accent, sticker, washi tape and corner motif so the
## 10 story beats feel like different scrapbook chapters instead of one repeated template.

signal next_requested
signal closed
signal book_requested

const PANEL_X := 44.0
const PANEL_Y := 150.0
const PANEL_W := 992.0
const PANEL_H := 1630.0

var mode := "reward"          # "reward" | "book"
var page_index := 1
var next_id := ""
var _page := 1
var _turning := false
var _first_show := true
var _theme: Dictionary = {}

var _dim: ColorRect
var _panel: Card
var _decor: Control
var _title_lbl: Label
var _chapter_lbl: Label
var _art_border: Card
var _art: TextureRect
var _meta_lbl: Label
var _page_title: Label
var _text_card: Card
var _text_lbl: Label
var _art_shadow: Panel
var _tape_a: Panel
var _tape_b: Panel
var _sticker_bg: Panel
var _sticker_icon: TextureRect
var _col_card: Card
var _col_icon: TextureRect
var _col_icon_bg: Panel
var _col_cap: Label
var _col_name: Label
var _col_check: TextureRect
var _new_badge: Control
var _primary_btn: Button
var _book_btn: Button
var _prev_btn: Button
var _next_btn: Button
var _close_btn: Button
var _progress_ctl: Control
var _progress_ratio := 0.0
var _progress_title := ""
var _progress_sub := ""
var _progress_chapter_page := 0
var _progress_chapter_unlocked := 0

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

	_panel = UI.card(UI.CREAM)
	_panel.position = Vector2(PANEL_X, PANEL_Y)
	_panel.size = Vector2(PANEL_W, PANEL_H)
	add_child(_panel)

	# chapter-themed decorative layer drawn on the paper, under all content
	_decor = Control.new()
	_decor.position = Vector2.ZERO
	_decor.size = Vector2(UI.W, UI.H)
	_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decor.draw.connect(_draw_decor)
	add_child(_decor)

	_title_lbl = UI.label("", 42, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	_title_lbl.position = Vector2(PANEL_X + 28.0, PANEL_Y + 14.0)
	_title_lbl.size = Vector2(716, 62)
	_title_lbl.clip_text = true
	add_child(_title_lbl)
	_chapter_lbl = UI.label("", 26, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	_chapter_lbl.position = Vector2(PANEL_X + 30.0, PANEL_Y + 76.0)
	_chapter_lbl.size = Vector2(820, 38)
	add_child(_chapter_lbl)

	# art with a rounded polaroid frame, washi tape and a chapter sticker
	_art_shadow = Panel.new()
	_art_shadow.position = Vector2(118, PANEL_Y + 148.0)
	_art_shadow.size = Vector2(852, 478)
	_art_shadow.add_theme_stylebox_override("panel", UI.flat_style(Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.16), 28, 0, Color.TRANSPARENT, 14, Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.18), Vector2(0, 8)))
	_art_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art_shadow)

	_art_border = UI.card(UI.VANILLA)
	_art_border.position = Vector2(110, PANEL_Y + 134.0)
	_art_border.size = Vector2(860, 482)
	add_child(_art_border)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.position = Vector2(120, PANEL_Y + 144.0)
	_art.size = Vector2(840, 462)
	_art.clip_contents = true
	_art.pivot_offset = _art.size * 0.5
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

	_tape_a = Panel.new()
	_tape_a.position = Vector2(104, PANEL_Y + 122.0)
	_tape_a.size = Vector2(112, 30)
	_tape_a.pivot_offset = Vector2(56, 15)
	_tape_a.rotation = -0.24
	_tape_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tape_a)
	_tape_b = Panel.new()
	_tape_b.position = Vector2(866, PANEL_Y + 124.0)
	_tape_b.size = Vector2(112, 30)
	_tape_b.pivot_offset = Vector2(56, 15)
	_tape_b.rotation = 0.22
	_tape_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tape_b)

	_sticker_bg = Panel.new()
	_sticker_bg.position = Vector2(850, PANEL_Y + 536.0)
	_sticker_bg.size = Vector2(98, 98)
	_sticker_bg.pivot_offset = Vector2(49, 49)
	_sticker_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sticker_bg)
	_sticker_icon = UI.icon_rect("ui_paw", 64)
	_sticker_icon.position = Vector2(867, PANEL_Y + 553.0)
	_sticker_icon.size = Vector2(64, 64)
	_sticker_icon.pivot_offset = Vector2(32, 32)
	add_child(_sticker_icon)

	_meta_lbl = UI.label("", 23, UI.DUSTY, 700, "Body")
	_meta_lbl.position = Vector2(110, PANEL_Y + 628.0)
	_meta_lbl.size = Vector2(860, 32)
	add_child(_meta_lbl)
	_page_title = UI.label("", 40, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	_page_title.position = Vector2(110, PANEL_Y + 660.0)
	_page_title.size = Vector2(860, 52)
	_page_title.clip_text = true
	add_child(_page_title)

	_text_card = UI.card(UI.VANILLA)
	_text_card.position = Vector2(110, PANEL_Y + 716.0)
	_text_card.size = Vector2(860, 210)
	add_child(_text_card)
	_text_lbl = UI.label("", 32, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, true)
	_text_lbl.position = Vector2(140, PANEL_Y + 728.0)
	_text_lbl.size = Vector2(800, 184)
	_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_text_lbl)

	# collectible card
	_col_card = UI.card(Color("#FFEFA8"))
	_col_card.position = Vector2(110, PANEL_Y + 944.0)
	_col_card.size = Vector2(860, 146)
	_col_card.z_index = 1
	add_child(_col_card)
	_col_icon_bg = Panel.new()
	_col_icon_bg.position = Vector2(128, PANEL_Y + 966.0)
	_col_icon_bg.size = Vector2(102, 102)
	_col_icon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col_icon_bg.z_index = 2
	add_child(_col_icon_bg)
	_col_icon = UI.icon_rect("ui_star", 82)
	_col_icon.position = Vector2(138, PANEL_Y + 976.0)
	_col_icon.size = Vector2(82, 82)
	_col_icon.z_index = 3
	add_child(_col_icon)
	_col_cap = UI.label("", 22, UI.DUSTY, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, false)
	_col_cap.position = Vector2(250, PANEL_Y + 966.0)
	_col_cap.size = Vector2(610, 32)
	_col_cap.z_index = 3
	add_child(_col_cap)
	_col_name = UI.label("", 36, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	_col_name.position = Vector2(248, PANEL_Y + 998.0)
	_col_name.size = Vector2(628, 52)
	_col_name.z_index = 3
	add_child(_col_name)
	_col_check = UI.icon_rect("ui_check", 46)
	_col_check.position = Vector2(888, PANEL_Y + 996.0)
	_col_check.size = Vector2(46, 46)
	_col_check.z_index = 3
	add_child(_col_check)

	# NEW badge (reward mode)
	_new_badge = Control.new()
	_new_badge.position = Vector2(0, 0)
	_new_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_new_badge)
	var nb := UI.card(UI.CORAL)
	nb.position = Vector2(824, PANEL_Y + 22.0)
	nb.size = Vector2(144, 62)
	_new_badge.add_child(nb)
	var nbl := UI.label("NEW!", 28, UI.INK, 600, "Display")
	nbl.position = Vector2(824, PANEL_Y + 22.0)
	nbl.size = Vector2(144, 56)
	_new_badge.add_child(nbl)

	if mode == "reward":
		_primary_btn = UI.button("Next Level" if next_id != "" else "Back to Map", "ui_play" if next_id != "" else "ui_home", UI.MINT, Vector2(880, 132), 46, 76)
		_primary_btn.position = Vector2(100, PANEL_Y + 1112.0)
		_primary_btn.pressed.connect(func(): next_requested.emit())
		add_child(_primary_btn)
		_book_btn = UI.button("Story Book", "ui_story", UI.SKY, Vector2(880, 108), 38, 62)
		_book_btn.position = Vector2(100, PANEL_Y + 1260.0)
		_book_btn.pressed.connect(func(): book_requested.emit())
		add_child(_book_btn)
	else:
		_prev_btn = UI.button("Prev", "ui_back", UI.BUTTER, Vector2(424, 112), 38, 62)
		_prev_btn.position = Vector2(100, PANEL_Y + 1112.0)
		_prev_btn.pressed.connect(_on_prev)
		add_child(_prev_btn)
		_next_btn = UI.button("Next", "ui_play", UI.BUTTER, Vector2(424, 112), 38, 62)
		_next_btn.position = Vector2(556, PANEL_Y + 1112.0)
		_next_btn.pressed.connect(_on_next)
		add_child(_next_btn)
		_close_btn = UI.button("Close", "ui_close", UI.FOG, Vector2(880, 108), 38, 62)
		_close_btn.position = Vector2(100, PANEL_Y + 1358.0)
		_close_btn.pressed.connect(func(): closed.emit())
		add_child(_close_btn)

	# page-progress strip (chapter dots + overall book bar)
	_progress_ctl = Control.new()
	_progress_ctl.position = Vector2(110, PANEL_Y + (1388.0 if mode == "reward" else 1250.0))
	_progress_ctl.size = Vector2(860, 106)
	_progress_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_ctl.draw.connect(_draw_progress)
	add_child(_progress_ctl)

	UI.shift_content(self, UI.v_extra() * 0.5, [_dim])
	UI.fit_safe(self)
	_dim.modulate.a = 0.0
	var dim_tw := _dim.create_tween()
	dim_tw.tween_property(_dim, "modulate:a", 1.0, 0.2)
	UI.pop_in(_panel, 0.02, 0.9, 0.42)
	UI.fade_in(_title_lbl, 0.1, 0.28)
	UI.fade_in(_chapter_lbl, 0.12, 0.28)
	UI.pop_in(_art_border, 0.1, 0.92, 0.4)
	UI.pop_in(_art, 0.12, 0.92, 0.4)
	UI.fade_in(_art_shadow, 0.12, 0.3)
	UI.pop_in(_tape_a, 0.2, 0.5, 0.34)
	UI.pop_in(_tape_b, 0.22, 0.5, 0.34)
	UI.pop_in(_sticker_bg, 0.26, 0.4, 0.4)
	UI.pop_in(_sticker_icon, 0.26, 0.4, 0.4)
	UI.fade_in(_meta_lbl, 0.16, 0.26)
	UI.fade_in(_page_title, 0.16, 0.26)
	UI.pop_in(_text_card, 0.18, 0.96, 0.34)
	UI.fade_in(_text_lbl, 0.22, 0.28)
	UI.pop_in(_col_card, 0.26, 0.94, 0.36)
	UI.fade_in(_col_cap, 0.3, 0.26)
	UI.fade_in(_col_name, 0.3, 0.26)
	UI.fade_in(_col_icon, 0.3, 0.26)
	UI.fade_in(_col_icon_bg, 0.3, 0.26)
	UI.fade_in(_col_check, 0.34, 0.26)
	UI.fade_in(_progress_ctl, 0.36, 0.3)
	if mode == "reward":
		UI.pop_in(_primary_btn, 0.32, 0.9, 0.4)
		UI.pop_in(_book_btn, 0.38, 0.9, 0.4)
		UI.wiggle(_new_badge, 0.045, 1.8)
	else:
		UI.pop_in(_prev_btn, 0.32, 0.9, 0.38)
		UI.pop_in(_next_btn, 0.36, 0.9, 0.38)
		UI.pop_in(_close_btn, 0.4, 0.9, 0.38)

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
	_first_show = false

func _unlocked_pages() -> Array[int]:
	var out: Array[int] = []
	for p in Game.story_pages:
		var idx := int(p.get("index", 0))
		if Game.has_story_page(str(p.get("level_id", ""))):
			out.append(idx)
	out.sort()
	return out

# ---------------------------------------------------------------- theme
func _apply_theme(theme: Dictionary, accent_fallback: Color = UI.CORAL) -> void:
	_theme = theme
	var tint := Color(str(theme.get("tint", "#FFF3D6")))
	var accent := Color(str(theme.get("accent", accent_fallback.to_html(false))))
	var soft := Color(str(theme.get("soft", "#FFE7C2")))
	var deep := Color(str(theme.get("deep", "#7B6A8F")))
	_panel.set_color(tint)
	_art_border.set_color(soft.lerp(UI.VANILLA, 0.52))
	_text_card.set_color(UI.VANILLA.lerp(tint, 0.45))
	_col_card.set_color(soft.lerp(UI.VANILLA, 0.28))
	_col_icon_bg.add_theme_stylebox_override("panel", UI.flat_style(UI.VANILLA.lerp(soft, 0.25), 30, 3, UI.alpha(deep, 0.25)))
	_sticker_bg.add_theme_stylebox_override("panel", UI.flat_style(accent, 49, 5, UI.INK, 9, UI.alpha(UI.INK, 0.24), Vector2(0, 6)))
	_tape_a.add_theme_stylebox_override("panel", UI.flat_style(UI.alpha(accent, 0.72), 6, 0))
	_tape_b.add_theme_stylebox_override("panel", UI.flat_style(UI.alpha(accent.lerp(UI.BUTTER, 0.35), 0.72), 6, 0))
	_chapter_lbl.add_theme_color_override("font_color", deep.lerp(UI.DUSTY, 0.35))
	_meta_lbl.add_theme_color_override("font_color", deep.lerp(UI.DUSTY, 0.45))
	_sticker_icon.texture = Assets.tex(str(theme.get("sticker", "ui_paw")))
	_sticker_bg.visible = theme.size() > 0
	_sticker_icon.visible = theme.size() > 0
	_decor.queue_redraw()
	_progress_ctl.queue_redraw()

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
	_progress_title = "0 of 100 pages unlocked"
	_progress_sub = "Every tidy room adds one page to your scrapbook."
	_progress_ratio = 0.0
	_progress_chapter_page = 0
	_progress_chapter_unlocked = 0
	_apply_theme({"tint": "#FFF3D6", "accent": "#FF7A8A", "soft": "#FFE3B5", "deep": "#7B6A8F", "motif": "stars", "sticker": "ui_story"})
	_sticker_bg.visible = false
	_sticker_icon.visible = false
	if mode == "book":
		if _prev_btn != null: UI.set_btn_enabled(_prev_btn, false)
		if _next_btn != null: UI.set_btn_enabled(_next_btn, false)
	_progress_ctl.queue_redraw()
	queue_redraw()

func _show_page(idx: int) -> void:
	if not Game.is_story_page_unlocked(idx):
		return
	_page = idx
	page_index = idx
	var p := Game.get_story_page(idx)
	var ch := Game.get_story_chapter(int(p.get("chapter", 1)))
	var theme: Dictionary = ch.get("theme", {})
	if theme.is_empty():
		theme = {"tint": "#FFF3D6", "accent": "#FF7A8A", "soft": "#FFE3B5", "deep": "#7B6A8F", "motif": "stars", "sticker": "ui_story"}
	_apply_theme(theme)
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
	# compact chapter-progress data for the dots and bar
	var unlocked := _unlocked_pages()
	var ch_first: int = (int(p.get("chapter", 1)) - 1) * 10 + 1
	var ch_unlocked := 0
	for q in range(ch_first, ch_first + 10):
		if unlocked.has(q):
			ch_unlocked += 1
	_progress_chapter_page = int(p.get("page_in_chapter", 1))
	_progress_chapter_unlocked = ch_unlocked
	_progress_ratio = float(unlocked.size()) / float(max(1, Game.story_pages.size()))
	_progress_title = "%s  ·  page %d of 10 in this chapter" % [str(theme.get("kicker", "Story page")), _progress_chapter_page]
	_progress_sub = "%d of 100 pages unlocked" % unlocked.size()
	if mode == "reward":
		_title_lbl.text = "Story Page Unlocked!"
		_new_badge.visible = true
	else:
		_title_lbl.text = "The Adventures of a Street Cat"
		_new_badge.visible = false
		var pos := unlocked.find(idx)
		UI.set_btn_enabled(_prev_btn, pos > 0)
		UI.set_btn_enabled(_next_btn, pos >= 0 and pos < unlocked.size() - 1)
	_progress_ctl.queue_redraw()
	if not _first_show:
		_animate_turn()
	queue_redraw()

func _animate_turn() -> void:
	if _turning:
		return
	_turning = true
	# gentle page-turn: art settles in, words fade up, sticker pops
	_art.modulate.a = 0.0
	_art.scale = Vector2(0.965, 0.965)
	_meta_lbl.modulate.a = 0.0
	_page_title.modulate.a = 0.0
	_text_lbl.modulate.a = 0.0
	_sticker_bg.scale = Vector2(0.4, 0.4)
	_sticker_icon.scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_art, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_art, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_meta_lbl, "modulate:a", 1.0, 0.18).set_delay(0.03)
	tw.tween_property(_page_title, "modulate:a", 1.0, 0.2).set_delay(0.04)
	tw.tween_property(_text_lbl, "modulate:a", 1.0, 0.22).set_delay(0.06)
	tw.tween_property(_sticker_bg, "scale", Vector2.ONE, 0.3).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sticker_icon, "scale", Vector2.ONE, 0.3).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func(): _turning = false)
	# collectible icon bobs once when a new page is turned
	_col_icon.pivot_offset = _col_icon.size * 0.5
	var itw := _col_icon.create_tween()
	itw.tween_property(_col_icon, "scale", Vector2(1.14, 1.14), 0.12).set_delay(0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	itw.tween_property(_col_icon, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_prev() -> void:
	var unlocked := _unlocked_pages()
	var pos := unlocked.find(_page)
	if pos > 0:
		Audio.play("tap", 0.92, -5.0)
		_show_page(unlocked[pos - 1])

func _on_next() -> void:
	var unlocked := _unlocked_pages()
	var pos := unlocked.find(_page)
	if pos >= 0 and pos < unlocked.size() - 1:
		Audio.play("tap", 1.08, -5.0)
		_show_page(unlocked[pos + 1])

# ---------------------------------------------------------------- chapter-themed drawing
func _theme_colors() -> Array:
	var accent := Color(str(_theme.get("accent", "#FF7A8A")))
	var soft := Color(str(_theme.get("soft", "#FFE7C2")))
	var deep := Color(str(_theme.get("deep", "#7B6A8F")))
	var tint := Color(str(_theme.get("tint", "#FFF3D6")))
	return [accent, soft, deep, tint]

func _draw_decor() -> void:
	var cols := _theme_colors()
	var accent: Color = cols[0]
	var soft: Color = cols[1]
	var deep: Color = cols[2]
	var tint: Color = cols[3]
	var x0 := PANEL_X
	var y0 := PANEL_Y
	var x1 := PANEL_X + PANEL_W
	var y1 := PANEL_Y + PANEL_H
	# soft corner washes on the paper
	UI.draw_glow(_decor, Vector2(x1 - 90.0, y0 + 90.0), 260.0, UI.alpha(accent, 0.16))
	UI.draw_glow(_decor, Vector2(x0 + 80.0, y1 - 80.0), 240.0, UI.alpha(soft, 0.55))
	UI.draw_glow(_decor, Vector2(x0 + 90.0, y0 + 70.0), 200.0, UI.alpha(soft, 0.32))
	# inner stitched border
	var inner := Rect2(x0 + 16.0, y0 + 16.0, PANEL_W - 32.0, PANEL_H - 32.0)
	_decor.draw_style_box(UI.flat_style(Color.TRANSPARENT, 24, 2, UI.alpha(deep, 0.15)), inner)
	# motif clusters in the quiet margins
	var motif := str(_theme.get("motif", "stars"))
	match motif:
		"paws":
			UI.draw_paw(_decor, Vector2(x1 - 64.0, y1 - 70.0), 34.0, UI.alpha(accent, 0.22), 0.35)
			UI.draw_paw(_decor, Vector2(x1 - 108.0, y1 - 96.0), 22.0, UI.alpha(accent, 0.16), -0.2)
			UI.draw_paw(_decor, Vector2(x0 + 64.0, y1 - 112.0), 26.0, UI.alpha(accent, 0.16), -0.35)
		"stars":
			for s in [[x1 - 60.0, y1 - 84.0, 22.0, 0.8], [x1 - 102.0, y1 - 116.0, 13.0, 0.6], [x0 + 62.0, y1 - 104.0, 16.0, 0.65]]:
				UI.draw_sparkle(_decor, Vector2(float(s[0]), float(s[1])), float(s[2]), UI.alpha(UI.GOLD if accent == UI.GOLD else accent, float(s[3])), 0.0)
		"moons":
			_draw_moon(Vector2(x1 - 70.0, y1 - 82.0), 30.0, UI.alpha(accent, 0.28), tint)
			UI.draw_sparkle(_decor, Vector2(x1 - 104.0, y1 - 110.0), 10.0, UI.alpha(UI.GOLD, 0.8))
			_draw_moon(Vector2(x0 + 66.0, y1 - 96.0), 20.0, UI.alpha(accent, 0.2), tint)
		"rain":
			for r in [[x1 - 66.0, y1 - 78.0, 9.0, 0.35], [x1 - 92.0, y1 - 100.0, 6.0, 0.25], [x1 - 110.0, y1 - 76.0, 5.0, 0.22], [x0 + 66.0, y1 - 96.0, 7.0, 0.25]]:
				_draw_drop(Vector2(float(r[0]), float(r[1])), float(r[2]), UI.alpha(accent, float(r[3])))
		"hearts":
			_draw_heart(Vector2(x1 - 70.0, y1 - 82.0), 24.0, UI.alpha(accent, 0.28), 0.18)
			_draw_heart(Vector2(x1 - 108.0, y1 - 108.0), 13.0, UI.alpha(accent, 0.2), -0.2)
			_draw_heart(Vector2(x0 + 64.0, y1 - 96.0), 16.0, UI.alpha(accent, 0.2), -0.15)
		"leaves":
			_draw_leaf(Vector2(x1 - 68.0, y1 - 82.0), 30.0, UI.alpha(accent, 0.3), -0.6)
			_draw_leaf(Vector2(x1 - 106.0, y1 - 110.0), 18.0, UI.alpha(accent, 0.22), 0.4)
			_draw_leaf(Vector2(x0 + 64.0, y1 - 96.0), 22.0, UI.alpha(accent, 0.24), 0.8)
		"confetti":
			for c in [[x1 - 62.0, y1 - 78.0, 10.0, accent, 0.5], [x1 - 94.0, y1 - 102.0, 8.0, UI.GOLD, 1.1], [x0 + 66.0, y1 - 98.0, 9.0, accent, 0.2], [x1 - 126.0, y1 - 72.0, 6.0, UI.MINT, 1.7]]:
				_decor.draw_set_transform(Vector2(float(c[0]), float(c[1])), float(c[4]), Vector2.ONE)
				_decor.draw_style_box(UI.flat_style(UI.alpha(c[3], 0.55), 4), Rect2(-float(c[2]), -float(c[2]) * 0.5, float(c[2]) * 2.0, float(c[2])))
			_decor.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			UI.draw_sparkle(_decor, Vector2(x0 + 68.0, y1 - 70.0), 15.0, UI.alpha(UI.GOLD, 0.8))
		_:
			for c in [[x1 - 64.0, y1 - 80.0, 8.0, 0.3], [x1 - 96.0, y1 - 100.0, 5.0, 0.24], [x0 + 64.0, y1 - 94.0, 6.0, 0.24], [x1 - 118.0, y1 - 72.0, 4.0, 0.2]]:
				_decor.draw_circle(Vector2(float(c[0]), float(c[1])), float(c[2]), UI.alpha(accent, float(c[3])))
	# little sparkle at the top-left of the paper and dots across the bottom
	UI.draw_sparkle(_decor, Vector2(x0 + 34.0, y1 - 34.0), 9.0, UI.alpha(accent, 0.5))
	_decor.draw_circle(Vector2(x1 - 36.0, y0 + 38.0), 4.0, UI.alpha(accent, 0.35))

func _draw_moon(pos: Vector2, r: float, col: Color, cut: Color) -> void:
	_decor.draw_circle(pos, r, col)
	_decor.draw_circle(pos + Vector2(r * 0.42, -r * 0.18), r * 0.82, UI.alpha(cut, 0.95))

func _draw_drop(pos: Vector2, r: float, col: Color) -> void:
	_decor.draw_circle(pos, r, col)
	_decor.draw_colored_polygon(PackedVector2Array([pos + Vector2(-r * 0.92, -r * 0.2), pos + Vector2(r * 0.92, -r * 0.2), pos + Vector2(0, -r * 2.4)]), col)

func _draw_heart(pos: Vector2, r: float, col: Color, rot: float) -> void:
	_decor.draw_set_transform(pos, rot, Vector2.ONE)
	_decor.draw_circle(Vector2(-r * 0.45, -r * 0.18), r * 0.52, col)
	_decor.draw_circle(Vector2(r * 0.45, -r * 0.18), r * 0.52, col)
	_decor.draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.94, r * 0.02), Vector2(r * 0.94, r * 0.02), Vector2(0, r * 1.08)]), col)
	_decor.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_leaf(pos: Vector2, r: float, col: Color, rot: float) -> void:
	_decor.draw_set_transform(pos, rot, Vector2(1.0, 0.55))
	_decor.draw_circle(Vector2.ZERO, r, col)
	_decor.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_decor.draw_line(pos - Vector2(cos(rot), sin(rot)) * r * 1.15, pos + Vector2(cos(rot), sin(rot)) * r * 1.15, UI.alpha(UI.INK, 0.22), 2.5, true)

func _draw_progress() -> void:
	if _progress_ctl == null:
		return
	var c := _progress_ctl
	var w := c.size.x
	var cols := _theme_colors()
	var accent: Color = cols[0]
	var deep: Color = cols[2]
	var tint: Color = cols[3]
	# ten chapter dots
	var dot_gap := (w - 40.0) / 9.0
	for i in 10:
		var cx := 20.0 + float(i) * dot_gap
		var cy := 18.0
		var unlocked_dot := i < _progress_chapter_unlocked
		var is_page := (i + 1) == _progress_chapter_page
		if is_page:
			c.draw_style_box(UI.flat_style(UI.alpha(UI.INK, 0.18), 13), Rect2(cx - 11.0, cy - 11.0, 22.0, 22.0))
			c.draw_style_box(UI.flat_style(accent, 13, 3, UI.INK), Rect2(cx - 14.0, cy - 14.0, 28.0, 28.0))
			c.draw_style_box(UI.flat_style(Color(1, 1, 1, 0.55), 5), Rect2(cx - 7.0, cy - 8.0, 10.0, 7.0))
		elif unlocked_dot:
			c.draw_style_box(UI.flat_style(UI.alpha(accent, 0.65), 9), Rect2(cx - 8.0, cy - 8.0, 16.0, 16.0))
		else:
			c.draw_style_box(UI.flat_style(UI.alpha(deep, 0.14), 9), Rect2(cx - 8.0, cy - 8.0, 16.0, 16.0))
	var df := UI.font(23, 600, "Display")
	var title_w := df.get_string_size(_progress_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	c.draw_string(df, Vector2((w - title_w) * 0.5, 54.0), _progress_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, deep.lerp(UI.INK, 0.4))
	# overall book bar
	var bar_y := 66.0
	c.draw_style_box(UI.flat_style(UI.alpha(UI.INK, 0.10), 6), Rect2(0, bar_y, w, 12))
	var fw: float = maxf(0.0, w * clampf(_progress_ratio, 0.0, 1.0))
	if fw > 2.0:
		c.draw_style_box(UI.flat_style(accent, 6), Rect2(0, bar_y, maxf(12.0, fw), 12))
		c.draw_style_box(UI.flat_style(Color(1, 1, 1, 0.35), 3), Rect2(4, bar_y + 2, maxf(4.0, maxf(12.0, fw) - 8.0), 4))
	var sf := UI.font(20, 700, "Body")
	var sub_w := sf.get_string_size(_progress_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	c.draw_string(sf, Vector2((w - sub_w) * 0.5, 98.0), _progress_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.DUSTY)
