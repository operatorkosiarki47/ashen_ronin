extends CanvasLayer
## THE CROSSHAIR: replaces the mouse cursor during a fight. Your sword,
## deflects and knives all go toward it.
##   - a ring with four ticks and a dot in the middle
##   - under it, one small mark per throwing knife you have left
##   - it tightens for a moment when you throw
## While the game is paused (menus, the end screen, the intro) the normal
## mouse cursor comes back.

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
	var c := Color(1.0, 0.9, 0.7, 0.9)
	var shadow := Color(0, 0, 0, 0.6)
	var r: float = 12.0 - 4.0 * _kick
	# Ring (a dark outline under it, so it shows on bright and dark floors).
	_draw_node.draw_arc(at, r, 0.0, TAU, 24, shadow, 4.0)
	_draw_node.draw_arc(at, r, 0.0, TAU, 24, c, 1.6)
	for k in 4:
		var d: Vector2 = Vector2.from_angle(k * PI * 0.5)
		_draw_node.draw_line(at + d * (r + 3.0), at + d * (r + 9.0), shadow, 4.0)
		_draw_node.draw_line(at + d * (r + 3.0), at + d * (r + 9.0), c, 1.6)
	_draw_node.draw_circle(at, 2.6, shadow)
	_draw_node.draw_circle(at, 1.6, Color(1.0, 0.35, 0.25))
	# Knives left: small slanted marks under the ring.
	if player == null or not is_instance_valid(player):
		return
	var n: int = player.max_knives
	var x0: float = at.x - (n - 1) * 4.5
	for i in n:
		var p := Vector2(x0 + i * 9.0, at.y + r + 16.0)
		var col: Color = Color(0.85, 0.9, 1.0) if i < player.knives else Color(0.35, 0.35, 0.38, 0.7)
		_draw_node.draw_line(p + Vector2(-2, 4), p + Vector2(2, -4), shadow, 4.0)
		_draw_node.draw_line(p + Vector2(-2, 4), p + Vector2(2, -4), col, 2.0)
