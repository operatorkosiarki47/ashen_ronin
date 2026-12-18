class_name Bar
extends ColorRect
## A simple bar (health, posture...). This rectangle is the dark background;
## it creates a colored "fill" inside it that shrinks or grows.

@export var fill_color: Color = Color(0.3, 0.85, 0.35)

var _fill: ColorRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill = ColorRect.new()
	_fill.color = fill_color
	_fill.size = size
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fill)


## 0.0 = empty, 1.0 = full.
func set_ratio(ratio: float) -> void:
	# (Height too: bars inside screen layouts get their final size a bit later.)
	_fill.size = Vector2(size.x * clampf(ratio, 0.0, 1.0), size.y)
