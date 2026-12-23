extends Node
## MOTION: the weight and snap of every fighter (the hero and all bosses).
## Springs pull the body back before a blow, throw it into the strike, make it
## lean into runs, whip its cloth, rock when hit... plus the blade's glowing
## ribbon, dust, speed lines and dash ghosts.
##
## IT ONLY CHANGES THE PICTURE. It never touches a node's position, rotation
## or scale: it hands the renderer an adjusted transform right before each
## frame is drawn (_pose). Hitboxes, timing and aiming are untouched, and other
## scripts can keep animating the same nodes freely.
##
##   Motion.attach(body)   (player.gd and boss_base.gd, in _ready)

const FxScript = preload("res://effects/motion_fx.gd")

## Parts of a figure, by the start of their name.
const HEAD := ["Head", "Hood", "Helm", "Horn", "GlowVisor", "Face", "Mask", "Eye", "Skull", "Jaw", "Beard",
	"Crown", "Veil", "Antler", "Brow", "Marks", "Cage", "Hat", "Feather", "Sack", "Stitches", "Snout", "Socket"]
const CLOTH := ["Cape", "Cloak", "Tatters", "Coattail", "CoatTail", "Tail", "TailTip", "ScarfTail", "Train", "Sash",
	"Tabard", "Apron", "Lantern", "GlowLantern", "Keys", "KnotTail", "Bell"]
const LEGS := ["BackLeg", "LegBack", "LegFront"]
const FEET := ["BackFoot", "FrontFoot", "SandalStrap"]

## One spring: `at` chases `goal`, overshoots a little, settles.
class Spring:
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var goal := Vector2.ZERO
	var stiff: float
	var damp: float
	func _init(s: float, d: float) -> void:
		stiff = s
		damp = d
	func step(dt: float) -> void:
		var n: int = clampi(ceili(dt / 0.008), 1, 6)
		var h: float = minf(dt, 0.05) / n
		for i in n:
			speed += ((goal - at) * stiff - speed * damp) * h
			at += speed * h

var body: CharacterBody2D
var visual: Node2D
var aim: Node2D
var is_hero: bool = false
var tall: float = 100.0            # the figure's height: big ones move bigger
var tint := Color(0.7, 0.95, 1.0)  # its ribbon, ghosts
var fx: Node2D                     # draws ribbon, dust, speed lines

var _offset := Spring.new(520.0, 26.0)      # where the body is thrown (px)
var _bend := Spring.new(460.0, 21.0)        # x: lean (radians), y: stretch (+ tall, - squat)
var _cloth := Spring.new(110.0, 8.0)        # x: swing of the cloth, y: lag of the head
var _blade := Spring.new(620.0, 24.0)       # x: the blade's follow-through, y: its smear
var _turn: float = 1.0                      # -1 just turned around ... 1 facing
var _side: float = 1.0
var _time: float = 0.0
var _stride: float = 0.0
var _run: float = 0.0
var _jolt: float = 0.0                      # shaking from a blow (real time: also in hitstop)
var _shiver := Vector2.ZERO
var _state: int = -1
var _state_time: float = 0.0
var _health: float = 0.0
var _was_velocity := Vector2.ZERO
var _was_blade: float = 0.0
var _was_blade_speed: float = 0.0
var _ghost_wait: float = 0.0
var _last_usec: int = 0
var _pull := Vector2.RIGHT                  # the way this blow goes

var _heads: Array = []       # [node]
var _cloths: Array = []      # [node, pivot, phase]
var _legs: Array = []        # [node, pivot, phase]
var _feet: Array = []        # [node, phase]
var _neck := Vector2.ZERO
var _weapons: Array = []     # {node, far: node, tip: its local point}
var _areas: Array = []       # hit areas under the aim: these must NOT move


static func attach(fighter: CharacterBody2D) -> Node:
	var m = load("res://effects/motion.gd").new()
	m.name = "Motion"
	m.body = fighter
	fighter.add_child(m)
	return m


func _ready() -> void:
	visual = body.get_node("Visual")
	aim = body.get_node("AimPivot")
	is_hero = body.is_in_group("player")
	if is_hero:   # quick on his feet: his springs are far tighter
		_offset = Spring.new(1500.0, 44.0)
		_bend = Spring.new(1300.0, 38.0)
	if "head_height" in body:
		tall = body.head_height
	else:
		tall = 78.0
	if "aura_color" in body:
		tint = (body.aura_color as Color).lerp(Color.WHITE, 0.25)
	_health = body.health
	process_priority = 100      # after the fighter's own script
	_read_figure()
	_read_weapons()
	fx = FxScript.new()
	fx.name = "Fx"
	fx.top_level = true
	fx.z_index = 1
	body.add_child.call_deferred(fx)
	if is_hero:
		body.weapon_changed.connect(_read_weapons)
		body.attack_resolved.connect(_on_hero_resolved)
	RenderingServer.frame_pre_draw.connect(_pose)


# ============================ READING THE FIGURE ============================
static func _starts(node_name: String, list: Array) -> bool:
	for word in list:
		if node_name.begins_with(word):
			return true
	return false


## The box around a drawing, in its parent's space.
static func _bounds(node: Node2D) -> Rect2:
	var pts := PackedVector2Array()
	if node is Polygon2D:
		pts = node.polygon
	elif node is Line2D:
		pts = node.points
	else:
		for child in node.get_children():
			if child is Node2D:
				var r: Rect2 = _bounds(child)
				pts.append(r.position)
				pts.append(r.end)
	if pts.is_empty():
		return Rect2(node.position, Vector2.ZERO)
	var box := Rect2(node.transform * pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(node.transform * p)
	return box


func _read_figure() -> void:
	var neck_box := Rect2()
	for part in visual.get_children():
		if not part is CanvasItem or part is Light2D:
			continue
		var n: String = part.name
		if _starts(n, FEET):
			_feet.append([part, 0.0 if n.begins_with("Back") else PI])
		elif _starts(n, LEGS) and part is Node2D:
			var b: Rect2 = _bounds(part)
			var phase: float = 0.0 if n.ends_with("L") == n.contains("Back") else PI
			_legs.append([part, Vector2(b.get_center().x, b.position.y), phase])
		elif _starts(n, CLOTH) and part is Node2D:
			if is_hero and n in ["Tail", "CoatTail", "ScarfTail"]:
				continue   # (player.gd already makes these flow)
			var b: Rect2 = _bounds(part)
			var top := Vector2(b.get_center().x, b.position.y)
			if part.position != Vector2.ZERO:
				top = part.position   # it already hangs from its own point
			_cloths.append([part, top, _cloths.size() * 0.9])
		elif _starts(n, HEAD):
			_heads.append(part)
			if part is Node2D and (neck_box.size == Vector2.ZERO or n.begins_with("Head")):
				neck_box = _bounds(part)
	_neck = Vector2(neck_box.get_center().x, neck_box.end.y)
	for child in aim.get_children():
		if child is Area2D:
			_areas.append(child)


## Each weapon and the point of it farthest from the hand.
func _read_weapons() -> void:
	_weapons.clear()
	if is_hero:
		_weapons.append({"node": body.sword_pivot, "far": null, "tip": Vector2.ZERO})
		tint = body.weapon.get("trail", tint)
		return
	for child in aim.get_children():
		if not child is Node2D or child is Area2D or child is Polygon2D or child is Line2D:
			continue
		var best: float = 20.0
		var found: Dictionary = {}
		var parts: Array = child.find_children("*", "Polygon2D", true, false)
		parts.append_array(child.find_children("*", "Line2D", true, false))
		for part in parts:
			var pts: PackedVector2Array = part.polygon if part is Polygon2D else part.points
			var to_hand: Transform2D = _path_transform(part, child)
			for p in pts:
				var d: float = (to_hand * p).length()
				if d > best:
					best = d
					found = {"node": child, "far": part, "tip": p}
		if not found.is_empty():
			_weapons.append(found)


## From `part`'s space into `top`'s (without needing the world transform).
static func _path_transform(part: Node2D, top: Node) -> Transform2D:
	var t: Transform2D = part.transform
	var up: Node = part.get_parent()
	while up != null and up != top:
		if up is Node2D:
			t = up.transform * t
		up = up.get_parent()
	return t


func _tip(w: Dictionary) -> Vector2:
	if w.far == null:   # the hero: exactly as far as the swing reaches
		return aim.global_position + ((body.sword_pivot.global_transform * Vector2(100, 0)) - aim.global_position).normalized() * body.hitbox.arc_radius
	return w.far.global_transform * w.tip


# ============================ THE BODY REACTS ============================
func _process(delta: float) -> void:
	_time += delta
	_state_time += delta
	var v: Vector2 = body.velocity
	var down: bool = body.health <= 0.0
	_watch_turn(delta)
	_watch_health()
	if int(body.state) != _state:
		_enter(int(body.state))
	_offset.goal = Vector2.ZERO
	_bend.goal = Vector2.ZERO
	_blade.goal.x = 0.0
	_shiver = Vector2.ZERO
	if "second_phase" in body and _state == body.State.REBORN:
		_pose_rising()
	elif not down:
		# Lean into the run, hard; the springs make starts and stops swing.
		var top_speed: float = 260.0 if is_hero else 200.0
		_run = lerpf(_run, clampf(v.length() / top_speed, 0.0, 1.5), 1.0 - exp(-14.0 * delta))
		_bend.goal.x += clampf(v.x / 260.0, -1.6, 1.6) * (0.24 if is_hero else 0.11)
		_stride += v.length() * delta / (tall * 0.2)
		if is_hero:
			_pose_hero()
		else:
			_pose_boss()
	else:
		_run = 0.0
	# Sudden stop or start: dust, and the cloth keeps going.
	var change: Vector2 = v - _was_velocity
	if change.length() > 260.0 and not down:
		_dust(6 if change.length() > 480.0 else 3, -change.normalized())
	_was_velocity = v
	_cloth.goal.x = clampf(v.x * _side * 0.0016, -0.75, 0.75) + clampf(absf(v.y) * 0.0006, 0.0, 0.3)
	_cloth.goal.y = -_bend.at.x * _side * 0.55
	for s in [_offset, _bend, _cloth]:
		s.step(delta)
	_watch_blade(delta)
	_dash_trail(delta, v, down)


## Turning around: a quick flip through the side view instead of a jump cut.
func _watch_turn(delta: float) -> void:
	var side: float = signf(visual.scale.x) if visual.scale.x != 0.0 else _side
	if side != _side:
		_side = side
		_turn = -_turn
		_cloth.speed.x += 5.0
	_turn = move_toward(_turn, 1.0, delta / 0.045)


## Lost health: rocked away from whoever struck, squashed, shaking.
func _watch_health() -> void:
	var lost: float = _health - body.health
	_health = body.health
	if lost <= 0.5 or body.health <= 0.0:
		return
	var away: Vector2 = -_toward_foe()
	var hard: float = clampf(lost / 25.0, 0.45, 1.6)
	_offset.speed += away * tall * 5.5 * hard
	_bend.speed.x += signf(away.x if absf(away.x) > 0.1 else _side) * 5.0 * hard
	_bend.speed.y -= 3.2 * hard
	_cloth.speed.x += 7.0 * hard
	_jolt = maxf(_jolt, 0.14 + 0.06 * hard)
	_dust(3, away)


func _toward_foe() -> Vector2:
	var foe: Node2D = null
	if is_hero:
		for b in body.get_tree().get_nodes_in_group("boss"):   # (of two: the nearest one alive)
			if foe == null or foe.health <= 0.0 or (b.health > 0.0 and b.global_position.distance_squared_to(body.global_position) < foe.global_position.distance_squared_to(body.global_position)):
				foe = b
	elif "player" in body:
		foe = body.player
	if foe == null or not is_instance_valid(foe):
		return Vector2(_side, 0.0)
	return body.global_position.direction_to(foe.global_position)


## The hero turned a blow aside: driven back on his heels, then springs forward.
func _on_hero_resolved(result: String, attack: Node) -> void:
	if result != "deflected":
		return
	var back: Vector2 = -_toward_foe()
	_offset.speed += back * tall * 4.2
	_bend.speed.x += signf(back.x if absf(back.x) > 0.1 else -_side) * 3.6
	_bend.speed.y -= 2.4
	_blade.speed.x += 16.0 * (1.0 if randf() < 0.5 else -1.0)
	_jolt = 0.12
	_dust(5, back)
	# ...and the one whose blow it was feels it in his arms.
	var foe: Node = attack.attacker if attack != null and "attacker" in attack else null
	var m: Node = foe.get_node_or_null("Motion") if foe != null and is_instance_valid(foe) else null
	if m != null:
		m.recoil(-back)


## A blow of ours was knocked aside.
func recoil(dir: Vector2, much: float = 1.0) -> void:
	_offset.speed += dir * tall * 3.6 * much
	_bend.speed.x += signf(dir.x if absf(dir.x) > 0.1 else -_side) * 3.2 * much
	_blade.speed.x += 14.0 * (1.0 if randf() < 0.5 else -1.0)
	_jolt = maxf(_jolt, 0.12)


## Entering a new state: the kick that starts the move.
func _enter(now: int) -> void:
	var before: int = _state
	_state = now
	_state_time = 0.0
	if before == -1:
		return
	_pull = Vector2.from_angle(aim.rotation)
	var S: Dictionary = body.State
	if not is_hero and before == S.REBORN:
		_bend.speed.y -= 9.0           # the power drops him back onto his feet
		_jolt = 0.3
		_dust(26, Vector2.ZERO)
	if is_hero:
		if now == S.DODGE:
			_bend.speed.y -= 6.0       # dives low...
			_offset.speed += body.velocity.normalized() * tall * 3.0
			_dust(9, -body.velocity.normalized())
		elif before == S.DODGE:
			_bend.speed.y -= 3.5       # ...and lands
			_dust(5, body.velocity.normalized())
		if now == S.DEFLECT:
			_bend.speed.y -= 2.2
			_blade.speed.x -= 9.0
			_offset.speed += _pull * tall * 1.6
		return
	if now == S.ATTACK:
		# RELEASE: everything the wind-up stored is let go at once.
		_offset.speed += _pull * tall * 7.5
		_bend.speed.x += _lean_of(_pull) * 7.0
		_bend.speed.y += 3.0
		_cloth.speed.x -= 6.0
		_blade.speed.x -= _side_of_swing() * 10.0      # ...so it whips through
		_dust(7, -_pull)
	elif before == S.ATTACK and (now == S.RECOVER or now == S.WINDUP):
		_bend.speed.y -= 2.6           # the weight comes down
		_dust(3, _pull)
	elif now == S.STAGGER:
		_offset.speed -= _toward_foe() * tall * 5.0
		_bend.speed.x -= _lean_of(_toward_foe()) * 6.0
		_jolt = maxf(_jolt, 0.2)
	elif now == S.BROKEN:
		_bend.speed.y -= 7.0
		_jolt = maxf(_jolt, 0.35)
		_dust(16, Vector2.ZERO)
	elif now == S.ENRAGE:
		_bend.speed.y -= 8.0           # crouches, then ROARS upward
		_dust(22, Vector2.ZERO)


## Leaning toward `dir`: + = to the right. (Straight up or down: a little,
## the way it faces.)
func _lean_of(dir: Vector2) -> float:
	return dir.x if absf(dir.x) > 0.35 else 0.35 * _side


## 0..1: a quick coil, then creeping tighter until the blow.
static func _coil(p: float) -> float:
	return 0.82 * (1.0 - pow(1.0 - clampf(p / 0.35, 0.0, 1.0), 3.0)) + 0.18 * p


## Which side the weapon is drawn back to (0: it points straight ahead).
func _side_of_swing() -> float:
	if _weapons.is_empty() or not is_instance_valid(_weapons[0].node):
		return 0.0
	return clampf(wrapf(_weapons[0].node.rotation, -PI, PI) * 1.5, -1.0, 1.0)


func _pose_boss() -> void:
	var S: Dictionary = body.State
	match _state:
		S.WINDUP:
			_pull = Vector2.from_angle(aim.rotation)
			var p: float = clampf(body.state_time / maxf(body.current_windup, 0.01), 0.0, 1.0)
			var c: float = _coil(p)
			_offset.goal = -_pull * tall * 0.15 * c
			_bend.goal.x -= _lean_of(_pull) * 0.15 * c
			_bend.goal.y -= 0.07 * c
			_blade.goal.x = _side_of_swing() * 0.24 * c     # cocked a little farther back
			if p > 0.7:   # straining to be let go
				_shiver = Vector2(sin(_time * 95.0), cos(_time * 81.0)) * (p - 0.7) * 5.0
		S.ATTACK:
			_offset.goal = _pull * tall * 0.13
			_bend.goal.x += _lean_of(_pull) * 0.17
			_bend.goal.y += 0.03
		S.RECOVER:
			_bend.goal.x += _lean_of(_pull) * 0.06
			_bend.goal.y -= 0.04 + 0.015 * sin(_time * 9.0)     # catching its breath
		S.STAGGER:
			_bend.goal.x -= _lean_of(_toward_foe()) * 0.16
			_bend.goal.y -= 0.03
		S.BROKEN:
			_bend.goal.y -= 0.05 + 0.03 * sin(_time * 7.0)
		S.ENRAGE:
			if _state_time > 0.18:
				_bend.goal.y += 0.16
				_shiver = Vector2(sin(_time * 90.0), cos(_time * 77.0)) * 2.5
		S.IDLE:
			var pace: float = 5.0 if body.enraged else 3.2
			_bend.goal.y += 0.018 * sin(_time * pace)
			_offset.goal.y -= absf(sin(_time * pace * 0.5)) * tall * 0.012


## Rising for the second round: lifted off the floor, shaking with power.
func _pose_rising() -> void:
	var p: float = clampf((body.state_time / body.reborn_time - 0.45) / 0.55, 0.0, 1.0)
	if p <= 0.0:
		return
	_offset.goal.y = -tall * 0.3 * smoothstep(0.0, 0.5, p)
	_bend.goal.y = 0.12 * p
	_shiver = Vector2(sin(_time * 90.0), cos(_time * 77.0)) * 3.0 * p
	_cloth.speed.x += sin(_time * 14.0) * 1.2


## Falling: hang, crash, bounce, lie still (death, and the end of round one).
func fall(tween: Tween, angle: float, time: float) -> void:
	_offset.speed += -_toward_foe() * tall * 4.0
	_bend.speed.y += 2.5
	_cloth.speed.x -= 8.0
	tween.tween_property(visual, "rotation", angle, time * 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(visual, "rotation", angle * 0.9, time * 0.16).set_delay(time * 0.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "rotation", angle, time * 0.14).set_delay(time * 0.96).set_ease(Tween.EASE_IN)
	tween.tween_callback(_thud).set_delay(time * 0.8)


func _thud() -> void:
	body.get_node("/root/Sfx").play("body_fall", -4.0 if is_hero else 1.0, 0.04, clampf(120.0 / tall, 0.75, 1.35))
	_jolt = 0.2
	_offset.speed.y += tall * 1.2
	_dust(20, Vector2.ZERO)


func _pose_hero() -> void:
	var S: Dictionary = body.State
	match _state:
		S.MOVE:
			_bend.goal.y += 0.014 * sin(_time * 3.0) * (1.0 - minf(_run, 1.0))
			_offset.goal.y -= absf(sin(_stride)) * 5.0 * minf(_run, 1.0)
			_bend.goal.x += sin(_stride) * 0.035 * minf(_run, 1.0)
		S.DODGE:
			_bend.goal.x += clampf(body.dodge_direction.x, -1.0, 1.0) * 0.5
			_bend.goal.y -= 0.1
		S.ATTACK:
			var dir: Vector2 = body.attack_direction
			var third: float = 1.6 if body.combo_count >= 3 else 1.0
			if body.state_time < body.attack_windup:
				_offset.goal = -dir * 13.0
				if body.combo_count >= 3:
					_offset.goal.y -= 16.0     # the last blow comes from a leap
				_bend.goal.x -= _lean_of(dir) * 0.38
				_bend.goal.y -= 0.08
			elif body.state_time < body.attack_windup + body.attack_active + body._active_extra:
				_offset.goal = dir * 30.0 * third
				_bend.goal.x += _lean_of(dir) * 0.5 * third
				_bend.goal.y += 0.06
			else:
				_offset.goal = dir * 9.0
				_bend.goal.x += _lean_of(dir) * 0.16
				_bend.goal.y -= 0.05 * third
		S.DEFLECT:
			_bend.goal.x -= _lean_of(_pull) * 0.09
			_bend.goal.y -= 0.06
		S.CRITICAL:
			_offset.goal = body.attack_direction * 12.0
			_bend.goal.x += _lean_of(body.attack_direction) * 0.2
		S.HEAL:
			_bend.goal.x -= _side * 0.12
			_bend.goal.y += 0.03


# ============================ BLADE, DUST, GHOSTS ============================
func _watch_blade(delta: float) -> void:
	if delta <= 0.0 or _weapons.is_empty():
		return
	var w: Dictionary = _weapons[0]
	var node: Node2D = w.node
	if not is_instance_valid(node):
		return
	var turn: float = wrapf(node.rotation - _was_blade, -PI, PI) / delta
	_was_blade = node.rotation
	# A fast swing that stops: the blade's weight carries it on.
	if absf(turn) < absf(_was_blade_speed) * 0.5 and absf(_was_blade_speed) > 9.0:
		_blade.speed.x += clampf(_was_blade_speed * 0.45, -16.0, 16.0)
		_was_blade_speed = 0.0
	elif turn != 0.0:   # (it only turns on physics ticks: skip the frames between)
		_was_blade_speed = turn
	_blade.goal.y = clampf((absf(turn) - 8.0) * 0.006, 0.0, 0.14)
	_blade.step(delta)
	if fx == null or not is_inside_tree():
		return
	fx.tint = tint
	if "current_move" in body and body.has_method("is_unblockable_move") and body.is_unblockable_move():
		fx.tint = Color(1.0, 0.25, 0.15)
	var S: Dictionary = body.State
	var striking: bool = aim.visible and (_state == S.ATTACK or (is_hero and _state == S.CRITICAL))
	for i in _weapons.size():
		var each: Dictionary = _weapons[i]
		if not is_instance_valid(each.node) or (each.far != null and not is_instance_valid(each.far)):
			continue
		var shown: bool = striking and (each.node as Node2D).visible
		if is_hero:
			var raised: float = body.attack_windup if _state == S.ATTACK else 0.0
			if _state == S.CRITICAL and (body.execution == null or not body.execution.cutting):
				shown = false
			if body._cast != "" or body.state_time <= raised:
				shown = false   # only the cut itself leaves light (not raising the blade, an arrow or fire)
		fx.swing(i, aim.global_position + _offset.at, _tip(each) + _offset.at, shown)


func _dust(count: int, dir: Vector2) -> void:
	if fx != null and fx.is_inside_tree():
		fx.dust(body.global_position, dir, count, tall / 100.0)


## Moving very fast: speed lines, and ghosts of a boss left behind.
func _dash_trail(delta: float, v: Vector2, down: bool) -> void:
	_ghost_wait -= delta
	if down or v.length() < 400.0 or fx == null or not fx.is_inside_tree() or visual.modulate.a < 0.4 or not visual.visible:
		return
	if _ghost_wait > 0.0:
		return
	_ghost_wait = 0.045
	fx.streak(body.global_position, v, tall)
	if is_hero or body.has_method("_leave_ghost"):
		return   # (they leave their own)
	GameFeel.leave_ghost(visual, body.get_parent(), pose_now(), tint, 0.4, 0.2)


## Where the figure is DRAWN right now, in the world (for ghosts).
func pose_now() -> Transform2D:
	return body.global_transform * _body_pose() * visual.transform




# ============================ THE PICTURE ============================
## The whole body's bend, around its feet.
func _body_pose() -> Transform2D:
	var stretch: float = clampf(_bend.at.y, -0.3, 0.3)
	var lean: float = clampf(_bend.at.x, -0.6, 0.6)
	var flat: float = _turn if absf(_turn) > 0.25 else (0.25 if _turn >= 0.0 else -0.25)
	var pose := Transform2D(lean * 0.6, Vector2((1.0 - stretch * 0.7) * flat, 1.0 + stretch), 0.0, _offset.at)
	pose.y.x += -pose.y.y * tan(-lean * 0.4)   # (part of the lean is a slant: the feet stay planted)
	return pose


static func _around(pivot: Vector2, angle: float) -> Transform2D:
	return Transform2D(0.0, pivot) * Transform2D(angle, Vector2.ZERO) * Transform2D(0.0, -pivot)


static func _put(item: CanvasItem, t: Transform2D) -> void:
	RenderingServer.canvas_item_set_transform(item.get_canvas_item(), t)


## Right before a frame is drawn: hand the renderer the adjusted figure.
func _pose() -> void:
	if not is_inside_tree() or not is_instance_valid(visual):
		return
	# Shaking runs on REAL time, so a frozen moment (hitstop) still trembles.
	var now: int = Time.get_ticks_usec()
	var real: float = minf((now - _last_usec) / 1000000.0, 0.1)
	_last_usec = now
	var pose: Transform2D = _body_pose()
	if not get_tree().paused:
		_jolt = maxf(_jolt - real, 0.0)
		if _jolt > 0.0:
			_shiver += Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * minf(_jolt * 40.0, 5.0)
	pose.origin += _shiver
	_put(visual, pose * visual.transform)
	# The weapon rides along with the chest; the hit areas stay where they hit.
	var moved: Vector2 = pose * (aim.position * Vector2(0, 1)) - aim.position * Vector2(0, 1)
	var aim_now: Transform2D = aim.transform.translated(moved)
	_put(aim, aim_now)
	var undo: Transform2D = aim_now.affine_inverse() * aim.transform
	for area in _areas:
		_put(area, undo * area.transform)
	for w in _weapons:
		if is_instance_valid(w.node):
			_put(w.node, w.node.transform * Transform2D(clampf(_blade.at.x, -0.7, 0.7), Vector2(1.0 + clampf(_blade.at.y, 0.0, 0.2), 1.0), 0.0, Vector2.ZERO))
	# Head, cloth, legs: each lags, whips and strides on its own.
	var nod: Transform2D = _around(_neck, clampf(_cloth.at.y, -0.3, 0.3))
	for part in _heads:
		if part is Node2D:
			_put(part, nod * part.transform)
		elif part is Control:
			_put(part, nod * part.get_transform())
	for c in _cloths:
		var wind: float = sin(_time * (2.6 + 5.0 * _run) + c[2]) * (0.035 + 0.05 * _run)
		_put(c[0], _around(c[1], clampf(_cloth.at.x, -0.95, 0.95) + wind) * c[0].transform)
	var step: float = minf(_run, 1.0)
	for l in _legs:
		_put(l[0], _around(l[1], sin(_stride + l[2]) * 0.38 * step) * l[0].transform)
	for f in _feet:
		var t: float = _stride + f[1]
		_put(f[0], Transform2D(0.0, Vector2(sin(t) * 6.0, -maxf(cos(t), 0.0) * 5.0) * step) * f[0].transform)
