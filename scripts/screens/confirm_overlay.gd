extends Control
## Small modal confirm with a message and two big rounded buttons.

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
	var panel := UI.card(UI.CREAM)
	panel.position = Vector2(110, 616)
	panel.size = Vector2(860, 646)
	add_child(panel)
	var msg := UI.label(message, 42, UI.INK, 600, "Display", HORIZONTAL_ALIGNMENT_CENTER, true)
	msg.position = Vector2(160, 660)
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
	UI.fit_safe(self)
	UI.pop_in(panel, 0.0, 0.88, 0.4)
	UI.fade_in(msg, 0.08, 0.28)
	UI.pop_in(ok, 0.1, 0.88, 0.38)
	UI.pop_in(cancel, 0.16, 0.88, 0.38)

func _on_ok() -> void:
	if _callback.is_valid():
		_callback.call()
	confirmed.emit()
	closed.emit()
