extends Control
## How to Play card: one line per mode + star rules.

signal closed

const MODES := [
	["ui_mode_tidy", "Tidy Sort", "Drag each thing to its matching home.", "#FFE7A8"],
	["ui_mode_sand", "Sand Block", "Tap 3+ matching sand blocks to dig up the surprise.", "#B9F2E2"],
	["ui_mode_shelf", "Shelf Sort", "Tap two things to swap them, then line up 3.", "#FFD9C2"],
	["ui_mode_clean", "Clean Swipe", "Rub the stains with your finger until they sparkle.", "#CFE8FF"],
	["ui_mode_merge", "Merge Room", "Merge matching pairs to make over the room.", "#E5D4FF"],
]

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 44
	var dim := ColorRect.new()
	dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.66)
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(70, 250)
	panel.size = Vector2(940, 1380)
	add_child(panel)
	var title := UI.label("How to Play", 62, UI.INK, 600, "Display")
	title.position = Vector2(110, 272)
	title.size = Vector2(600, 82)
	add_child(title)
	var close_btn := UI.icon_button("ui_close", UI.CORAL, 104, 0.56)
	close_btn.position = Vector2(880, 264)
	close_btn.pressed.connect(func(): closed.emit())
	add_child(close_btn)

	var y := 378.0
	var row_cards: Array = []
	for m in MODES:
		var card := UI.card(Color(str(m[3])).lerp(UI.VANILLA, 0.32))
		card.position = Vector2(104, y)
		card.size = Vector2(872, 130)
		card.z_index = 1
		add_child(card)
		var icon := UI.icon_rect(str(m[0]), 86)
		icon.position = Vector2(124, y + 22)
		icon.size = Vector2(86, 86)
		icon.z_index = 2
		add_child(icon)
		row_cards.append(card)
		var tl := UI.label(str(m[1]), 38, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
		tl.position = Vector2(230, y + 12)
		tl.size = Vector2(700, 48)
		tl.z_index = 2
		add_child(tl)
		var dl := UI.label(str(m[2]), 26, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, true)
		dl.position = Vector2(232, y + 60)
		dl.size = Vector2(710, 60)
		dl.z_index = 2
		dl.modulate = Color(1, 1, 1, 0.78)
		add_child(dl)
		y += 134.0

	var note := UI.card(Color("#FFF0B8"))
	note.position = Vector2(104, y + 6)
	note.size = Vector2(872, 356)
	note.z_index = 1
	add_child(note)
	var star := UI.icon_rect("ui_star", 62)
	star.position = Vector2(126, y + 28)
	star.size = Vector2(62, 62)
	star.z_index = 2
	add_child(star)
	var n1 := UI.label("Stars & the clock", 38, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_LEFT, false)
	n1.position = Vector2(208, y + 22)
	n1.size = Vector2(600, 48)
	n1.z_index = 2
	add_child(n1)
	var n2 := UI.label("Every level and Daily Tidy has a countdown. Time runs out = try again, no stars lost.\nFinish = 1 star  ·  no hints = +1 star  ·  beat par time = +1 star. Pausing does not stop the clock; leaving the app does.\nEvery first clear unlocks a story page + collectible. Every 10 rooms opens a new story beat on the map.", 25, UI.INK, 700, "Body", HORIZONTAL_ALIGNMENT_LEFT, true)
	n2.position = Vector2(130, y + 76)
	n2.size = Vector2(820, 252)
	n2.z_index = 2
	n2.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(n2)
	y += 382.0

	var ok := UI.button("Got it!", "ui_check", UI.MINT, Vector2(872, 128), 46, 76)
	ok.position = Vector2(104, y + 12)
	add_child(ok)
	ok.pressed.connect(func(): closed.emit())
	UI.shift_content(self, UI.v_extra() * 0.5, [dim])
	UI.fit_safe(self)
	UI.pop_in(panel, 0.0, 0.9, 0.42)
	UI.fade_in(title, 0.08, 0.28)
	UI.pop_in(close_btn, 0.1, 0.7, 0.35)
	for k in row_cards.size():
		UI.pop_in(row_cards[k], 0.12 + float(k) * 0.045, 0.9, 0.34)
	UI.pop_in(note, 0.34, 0.92, 0.36)
	UI.pop_in(ok, 0.4, 0.9, 0.36)
