extends CanvasLayer
## A small smear of soot with a black sun that slides in at the top right:
## ACHIEVEMENT and its name.
## (Progress.unlock() creates it; it removes itself.) Several stack downward.

var achievement: Array = ["", "", ""]
var _panel: Control
var _t: float = 0.0
const LIFE: float = 4.2
const W: float = 284.0
const H: float = 58.0
const Gothic = preload("res://ui/gothic.gd")


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("achievement_toast")
	var slot: int = get_tree().get_nodes_in_group("achievement_toast").size() - 1
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.size = Vector2(W, H)
	_panel.position = Vector2(get_viewport().get_visible_rect().size.x, 18 + slot * (H + 8))
	_panel.draw.connect(_draw_panel)
	_panel.add_child(Gothic.soot(Rect2(-30, -8, W + 80, H + 16), 0.86, Vector2(60, 22)))
	var sun := Gothic.eclipse(Vector2(30, H * 0.5), 15.0, Color(0.86, 0.66, 0.46), 1.2)
	_panel.add_child(sun)
	for c in _panel.get_children():
		c.show_behind_parent = true
	add_child(_panel)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null and sfx.sounds.has("achievement"):
		sfx.play("achievement", -2.0, 0.0)


func _process(delta: float) -> void:
	_t += delta
	var screen_w: float = get_viewport().get_visible_rect().size.x
	var slide: float = clampf(_t / 0.35, 0.0, 1.0) * clampf((LIFE - _t) / 0.35, 0.0, 1.0)
	slide = 1.0 - pow(1.0 - slide, 3.0)
	_panel.position.x = screen_w - (W + 24.0) * slide
	_panel.queue_redraw()
	if _t >= LIFE:
		queue_free()


func _draw_panel() -> void:
	# A cross of nails in the black sun.
	Gothic.sword(_panel, Vector2(30, H * 0.5 + 9), Vector2.DOWN, 19.0, Gothic.BONE)
	Gothic.text(_panel, Vector2(64, 16), "ACHIEVEMENT", 10, Color(0.86, 0.66, 0.46), 0.0, 3)
	Gothic.text(_panel, Vector2(64, 35), achievement[1], 17, Gothic.PALE)
	Gothic.text(_panel, Vector2(64, 51), achievement[2], 11, Gothic.ASH)
	Gothic.hairline(_panel, Vector2(56, H), Vector2(W, H), Color(Gothic.TARNISH, 0.7), 1.1, false)
