class_name Card
extends Control
## Pixel-window panel: draws a cached 9-slice StyleBoxTexture from the UI autoload.

var fill_color: Color = Color("#FFF3D6")
var style_mode: String = "normal"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func set_color(c: Color) -> void:
	fill_color = c
	queue_redraw()

func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	draw_style_box(UI.panel_style(fill_color, style_mode), Rect2(Vector2.ZERO, size))
