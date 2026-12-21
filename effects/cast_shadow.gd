class_name CastShadow
extends Sprite2D
## A FIGURE'S SHADOW THROWN BY FIRELIGHT: a soft dark smear at his feet that
## stretches away from the nearest torch or brazier, longer and fainter the
## farther he stands from it. (Lights join the group "shadow_lights".)

var reach: float = 26.0      # half the width of the figure's feet
var _check: int = 0
var _light: Node2D = null


func _ready() -> void:
	texture = FlickerLight.soft_texture()
	modulate = Color(0, 0, 0, 0)


func _process(delta: float) -> void:
	_check -= 1
	if _check <= 0:   # (every few frames, in real frames: slow motion must not stall it)
		_check = 8
		_light = _nearest()
	var body: Node2D = get_parent()
	if _light == null or not is_instance_valid(_light) or not _light.is_visible_in_tree():
		modulate.a = move_toward(modulate.a, 0.0, delta * 2.0)
		return
	var radius: float = 128.0 * (_light as PointLight2D).texture_scale
	var away: Vector2 = body.global_position - _light.global_position
	var dist: float = away.length()
	var near: float = clampf(1.0 - dist / radius, 0.0, 1.0)
	var length: float = reach * (1.6 + 2.6 * (1.0 - near))
	rotation = away.angle() - body.global_rotation
	position = Vector2.from_angle(rotation) * length * 0.45
	scale = Vector2(length / 128.0, reach * 0.8 / 128.0)
	modulate.a = move_toward(modulate.a, minf(0.9, 1.3 * sqrt(near) * minf((_light as PointLight2D).energy, 1.0)), delta * 6.0)


func _nearest() -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	for light in get_tree().get_nodes_in_group("shadow_lights"):
		var d: float = (light as Node2D).global_position.distance_to(get_parent().global_position)
		var radius: float = 128.0 * (light as PointLight2D).texture_scale
		if d < radius and d < best_d:
			best_d = d
			best = light
	return best
