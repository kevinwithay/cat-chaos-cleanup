extends Control
## Small modal confirm with a message and two big pixel buttons.

signal confirmed
signal closed

var message := "Are you sure?"
var confirm_text := "Yes"
var cancel_text := "Cancel"
var confirm_color: Color = Color("#7FE3C0")
var _callback: Callable = Callable()

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(UI.W, UI.H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 48
	var dim := ColorRect.new()
	dim.color = Color(UI.INK.r, UI.INK.g, UI.INK.b, 0.68)
	dim.position = Vector2.ZERO
	dim.size = Vector2(UI.W, UI.H)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var sh := ColorRect.new()
	sh.color = Color(0, 0, 0, 0.35)
	sh.position = Vector2(118, 628)
	sh.size = Vector2(860, 646)
	add_child(sh)
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(110, 616)
	panel.size = Vector2(860, 646)
	add_child(panel)
	var msg := UI.label(message, 42, UI.INK, 700, "Pixel", HORIZONTAL_ALIGNMENT_CENTER, true)
	msg.position = Vector2(160, 656)
	msg.size = Vector2(760, 184)
	add_child(msg)
	var ok := UI.button(confirm_text, "ui_check", confirm_color, Vector2(740, 136), 44, 72)
	ok.position = Vector2(170, 872)
	add_child(ok)
	ok.pressed.connect(_on_ok)
	var cancel := UI.button(cancel_text, "ui_close", UI.FOG, Vector2(740, 124), 42, 68)
	cancel.position = Vector2(170, 1024)
	add_child(cancel)
	cancel.pressed.connect(func(): closed.emit())
	UI.shift_content(self, UI.v_extra() * 0.5, [dim])

func _on_ok() -> void:
	if _callback.is_valid():
		_callback.call()
	confirmed.emit()
	closed.emit()
