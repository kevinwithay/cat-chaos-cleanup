class_name Card
extends Control
## Rounded storybook panel: dimensional 9-slice card with lip, soft shadow and tiny sparkle accents.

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
	draw_style_box(UI.panel_style(fill_color, style_mode, "card"), Rect2(Vector2.ZERO, size))
	# tiny corner sparkle + dot so big panels feel a little more crafted than plain rectangles
	if size.x >= 320.0 and size.y >= 96.0:
		var sc := UI.lighten(fill_color, 0.12)
		UI.draw_sparkle(self, Vector2(size.x - 30.0, 26.0), 7.0, UI.alpha(sc, 0.85), 0.0)
		draw_circle(Vector2(26.0, size.y - 28.0), 2.6, UI.alpha(UI.darken(fill_color, 0.18), 0.35))
