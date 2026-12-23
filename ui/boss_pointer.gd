class_name BossPointer
extends Control
## WHERE IS HE? When the boss is off screen, an arrow sits on the screen's
## edge pointing at him, so you always know where the danger is.
##   - The arrow slides along the edge as he moves.
##   - It's smaller the farther away he is (big = close).
##   - It glows like an EMBER while he winds up an attack (something is coming!).
## The boss HUD creates it (see boss_hud.gd).

const MARGIN: float = 46.0          # how far from the screen's edge it sits
const BOTTOM_MARGIN: float = 130.0  # stays above the boss's health bar
const ON_SCREEN_SLACK: float = 20.0 # he counts as visible a little past the edge
const COLOR_CALM := Color(0.8, 0.77, 0.71)
const COLOR_DANGER := Color(0.95, 0.5, 0.2)   # (not red: red is kept for blows you cannot block)
const Gothic = preload("res://ui/gothic.gd")

var boss: Node2D
var shown: bool = false        # is the arrow showing? (tests read this)
var tip: Vector2 = Vector2.ZERO  # where the arrow sits, in screen space
var angle: float = 0.0           # which way it points
var _time: float = 0.0
var _size: float = 1.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	shown = false
	if boss != null and is_instance_valid(boss) and boss.health > 0.0:
		_update_position()
	queue_redraw()


func _update_position() -> void:
	var screen: Vector2 = get_viewport_rect().size
	# The boss's chest, in screen space (the camera already applied).
	var chest: Vector2 = boss.global_position + Vector2(0, -boss.body_center)
	var on_screen: Vector2 = boss.get_viewport().get_canvas_transform() * chest
	var view := Rect2(Vector2.ZERO, screen).grow(ON_SCREEN_SLACK)
	if view.has_point(on_screen):
		return   # you can see him: no arrow needed
	shown = true
	# From the middle of the screen toward him, stopped at the edge.
	var center: Vector2 = screen * 0.5
	var dir: Vector2 = (on_screen - center).normalized()
	angle = dir.angle()
	var half := Vector2(center.x - MARGIN, center.y - MARGIN)
	var half_bottom: float = center.y - BOTTOM_MARGIN
	var scale_x: float = INF if absf(dir.x) < 0.0001 else half.x / absf(dir.x)
	var limit_y: float = half_bottom if dir.y > 0.0 else half.y
	var scale_y: float = INF if absf(dir.y) < 0.0001 else limit_y / absf(dir.y)
	tip = center + dir * minf(scale_x, scale_y)
	# Closer = bigger.
	var away: float = on_screen.distance_to(tip)
	_size = clampf(1.3 - away / 1200.0, 0.75, 1.3)


func is_warning() -> bool:
	return boss != null and is_instance_valid(boss) and boss.state == 1   # 1 = WINDUP


func _draw() -> void:
	if not shown:
		return
	var danger: bool = is_warning()
	var color: Color = COLOR_DANGER if danger and fmod(_time, 0.2) < 0.12 else COLOR_CALM
	var pulse: float = 1.0 + 0.08 * sin(_time * 6.0)
	var s: float = 1.5 * _size * pulse * (1.15 if danger else 1.0)
	draw_set_transform(tip, angle, Vector2(s, s))
	# A black sun with his ember in it, and a barbed iron point toward him.
	var sun := Vector2(-14, 0)
	draw_circle(sun, 15.0, Color(Gothic.SOOT, 0.35))
	for k in 12:
		var d := Vector2.from_angle(k * TAU / 12.0 + 0.13)
		if absf(wrapf(d.angle(), -PI, PI)) > 0.6:
			draw_line(sun + d * 10.0, sun + d * (17.0 if k % 3 == 0 else 13.5), color.darkened(0.3), 1.2, true)
	draw_circle(sun, 10.6, color.darkened(0.15))
	draw_circle(sun, 9.4, Gothic.SOOT)
	draw_circle(sun, 3.6 + 0.5 * sin(_time * 3.0), boss.base_color.lerp(Gothic.EMBER, 0.5) if not danger else color)
	for grow in [1.6, 0.0]:
		var head := PackedVector2Array([Vector2(22 + grow * 2.0, 0), Vector2(6, -6 - grow), Vector2(-1 - grow, -13 - grow), Vector2(1, -5), Vector2(-1.5, 0), Vector2(1, 5), Vector2(-1 - grow, 13 + grow), Vector2(6, 6 + grow)])
		draw_colored_polygon(head, Color(Gothic.SOOT, 0.9) if grow > 0.0 else color)
	draw_line(Vector2(1, 0), Vector2(18, 0), color.darkened(0.45), 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
