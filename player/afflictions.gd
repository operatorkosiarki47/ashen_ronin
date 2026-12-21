extends Node2D
## BLEED and BURNING on a boss (from the player's weapons).
## One of these hangs over the boss's head (child named "Afflictions"):
##   bleed  - builds up with every cut (Twin Fangs). Full: it BURSTS for a
##            share of his max health. It drains away if you stop cutting.
##   burn   - fire damage every half second for a while (the Ember Talisman).
## It draws a small red bleed bar and little flames while burning.

const BLEED_MAX: float = 100.0
const BLEED_DRAIN: float = 9.0      # per second, after a pause
const BLEED_PAUSE: float = 2.5

var target: Node2D
var bleed: float = 0.0
var _bleed_wait: float = 0.0
var _burst_share: float = 0.07
var burn_dps: float = 0.0
var burn_time: float = 0.0
var _burn_tick: float = 0.0
var _flash: float = 0.0
var _t: float = 0.0


## The afflictions of `who` (made on first use).
static func of(who: Node2D) -> Node2D:
	var a: Node2D = who.get_node_or_null("Afflictions")
	if a == null:
		a = (load("res://player/afflictions.gd") as GDScript).new()
		a.name = "Afflictions"
		a.target = who
		var head: float = who.get("head_height") if who.get("head_height") != null else 100.0
		a.position = Vector2(0, -head - 22.0)
		who.add_child(a)
	return a


func _ready() -> void:
	z_index = 20
	material = GameFeel.unshaded()


func add_bleed(amount: float, burst_share: float) -> void:
	if not _can_hurt():
		return
	_burst_share = burst_share
	bleed += amount
	_bleed_wait = BLEED_PAUSE
	if bleed >= BLEED_MAX:
		bleed = 0.0
		_flash = 1.0
		var max_hp: float = target.get("max_health") if target.get("max_health") != null else 300.0
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx != null:
			sfx.play("blood_spray", 0.0, 0.05, 0.9)
			sfx.play("critical", -6.0, 0.0, 1.4)
		var chest: Vector2 = target.global_position + Vector2(0, -(target.get("body_center") if target.get("body_center") != null else 50.0))
		GameFeel.blood(target.get_parent(), chest, target.global_position, Vector2.UP, 3.0)
		GameFeel.floating_text(target.get_parent(), global_position + Vector2(0, -20), "BLEED!", Color(1.0, 0.15, 0.15), 28)
		target.take_status_damage(max_hp * _burst_share)


func burn(dps: float, seconds: float) -> void:
	if not _can_hurt():
		return
	burn_dps = maxf(burn_dps, dps)
	burn_time = maxf(burn_time, seconds)


func _can_hurt() -> bool:
	return target != null and is_instance_valid(target) and target.has_method("can_take_status") and target.can_take_status()


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta * 2.5, 0.0)
	if _bleed_wait > 0.0:
		_bleed_wait -= delta
	elif bleed > 0.0:
		bleed = maxf(bleed - BLEED_DRAIN * delta, 0.0)
	if burn_time > 0.0:
		burn_time -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			if _can_hurt():
				target.take_status_damage(burn_dps * 0.5)
			else:
				burn_time = 0.0
		if burn_time <= 0.0:
			burn_dps = 0.0
	queue_redraw()


func _draw() -> void:
	if bleed > 0.0 or _flash > 0.0:
		var w: float = 70.0
		draw_rect(Rect2(-w * 0.5, 0, w, 6), Color(0.1, 0.02, 0.02, 0.8))
		draw_rect(Rect2(-w * 0.5, 0, w * bleed / BLEED_MAX, 6), Color(0.85, 0.08, 0.08, 0.95))
		draw_rect(Rect2(-w * 0.5, 0, w, 6), Color(1, 0.3, 0.3, 0.5 + _flash * 0.5), false, 1.0)
		if _flash > 0.0:
			draw_circle(Vector2(0, 3), 20.0 + 30.0 * (1.0 - _flash), Color(1.0, 0.1, 0.1, 0.4 * _flash))
	if burn_time > 0.0:
		for k in 5:
			var x: float = (k - 2) * 14.0
			var h: float = 14.0 + 7.0 * sin(_t * 11.0 + k * 1.9)
			var base := Vector2(x, 30.0 + 14.0 * absf(k - 2))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(0, -h), base + Vector2(5, 0)]), Color(1.0, 0.5, 0.15, 0.75))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-2.5, 0), base + Vector2(0, -h * 0.55), base + Vector2(2.5, 0)]), Color(1.0, 0.9, 0.5, 0.9))
