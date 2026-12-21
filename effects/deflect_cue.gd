class_name DeflectCue
extends Node2D
## THE DEFLECT RING: a ring around the hero that shows WHEN to deflect.
##
##   an attack is coming  -> a thin ring appears wide and CLOSES IN on you
##   deflect NOW          -> it snaps tight and flashes bright gold, "shing!"
##   can't be deflected   -> the ring is RED: dodge instead
##   a small notch on the ring points to where the attack comes from:
##   face that way (you can only deflect what you're facing).
##
## It watches every attacker at once (bosses, the fox's
## shadow clones, arrows and orbs) and shows the one that will land first.
## Turn it off in Settings ("Deflect timing ring").

## The ring starts closing this long before the hit.
const APPROACH: float = 0.65
## The deflect moment: same as the boss's white flash (BossBase.DEFLECT_CUE).
const WINDOW: float = 0.23
const FAR_RADIUS: float = 120.0
const NEAR_RADIUS: float = 42.0
## Attackers farther than this are ignored (their swing can't reach you).
const MAX_DISTANCE: float = 650.0

const GOLD := Color(1.0, 0.86, 0.45)
const RED := Color(1.0, 0.22, 0.12)

var player: Node2D

# What the ring shows this frame (also read by tests).
var threat_time: float = INF          # seconds until the next hit lands
var threat_unblockable: bool = false
var threat_direction: Vector2 = Vector2.ZERO
var in_window: bool = false           # deflect NOW

var _flash: float = 0.0               # bright pop when the window opens


func _ready() -> void:
	z_index = 4
	material = GameFeel.unshaded()   # visible even in the dark


func _process(delta: float) -> void:
	_find_threat()
	var was_in: bool = in_window
	in_window = threat_time <= WINDOW
	if in_window and not was_in:
		_flash = 1.0
		get_node("/root/Sfx").play("glint", -3.0 if not threat_unblockable else -6.0, 0.03, 0.8 if threat_unblockable else 1.0)
	_flash = maxf(_flash - delta * 5.0, 0.0)
	visible = _enabled() and (threat_time <= APPROACH or _flash > 0.0)
	queue_redraw()


func _enabled() -> bool:
	var settings: Node = get_node_or_null("/root/Settings")
	var run: Node = get_node_or_null("/root/Run")
	if run != null and run.has_method("has_mod") and run.has_mod("no_tells"):
		return false
	return settings == null or not "deflect_ring" in settings or settings.deflect_ring


## The attack that will land first.
func _find_threat() -> void:
	threat_time = INF
	if player == null or not is_instance_valid(player):
		return
	var tree := get_tree()
	var seen := {}
	for group in ["enemy", "fox_shade"]:
		for enemy in tree.get_nodes_in_group(group):
			if seen.has(enemy) or not enemy.has_method("time_until_impact"):
				continue
			seen[enemy] = true
			if enemy.global_position.distance_to(player.global_position) > MAX_DISTANCE:
				continue
			if "health" in enemy and enemy.health <= 0.0:
				continue
			_consider(enemy.time_until_impact(), enemy.has_method("is_unblockable_move") and enemy.is_unblockable_move(), enemy.global_position)
	for group in ["arrow", "orb"]:
		for shot in tree.get_nodes_in_group(group):
			if seen.has(shot) or not shot.has_method("time_to_reach"):
				continue
			seen[shot] = true
			var from: Vector2 = shot.shooter.global_position if "shooter" in shot and is_instance_valid(shot.shooter) else shot.global_position
			_consider(shot.time_to_reach(player.global_position), false, from)


func _consider(t: float, unblockable: bool, from: Vector2) -> void:
	if t < 0.0 or t >= threat_time:
		return
	threat_time = t
	threat_unblockable = unblockable
	threat_direction = (from - player.global_position).normalized()


func _draw() -> void:
	var t: float = clampf(threat_time / APPROACH, 0.0, 1.0) if threat_time < INF else 0.0
	var settings: Node = get_node_or_null("/root/Settings")
	var cb: bool = settings != null and "colorblind" in settings and settings.colorblind
	var color: Color = (settings.peril_color() if cb else RED) if threat_unblockable else (settings.cue_color() if cb else GOLD)
	# Flattened, like a circle lying on the floor around you.
	var squash := Vector2(1.0, 0.62)
	if in_window or _flash > 0.0:
		# NOW: a tight, thick, bright ring, popping outward for an instant.
		var r: float = NEAR_RADIUS + _flash * 14.0
		var bright := Color(color.r * 1.4, color.g * 1.4, color.b * 1.4, 0.9)
		_ellipse(r, squash, bright, 5.0)
		_ellipse(r + 7.0, squash, Color(color, 0.35 * (0.5 + _flash)), 3.0)
		_notch(r + 4.0, squash, bright, 13.0)
	else:
		# Coming: a thin ring closing in. The target (the "NOW" size) waits faintly.
		var r: float = lerpf(NEAR_RADIUS, FAR_RADIUS, t)
		var fade: float = 0.25 + 0.55 * (1.0 - t)
		_ellipse(NEAR_RADIUS, squash, Color(color, 0.18), 1.5)
		_ellipse(r, squash, Color(color, fade), 2.5)
		_notch(r + 3.0, squash, Color(color, fade), 9.0)


func _ellipse(r: float, squash: Vector2, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		pts.append(Vector2.from_angle(TAU * i / 40.0) * r * squash)
	draw_polyline(pts, color, width, true)


## A small triangle on the ring, pointing toward the attacker.
func _notch(r: float, squash: Vector2, color: Color, size: float) -> void:
	if threat_direction == Vector2.ZERO:
		return
	var dir: Vector2 = threat_direction
	var tip: Vector2 = dir * (r + size) * squash
	var base: Vector2 = dir * r * squash
	var side: Vector2 = dir.orthogonal() * size * 0.6
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), color)
