extends CanvasLayer
## THE CROSSHAIR: replaces the mouse cursor during a fight. Your sword,
## deflects and knives all go toward it.
##   - four bone thorns around a speck of blood
##   - under it, one small mark per throwing knife you have left
##   - it tightens for a moment when you throw
## While the game is paused (menus, the end screen, the intro) the normal
## mouse cursor comes back.

const Gothic = preload("res://ui/gothic.gd")

var player: Node
var _kick: float = 0.0
var _last_knives: int = -1
var _draw_node: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw_node = Control.new()
	_draw_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_node.draw.connect(_draw_crosshair)
	add_child(_draw_node)


func _process(delta: float) -> void:
	var fighting: bool = not get_tree().paused and player != null and is_instance_valid(player) and player.health > 0.0
	_draw_node.visible = fighting
	var want: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if fighting else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want and DisplayServer.get_name() != "headless":
		Input.mouse_mode = want
	if player != null and is_instance_valid(player):
		if _last_knives >= 0 and player.knives < _last_knives:
			_kick = 1.0
		_last_knives = player.knives
	_kick = maxf(_kick - delta * 6.0, 0.0)
	_draw_node.queue_redraw()


func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _draw_crosshair() -> void:
	var at: Vector2 = _draw_node.get_local_mouse_position()
	var c := Color(Gothic.PALE, 0.95)
	var shadow := Color(Gothic.SOOT, 0.75)
	var r: float = 11.0 - 4.0 * _kick
	for k in 4:
		var d: Vector2 = Vector2.from_angle(k * PI * 0.5 + _kick * 0.5)
		var s: Vector2 = d.orthogonal()
		# a thorn pointing inward, and a broken piece of ring beside it
		_draw_node.draw_colored_polygon(PackedVector2Array([at + d * (r - 6.0), at + d * (r + 5.0) + s * 3.4, at + d * (r + 11.0), at + d * (r + 5.0) - s * 3.4]), shadow)
		_draw_node.draw_colored_polygon(PackedVector2Array([at + d * (r - 4.0), at + d * (r + 4.5) + s * 1.9, at + d * (r + 9.0), at + d * (r + 4.5) - s * 1.9]), c)
		_draw_node.draw_arc(at, r + 1.0, d.angle() + 0.5, d.angle() + 1.1, 6, shadow, 3.6)
		_draw_node.draw_arc(at, r + 1.0, d.angle() + 0.5, d.angle() + 1.1, 6, Color(c, 0.75), 1.3, true)
	_draw_node.draw_circle(at, 2.7, shadow)
	_draw_node.draw_circle(at, 1.7, Gothic.BLOOD_WET.lightened(0.15))
	# Knives left: small slanted marks under the ring.
	if player == null or not is_instance_valid(player):
		return
	var n: int = player.max_knives
	var x0: float = at.x - (n - 1) * 4.5
	for i in n:
		var p := Vector2(x0 + i * 9.0, at.y + r + 16.0)
		var col: Color = Gothic.BONE if i < player.knives else Color(Gothic.DIM, 0.5)
		_draw_node.draw_line(p + Vector2(-2, 4), p + Vector2(2, -4), shadow, 4.0)
		_draw_node.draw_line(p + Vector2(-2, 4), p + Vector2(2, -4), col, 2.0)
