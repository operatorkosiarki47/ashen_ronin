extends Node2D
## A boss's taunt over his head: types itself out, follows him, fades away.

var target: Node2D
var text: String = ""
var head: float = 110.0
var life: float = 3.2
var color: Color = Color(1.0, 0.86, 0.75)

var _t: float = 0.0
var _label: Label


func _ready() -> void:
	z_index = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.text = text
	_label.visible_ratio = 0.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.custom_minimum_size = Vector2(380, 0)
	_label.size = Vector2(380, 0)
	_label.position = Vector2(-190, -40)
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.add_theme_font_size_override("font_size", 19)
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02))
	_label.add_theme_constant_override("outline_size", 7)
	_label.material = GameFeel.unshaded()
	add_child(_label)
	life = maxf(life, 1.6 + text.length() * 0.045)
	_follow()


func _process(delta: float) -> void:
	_t += delta
	_label.visible_ratio = minf(_t / maxf(text.length() * 0.025, 0.2), 1.0)
	_follow()
	if _t > life - 0.5:
		modulate.a = maxf(0.0, (life - _t) / 0.5)
	if _t >= life:
		queue_free()


func _follow() -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position + Vector2(0, -head - 30)
	# Keep it on screen (tall bosses reach past the top edge).
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var h: float = _label.size.y if _label != null else 40.0
	global_position.x = clampf(global_position.x, view.position.x + 200.0, view.end.x - 200.0)
	global_position.y = clampf(global_position.y, view.position.y + h + 50.0, view.end.y - 40.0)
