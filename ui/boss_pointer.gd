class_name BossPointer
extends Control
## WHERE IS HE? When the boss is off screen, an arrow sits on the screen's
## edge pointing at him, so you always know where the danger is.
##   - The arrow slides along the edge as he moves.
##   - It's smaller the farther away he is (big = close).
##   - It flashes RED while he winds up an attack (something is coming!).
## The boss HUD creates it (see boss_hud.gd).

const MARGIN: float = 46.0          # how far from the screen's edge it sits
const BOTTOM_MARGIN: float = 130.0  # stays above the boss's health bar
const ON_SCREEN_SLACK: float = 20.0 # he counts as visible a little past the edge
const COLOR_CALM := Color(0.95, 0.85, 0.6)
const COLOR_DANGER := Color(1.0, 0.2, 0.12)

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
	# A dark disc with the boss's own color, then the arrow head pointing out.
	draw_circle(Vector2(-14, 0), 15.0, Color(0, 0, 0, 0.65))
	draw_circle(Vector2(-14, 0), 9.0, boss.base_color.lightened(0.25))
	draw_arc(Vector2(-14, 0), 15.0, 0.0, TAU, 24, color, 2.5)
	var head := PackedVector2Array([Vector2(16, 0), Vector2(2, -11), Vector2(5, 0), Vector2(2, 11)])
	draw_colored_polygon(head, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if danger:
		draw_string(ThemeDB.fallback_font, tip + Vector2(-8, -22 * s), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 30, COLOR_DANGER)
