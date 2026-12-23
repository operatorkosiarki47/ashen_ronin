extends Node2D
## BLEED and BURNING on a boss (from the player's weapons).
## One of these hangs over the boss's head (child named "Afflictions"):
##   bleed  - builds up with every cut (Twin Fangs). Full: it BURSTS for a
##            share of his max health. It drains away if you stop cutting.
##   burn   - fire damage every half second for a while (the Ember Talisman).
## It draws a small red bleed bar and little flames while burning.

const WeaponArt = preload("res://player/weapon_art.gd")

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
		# A cut that fills with blood: a long thin wound, torn at the edges.
		var w: float = 74.0
		var full: float = bleed / BLEED_MAX
		_wound(w + 6.0, 1.0, 4.6, Color(0.03, 0.025, 0.03, 0.85))
		_wound(w, full, 2.9, Color(0.5, 0.06, 0.05).lerp(Color(0.85, 0.16, 0.12), full * full))
		for k in 3:   # it drips when it is nearly full
			var fall: float = fposmod(_t * 0.8 + k * 0.37, 1.0)
			if full > 0.45 + k * 0.15:
				var x: float = -w * 0.5 + w * full * (0.25 + 0.3 * k)
				draw_line(Vector2(x, 4.0 + fall * 13.0), Vector2(x, 7.0 + fall * 16.0), Color(0.42, 0.05, 0.04, 1.0 - fall), 1.6)
		if _flash > 0.0:
			_wound(w * (1.2 + 1.4 * (1.0 - _flash)), 1.0, 9.0 * _flash, Color(0.8, 0.12, 0.09, 0.8 * _flash))
	if burn_time > 0.0:
		# Small sick flames eating at him, and the smoke of it.
		for k in 5:
			var life: float = fposmod(_t * 0.9 + k * 0.31, 1.0)
			var x: float = (k - 2) * 15.0 + sin(_t * 1.7 + k * 2.4) * 4.0
			var foot := Vector2(x, 34.0 + 13.0 * absf(k - 2))
			var s: float = 9.0 + 12.0 * life
			draw_set_transform(foot - Vector2(sin(_t * 2.0 + k) * 5.0, 16.0 + life * 34.0), life * 2.0 + k)
			draw_texture_rect(GameFeel.puff_texture(k), Rect2(-s, -s, s * 2.0, s * 2.0), false, Color(0.15, 0.14, 0.14, 0.55 * (1.0 - life)))
			draw_set_transform(Vector2.ZERO)
			WeaponArt.glow(self, foot - Vector2(0, 5), 16.0, Color(0.7, 0.26, 0.08, 0.4))
			_lick(foot, 11.0 + 7.0 * sin(_t * 11.0 + k * 1.9), 5.0, Color(0.72, 0.27, 0.08, 0.85))
			_lick(foot, 6.0 + 4.0 * sin(_t * 13.0 + k * 1.3), 2.6, Color(1.0, 0.68, 0.34, 0.9))


## A tapering slit `share` of the way across.
func _wound(w: float, share: float, thick: float, color: Color) -> void:
	if share <= 0.02:
		return
	var up := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 13:
		var s: float = i / 12.0
		var x: float = -w * 0.5 + w * share * s
		var across: float = (x + w * 0.5) / w
		var h: float = thick * pow(sin(clampf(across, 0.0, 1.0) * PI), 0.5) * (0.75 + 0.25 * sin(i * 5.3))
		up.append(Vector2(x, 3.0 - h - 0.05))
		low.append(Vector2(x, 3.0 + h * 0.8 + 0.05))
	low.reverse()
	draw_colored_polygon(up + low, color)


## One bent tongue of fire.
func _lick(foot: Vector2, high: float, wide: float, color: Color) -> void:
	var bend: float = sin(_t * 6.0 + foot.x) * 0.22
	for k in 3:   # soft drops of light, smaller and smaller toward the tip
		draw_set_transform(foot + Vector2(bend * high * k * 0.5, -high * (0.25 + 0.42 * k)), bend, Vector2(0.5 - 0.1 * k, 1.0))
		WeaponArt.glow(self, Vector2.ZERO, (wide * 2.4 + high * 0.35) * (1.0 - 0.22 * k), color)
	draw_set_transform(Vector2.ZERO)
