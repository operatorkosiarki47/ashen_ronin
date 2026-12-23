extends RefCounted
## THE EXECUTIONS: a broken enemy, and how each weapon ends him.
##   katana      two cuts, a dash through him, silence... and he comes open
##   odachi      a leap, and the whole blade comes down out of the sky
##   daggers     gone, and everywhere at once
##   yari        run through, lifted off the ground, thrown away
##   talisman    burial papers on his body, and a pillar of fire
##   kusarigama  the chain round his neck, one pull, the sickle waiting
##   fists       a storm of blows, and one from below
##   bow         arrows from an arm's length, a leap back, the last one
## The player (State.CRITICAL) runs one of these from start to end, untouchable.
## The damage lands once, in the last blow: the rest is only pain.

const EmberBolt = preload("res://player/ember_bolt.gd")
const WeaponArt = preload("res://player/weapon_art.gd")

var p: CharacterBody2D          # the hero
var foe: Node2D
var way: Vector2                # from the hero to him
var t: float = 0.0
var ends: float = 1.0
var cutting: bool = false       # the blade leaves light (effects/motion.gd)
var _marks: Array = []          # [when, what]
var _pose: Callable
var _things: Array = []         # what he left on him: arrows, papers, chain
var _from: Vector2
var _step: float = 0.12


func start(hero: CharacterBody2D, target: Node2D, stand: Vector2) -> void:
	p = hero
	foe = target
	way = p.attack_direction
	_from = stand
	_step = p.critical_step_time
	match str(p.weapon_id):
		"odachi": _odachi()
		"daggers": _daggers()
		"yari": _yari()
		"talisman": _talisman()
		"kusarigama": _kusarigama()
		"fists": _fists()
		"bow": _bow()
		_: _katana()


## One tick. Says true when it's over.
func tick(delta: float) -> bool:
	t += delta
	if t < _step:   # STEP IN
		p.velocity = (_from - p.global_position) / maxf(_step - t + delta, delta)
	else:
		p.velocity = Vector2.ZERO
	if not is_instance_valid(foe):
		_tidy()
		return true
	_pose.call(t)
	while not _marks.is_empty() and t >= _marks[0][0]:
		(_marks.pop_front()[1] as Callable).call()
	if t >= ends:
		_tidy()
		return true
	return false


func stop() -> void:
	_tidy()


# ============================ TOOLS ============================
func _at(when: float, what: Callable) -> void:
	_marks.append([when, what])


static func _seg(x: float, a: float, b: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


static func _out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _blade(angle: float, reach: float = 0.0) -> void:
	p.sword_pivot.rotation = angle
	p._weapon_offset(reach)


func _chest() -> Vector2:
	return foe.global_position + Vector2(0, -(foe.body_center if "body_center" in foe else 40.0))


## Lift someone off the floor (only the picture).
static func _lift(who: Node, by: Vector2) -> void:
	var m: Node = who.get_node_or_null("Motion")
	if m != null:
		m._offset.at = by
		m._offset.speed = Vector2.ZERO


func _sfx(what: String, db: float = 0.0, wobble: float = 0.06, pitch: float = 1.0) -> void:
	p.get_node("/root/Sfx").play(what, db, wobble, pitch)


func _look_at(dir: Vector2) -> void:
	way = dir.normalized()
	p.attack_direction = way
	p.facing = way
	p.aim_pivot.rotation = way.angle()
	p._update_facing_look()


## Be somewhere else, leaving ghosts on the way. Walls and pits say no.
func _blink(to: Vector2, ghosts: int = 3) -> bool:
	p._set_pass_through_enemies(true)
	var place: Node = p.get_tree().get_first_node_in_group("arena_decor")
	if (place != null and place.has_method("is_floor") and not place.is_floor(to, 22.0)) or p.test_move(p.global_transform, to - p.global_position):
		return false
	var a: Vector2 = p.global_position
	for k in ghosts:
		p.global_position = a.lerp(to, float(k) / ghosts)
		p._leave_afterimage()
	p.global_position = to
	return true


## A line of light through him.
func _line(at: Vector2, angle: float, length: float, width: float = 5.0, time: float = 0.22, color: Color = Color(1.0, 0.95, 0.88)) -> void:
	var l := Line2D.new()
	var d := Vector2.from_angle(angle) * length * 0.5
	l.points = PackedVector2Array([at - d, at, at + d])
	var c := Curve.new()
	c.add_point(Vector2(0, 0.0))
	c.add_point(Vector2(0.5, 1.0))
	c.add_point(Vector2(1, 0.0))
	l.width_curve = c
	l.width = width
	l.default_color = color
	l.material = GameFeel.unshaded()
	l.z_index = 9
	p.get_parent().add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "width", 0.0, time).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


## A blow that hurts to look at (no damage yet).
func _wound(dir: Vector2, much: float = 1.0, sound: String = "") -> void:
	var at: Vector2 = _chest() + Vector2(randf_range(-10, 10), randf_range(-16, 16))
	GameFeel.impact(p.get_parent(), at, dir, p.weapon.get("trail", Color.WHITE), 0.8 * much)
	GameFeel.blood(p.get_parent(), at, foe.global_position, dir, 0.7 * much)
	_sfx(sound if sound != "" else p._weapon_sound("hit"), -1.0, 0.1)
	foe.visual.modulate = Color(1.9, 1.8, 1.8)
	foe.create_tween().tween_property(foe.visual, "modulate", Color.WHITE, 0.1)
	var m: Node = foe.get_node_or_null("Motion")
	if m != null:
		m.recoil(dir, 0.55 * much)
	p.kick(dir, 5.0 * much)


## The last blow: this is the one that counts.
func _end_him(dir: Vector2, much: float = 1.0) -> void:
	p.land_critical(foe, dir, much)


## Something stuck in him, until the end.
func _stick(called: String, at: Vector2, angle: float, size: Vector2 = Vector2.ONE, tint: Color = Color.WHITE) -> Node2D:
	var s := Stuck.new()
	s.called = called
	s.size = size
	s.tint = tint
	s.z_index = 2
	foe.add_child(s)
	s.position = at
	s.rotation = angle
	_things.append(s)
	return s


func _tidy() -> void:
	cutting = false
	for thing in _things:
		if is_instance_valid(thing):
			var tw: Tween = thing.create_tween()
			tw.tween_property(thing, "modulate:a", 0.0, 0.35)
			tw.tween_callback(thing.queue_free)
	_things.clear()


class Stuck extends Node2D:
	var called: String
	var size: Vector2
	var tint: Color
	func _draw() -> void:
		if not preload("res://player/weapon_art.gd").paint(self, called, Vector2.ZERO, 0.0, size, tint):
			draw_line(Vector2.ZERO, Vector2(-30, 0), tint, 3.0)


# ============================ KATANA: SILENCE ============================
func _katana() -> void:
	ends = 1.12
	var a: float = _step
	_pose = func(x: float):
		cutting = (x > a + 0.09 and x < a + 0.15) or (x > a + 0.22 and x < a + 0.28)
		if x < a + 0.09: _blade(lerpf(0.0, -2.3, _out(_seg(x, a * 0.4, a + 0.09))))
		elif x < a + 0.22: _blade(lerpf(-2.3, 1.7, _out(_seg(x, a + 0.09, a + 0.15))))
		elif x < a + 0.4: _blade(lerpf(1.7, -1.9, _out(_seg(x, a + 0.22, a + 0.28))))
		elif x < 0.86: _blade(lerpf(2.5, 2.8, _seg(x, a + 0.4, 0.86)))     # back turned, blade low
		else: _blade(lerpf(2.8, 0.0, pow(_seg(x, 0.86, ends), 2.0)))
		p.visual.scale.y = 0.93 if x > a + 0.3 and x < 0.86 else 1.0
	_at(a + 0.1, func():
		_sfx("swing", 0.0, 0.05, 1.1)
		_line(_chest(), way.angle() + 0.75, 190.0))
	_at(a + 0.12, func(): _wound(way.rotated(0.6)))
	_at(a + 0.23, func():
		_sfx("swing", 0.0, 0.05, 1.25)
		_line(_chest(), way.angle() - 0.75, 190.0))
	_at(a + 0.25, func(): _wound(way.rotated(-0.6)))
	_at(a + 0.4, func():
		_sfx("big_whoosh", 1.0, 0.0, 1.5)
		var before: Vector2 = p.global_position
		if not _blink(foe.global_position + way * (before.distance_to(foe.global_position) + 34.0), 5):
			_blink(foe.global_position - way * 40.0, 2)
		_line(_chest(), way.angle(), 420.0, 7.0, 0.3)
		GameFeel.hitstop(p, 0.05, 0.1))
	_at(0.76, func(): _sfx("sheathe", 3.0, 0.0))
	_at(0.84, func():
		for k in 5:
			_line(_chest(), way.angle() + k * PI / 5.0 + 0.3, 300.0, 7.0, 0.4)
		_end_him(way, 1.15))


# ============================ ODACHI: SKYFALL ============================
func _odachi() -> void:
	ends = 1.2
	var a: float = _step
	_pose = func(x: float):
		cutting = x > 0.6 and x < 0.72
		var up: float = sin(_seg(x, a + 0.06, 0.66) * PI * 0.92)
		_lift(p, Vector2(0, -150.0 * pow(maxf(up, 0.0), 0.7)) if x < 0.66 and x > a + 0.06 else Vector2.ZERO)
		if x < a + 0.06:
			p.visual.scale.y = lerpf(1.0, 0.78, _seg(x, 0.0, a + 0.06))
		elif x < 0.6:
			p.visual.scale.y = 1.14
			_blade(lerpf(0.0, -3.0, _out(_seg(x, a, 0.42))))
			p.sword.modulate = Color.WHITE.lerp(Color(2.2, 1.3, 0.9), _seg(x, 0.3, 0.6))
		else:
			p.visual.scale.y = lerpf(0.76, 1.0, _seg(x, 0.68, ends))
			_blade(lerpf(-3.0, 0.5, _seg(x, 0.6, 0.66)) if x < 0.8 else lerpf(0.5, 0.0, pow(_seg(x, 0.8, ends), 2.0)))
			p.sword.modulate = Color(2.2, 1.3, 0.9).lerp(Color.WHITE, _seg(x, 0.7, ends))
	_at(a + 0.06, func():
		_sfx("leap", 2.0, 0.0, 0.8)
		GameFeel.shockwave(p.get_parent(), p.global_position, Color(0.6, 0.55, 0.5, 0.7), 80.0))
	_at(0.4, func():
		_sfx("glint", 0.0, 0.0, 0.7)
		GameFeel.glint(p.get_parent(), p.global_position + Vector2(0, -230), Color(1.0, 0.8, 0.55)))
	_at(0.58, func(): _sfx("heavy_swing", 4.0, 0.0, 0.75))
	_at(0.655, func():
		_line(_chest() + Vector2(0, -20), PI * 0.5, 460.0, 14.0, 0.35, Color(1.0, 0.9, 0.75))
		_sfx("slam", 4.0, 0.0, 0.7)
		GameFeel.shockwave(p.get_parent(), foe.global_position, Color(1.0, 0.7, 0.4), 260.0)
		GameFeel.shreds(p.get_parent(), foe.global_position, Vector2.UP, Color(0.4, 0.38, 0.36), 26, 1.5)
		_end_him(way, 1.5)
		p.shake(16.0, 0.5))


# ============================ TWIN FANGS: EVERYWHERE ============================
func _daggers() -> void:
	ends = 1.1
	var a: float = _step
	_pose = func(x: float):
		cutting = x > a and x < 0.72
		if x < 0.72:
			_blade(1.3 * sin((x - a) * 62.0))
			p.visual.modulate = Color(0.55, 0.55, 0.65, 0.85)
		elif x < 0.84:
			_blade(-2.2)
			p.visual.modulate = Color.WHITE
		else:
			_blade(lerpf(1.5, 0.0, pow(_seg(x, 0.86, ends), 2.0)))
	var home: float = maxf(_from.distance_to(foe.global_position), 56.0)
	for k in 7:
		_at(a + 0.02 + k * 0.078, func():
			var side: float = way.angle() + PI + TAU * (k * 3 % 7) / 7.0
			_blink(foe.global_position + Vector2.from_angle(side) * home * Vector2(1.0, 0.8), 2)
			_look_at(foe.global_position - p.global_position)
			_sfx("swing_daggers", -2.0, 0.12, 1.0 + k * 0.05)
			_line(_chest() + Vector2(randf_range(-12, 12), randf_range(-22, 22)), way.angle() + randf_range(-0.9, 0.9), 130.0, 4.0, 0.16, Color(1.0, 0.8, 0.78))
			_wound(way, 0.55))
	_at(0.74, func():
		_sfx("vanish", 0.0, 0.0, 1.2)
		if _blink(foe.global_position + (foe.global_position - _from).normalized() * home, 3):
			_look_at(foe.global_position - p.global_position))
	_at(0.85, func():
		_line(_chest(), way.angle() + 0.6, 260.0, 8.0, 0.35, Color(1.0, 0.75, 0.7))
		_line(_chest(), way.angle() - 0.6, 260.0, 8.0, 0.35, Color(1.0, 0.75, 0.7))
		_end_him(way, 1.1)
		for k in 3:
			GameFeel.blood(p.get_parent(), _chest(), foe.global_position, Vector2.from_angle(randf() * TAU), 1.8))


# ============================ YARI: RAISED ============================
func _yari() -> void:
	ends = 1.22
	var a: float = _step
	_pose = func(x: float):
		cutting = (x > a + 0.12 and x < a + 0.2) or (x > 0.84 and x < 0.92)
		if x < a + 0.12:
			_blade(0.0, -34.0 * _out(_seg(x, 0.0, a + 0.12)))
		elif x < 0.4:
			_blade(0.0, 26.0)
		elif x < 0.84:   # up he goes
			var up: float = _out(_seg(x, 0.4, 0.62))
			_lift(foe, Vector2(0, -74.0 * up) + Vector2(randf_range(-2, 2), 0))
			_blade(-0.42 * up * (1.0 if way.x >= 0.0 else -1.0), 26.0)
			p.visual.scale.y = lerpf(0.92, 1.1, up)
		else:
			_blade(lerpf(0.9 * (1.0 if way.x >= 0.0 else -1.0), 0.0, pow(_seg(x, 0.92, ends), 2.0)), lerpf(26.0, 0.0, _seg(x, 0.84, 1.0)))
			p.visual.scale.y = 1.0
	_at(a + 0.1, func(): _sfx("swing_yari", 2.0, 0.0, 0.9))
	_at(a + 0.14, func():
		_wound(way, 1.5, "hurt_pierce")
		_line(_chest(), way.angle(), 280.0, 8.0)
		GameFeel.hitstop(p, 0.09, 0.05))
	_at(0.44, func(): _sfx("mat_flesh", 2.0, 0.0, 0.7))
	_at(0.68, func(): _wound(Vector2.UP, 0.9, "hurt_pierce"))      # the twist
	_at(0.86, func():
		_sfx("heavy_swing", 2.0, 0.0, 0.9)
		_sfx("body_fall", 3.0, 0.0, 0.8)
		_lift(foe, Vector2(way.x * 40.0, -30.0))
		GameFeel.shockwave(p.get_parent(), foe.global_position, Color(0.8, 0.8, 0.72), 150.0)
		_end_him(way, 1.25))


# ============================ TALISMAN: THE PYRE ============================
func _talisman() -> void:
	ends = 1.25
	var a: float = _step
	_pose = func(x: float):
		cutting = false
		if x < 0.5:
			_blade(0.7 * sin((x - a) * 40.0), 10.0)
		elif x < 0.86:   # the knife raised before his face
			_blade(-1.45 * (1.0 if way.x >= 0.0 else -1.0), -8.0)
			p.sword.modulate = Color.WHITE.lerp(Color(2.6, 1.3, 0.6), _seg(x, 0.5, 0.86))
		else:
			_blade(lerpf(0.5, 0.0, _seg(x, 1.0, ends)))
			p.sword.modulate = Color(2.6, 1.3, 0.6).lerp(Color.WHITE, _seg(x, 0.86, ends))
	var tall: float = foe.head_height if "head_height" in foe else 90.0
	for k in 6:
		_at(a + 0.03 + k * 0.055, func():
			var paper := _stick("Paper", Vector2(randf_range(-20, 20), -tall * (0.22 + 0.13 * k)), randf_range(-0.7, 0.7), Vector2(1.5, 1.5))
			paper.scale = Vector2(2.2, 2.2)
			paper.create_tween().tween_property(paper, "scale", Vector2.ONE, 0.07)
			_sfx("mat_flesh", -5.0, 0.1, 1.5 + 0.08 * k)
			_wound(way, 0.35, "tell_shaman"))
	_at(0.5, func():
		_blink(_from - way * 62.0, 3)
		_sfx("charge", 2.0, 0.0, 1.1))
	_at(0.58, func():
		for thing in _things:
			thing.create_tween().tween_property(thing, "tint", Color(3.0, 1.3, 0.5), 0.25)
			thing.material = GameFeel.unshaded()
			thing.create_tween().tween_method(func(_v): thing.queue_redraw(), 0.0, 1.0, 0.26))
	_at(0.87, func():
		_sfx("explosion", 4.0, 0.0, 0.85)
		_pillar(foe.global_position, tall)
		GameFeel.flash_light(p.get_parent(), _chest(), Color(1.0, 0.55, 0.2), 420.0, 1.8, 0.6)
		GameFeel.shockwave(p.get_parent(), foe.global_position, Color(1.0, 0.5, 0.18), 230.0)
		_tidy()
		_end_him(Vector2.UP, 1.3))


## A column of fire where he stands.
func _pillar(at: Vector2, tall: float) -> void:
	for k in 3:
		var fire: Node2D = load("res://levels/flame.gd").make(at + Vector2((k - 1) * 26.0, 14.0 + (k % 2) * 6.0), Vector2(74, tall * (2.5 if k == 1 else 1.7)), Color(0.98, 0.5, 0.16), 14)
		fire.z_index = 6
		p.get_parent().add_child(fire)
		fire.scale = Vector2(0.5, 0.0)
		var tw := fire.create_tween()
		tw.tween_property(fire, "scale", Vector2(1.25, 1.1), 0.1).set_ease(Tween.EASE_OUT)
		tw.tween_property(fire, "scale", Vector2(0.9, 0.9), 0.35)
		tw.tween_property(fire, "scale", Vector2(0.2, 0.0), 0.3).set_ease(Tween.EASE_IN)
		tw.tween_callback(fire.queue_free)


# ============================ KUSARIGAMA: THE NOOSE ============================
func _kusarigama() -> void:
	ends = 1.18
	var a: float = _step
	var tall: float = foe.head_height if "head_height" in foe else 90.0
	var chain := Line2D.new()
	chain.width = 4.0
	chain.default_color = Color(0.27, 0.27, 0.29)
	chain.material = GameFeel.unshaded()
	chain.texture_mode = Line2D.LINE_TEXTURE_TILE
	chain.z_index = 3
	p.get_parent().add_child(chain)
	_things.append(chain)
	_pose = func(x: float):
		cutting = x > 0.8 and x < 0.9
		if x < a + 0.1: _blade(lerpf(0.0, -2.4, _out(_seg(x, 0.0, a + 0.1))))
		elif x < 0.62: _blade(lerpf(-2.4, 0.2, _out(_seg(x, a + 0.1, a + 0.2))))
		elif x < 0.82: _blade(-2.7)
		else: _blade(lerpf(-2.7, 1.8, _out(_seg(x, 0.82, 0.88))) if x < 0.95 else lerpf(1.8, 0.0, pow(_seg(x, 0.95, ends), 2.0)))
		# The chain: from his hand, twice round the neck.
		if is_instance_valid(chain):
			var pts := PackedVector2Array()
			var neck: Vector2 = foe.global_position + Vector2(0, -tall * 0.72)
			var hand: Vector2 = p.global_position + Vector2(0, -p.aim_height)
			var out: float = _out(_seg(x, a + 0.1, a + 0.22))
			var tight: float = _seg(x, a + 0.22, 0.6)
			for k in 13:
				var s: float = k / 12.0
				if s <= out:
					pts.append(hand.lerp(neck, s) + Vector2(0, sin(s * PI) * lerpf(26.0, 0.0, tight)))
			if out >= 1.0:
				for k in 26:
					var g: float = way.angle() + PI + k * 0.5
					pts.append(neck + Vector2(cos(g) * lerpf(26.0, 13.0, tight), sin(g) * lerpf(9.0, 5.0, tight) + k * 0.35))
			chain.points = pts
			chain.visible = x < 0.84
	_at(a + 0.1, func(): _sfx("swing_kusarigama", 2.0, 0.0, 1.0))
	_at(a + 0.22, func():
		_sfx("chain", 4.0, 0.0, 0.9)
		_wound(-way, 0.5, "mat_metal"))
	_at(0.46, func(): _sfx("chain", 2.0, 0.0, 1.3))
	_at(0.62, func():   # one pull: he staggers onto the sickle
		_sfx("chain", 4.0, 0.0, 0.7)
		_lift(foe, -way * 34.0)
		var m: Node = foe.get_node_or_null("Motion")
		if m != null:
			m.recoil(-way, 1.6)
		p.kick(-way, 9.0))
	_at(0.84, func():
		_sfx("hurt_blade", 3.0, 0.0, 0.8)
		_line(foe.global_position + Vector2(0, -tall * 0.72), way.angle() + 0.25, 260.0, 10.0, 0.35)
		_end_him(way, 1.2)
		GameFeel.blood(p.get_parent(), foe.global_position + Vector2(0, -tall * 0.72), foe.global_position, Vector2.UP, 2.6))


# ============================ IRON FISTS: THE STORM ============================
func _fists() -> void:
	ends = 1.2
	var a: float = _step
	_pose = func(x: float):
		cutting = x > 0.84 and x < 0.92
		if x < 0.68:
			var beat: float = fposmod((x - a) / 0.052, 1.0)
			_blade(0.45 * (1.0 if int((x - a) / 0.052) % 2 == 0 else -1.0), lerpf(16.0, -20.0, beat))
			p.visual.skew = 0.08 * sin(x * 60.0)
		elif x < 0.84:   # down low
			p.visual.skew = 0.0
			p.visual.scale.y = lerpf(1.0, 0.72, _out(_seg(x, 0.68, 0.8)))
			_blade(1.1 * (1.0 if way.x >= 0.0 else -1.0), -26.0)
			p.sword.modulate = Color.WHITE.lerp(Color(2.4, 1.5, 0.9), _seg(x, 0.68, 0.84))
		else:
			p.visual.scale.y = lerpf(1.25, 1.0, _seg(x, 0.88, ends))
			_lift(p, Vector2(0, -46.0 * sin(_seg(x, 0.84, 1.1) * PI)))
			_blade(-1.2 * (1.0 if way.x >= 0.0 else -1.0) * (1.0 - pow(_seg(x, 0.95, ends), 2.0)), 14.0 * (1.0 - _seg(x, 0.95, ends)))
	for k in 10:
		_at(a + 0.02 + k * 0.052, func():
			_wound(way.rotated(randf_range(-0.4, 0.4)), 0.4 + 0.05 * k)
			_sfx("swing_fists", -6.0, 0.1, 1.0 + 0.03 * k))
	_at(0.7, func(): _sfx("charge", 0.0, 0.0, 1.5))
	_at(0.85, func():
		_sfx("hurt_blunt", 5.0, 0.0, 0.75)
		_sfx("slam", 1.0, 0.0, 1.0)
		_lift(foe, Vector2(way.x * 14.0, -92.0))
		_line(_chest(), -PI * 0.5, 330.0, 16.0, 0.3, Color(1.0, 0.85, 0.65))
		GameFeel.shockwave(p.get_parent(), foe.global_position, Color(1.0, 0.75, 0.45), 170.0)
		_end_him(Vector2.UP, 1.4)
		p.shake(13.0, 0.4))


# ============================ YUMI: THE LAST ARROW ============================
func _bow() -> void:
	ends = 1.22
	var a: float = _step
	var tall: float = foe.head_height if "head_height" in foe else 90.0
	_pose = func(x: float):
		cutting = false
		_blade(0.0, -5.0 * _seg(x, 0.62, 0.94) if x < 0.95 else 0.0)
		if x > 0.5 and x < 0.66:
			_lift(p, Vector2(0, -44.0 * sin(_seg(x, 0.5, 0.66) * PI)))
		if x > 0.66 and x < 0.95:
			p.sword.modulate = Color.WHITE.lerp(Color(2.2, 2.0, 1.5), _seg(x, 0.66, 0.94))
			p.visual.scale.y = 0.94
		elif x >= 0.95:
			p.sword.modulate = Color(2.2, 2.0, 1.5).lerp(Color.WHITE, _seg(x, 0.95, ends))
			p.visual.scale.y = 1.0
	for k in 3:
		_at(a + 0.05 + k * 0.11, func():
			_stick("Arrow", Vector2(-way.x * 8.0 + randf_range(-9, 9), -tall * (0.34 + 0.16 * k)) - way * 10.0, way.angle() + randf_range(-0.3, 0.3), Vector2.ONE, Color(1.5, 1.45, 1.35))
			_sfx("bow_release", 0.0, 0.05, 1.1 + 0.06 * k)
			_wound(way, 0.75, "arrow_thunk"))
	_at(0.5, func():   # a foot on his chest, and away
		_wound(way, 0.8, "hurt_blunt")
		var room: bool = _blink(_from - way * 190.0, 5) or _blink(_from - way * 110.0, 4) or _blink(_from - way * 50.0, 3)
		if room:
			_sfx("leap", 0.0, 0.0, 1.2))
	_at(0.66, func(): _sfx("bow_draw", 3.0, 0.0, 0.9))
	_at(0.95, func():
		_sfx("bow_release", 5.0, 0.0, 0.7)
		var from: Vector2 = p.global_position + Vector2(0, -p.aim_height)
		var to: Vector2 = _chest()
		_line((from + to) * 0.5 + way * 60.0, (to - from).angle(), from.distance_to(to) + 260.0, 9.0, 0.35, Color(1.0, 0.95, 0.8))
		_sfx("hurt_pierce", 4.0, 0.0, 0.8)
		_end_him(way, 1.3))
