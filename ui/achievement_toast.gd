extends CanvasLayer
## A small banner that slides in at the top right: ACHIEVEMENT UNLOCKED.
## (Progress.unlock() creates it; it removes itself.) Several stack downward.

var achievement: Array = ["", "", ""]
var _panel: Control
var _t: float = 0.0
const LIFE: float = 4.2
const W: float = 380.0
const H: float = 76.0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("achievement_toast")
	var slot: int = get_tree().get_nodes_in_group("achievement_toast").size() - 1
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.size = Vector2(W, H)
	_panel.position = Vector2(get_viewport().get_visible_rect().size.x, 24 + slot * (H + 10))
	_panel.draw.connect(_draw_panel)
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
	var font: Font = _panel.get_theme_font("font")
	var r := Rect2(Vector2.ZERO, Vector2(W, H))
	_panel.draw_rect(r, Color(0.06, 0.04, 0.04, 0.94))
	_panel.draw_rect(r, Color(1.0, 0.8, 0.4, 0.9), false, 2.0)
	# A small gold seal.
	var c := Vector2(38, H * 0.5)
	var shine: float = 0.5 + 0.5 * sin(_t * 6.0)
	_panel.draw_circle(c, 22.0, Color(0.35, 0.22, 0.05))
	_panel.draw_arc(c, 22.0, 0.0, TAU, 32, Color(1.0, 0.82, 0.4), 3.0)
	_panel.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(11, 0), c + Vector2(0, 13), c + Vector2(-11, 0)]), Color(1.0, 0.85, 0.45).lerp(Color.WHITE, shine * 0.4))
	_panel.draw_string(font, Vector2(72, 24), "ACHIEVEMENT UNLOCKED", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.75, 0.35))
	_panel.draw_string(font, Vector2(72, 46), achievement[1], HORIZONTAL_ALIGNMENT_LEFT, W - 80, 20, Color(1, 0.95, 0.88))
	_panel.draw_string(font, Vector2(72, 66), achievement[2], HORIZONTAL_ALIGNMENT_LEFT, W - 80, 12, Color(0.75, 0.72, 0.68))
