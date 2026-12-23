class_name DeflectCue
extends Node2D
## THE DEFLECT RING: a ring around the hero that shows WHEN to deflect.
##
##   an attack is coming  -> a burning ring CLOSES IN on a dark groove around you,
##                           and two blades swing together over your head
##   deflect NOW          -> the ring touches the groove, it fills with light and
##                           drains like a clock; the blades cross; "shing!"
##   can.t be deflected   -> a RED spiked saw and arrows tearing apart: dodge
##   the brightest part of the ring is where the attack comes from: face it.
##   after a press: a mark shows where the ring stood (pale green = in time,
##   grey = too early), and a word says so if you got hit.
##
## It watches every attacker at once (bosses, the fox's
## shadow clones, arrows and orbs) and shows the one that will land first.
## Turn it off in Settings ("Deflect timing ring").

## The ring starts closing this long before the hit.
const APPROACH: float = 0.65
## The deflect moment: same as the boss's white flash (BossBase.DEFLECT_CUE).
const WINDOW: float = 0.23
const FAR_RADIUS: float = 120.0
const NEAR_RADIUS: float = 46.0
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
var _heat: float = 0.0                # 0..1: how close the ring is to the target
var _time: float = 0.0
var _quiet: float = 0.0               # just deflected: hide for a moment
var _mark: float = 0.0                # the mark your press left (fades)
var _mark_radius: float = 0.0
var _mark_color := Color.WHITE
var _pressed_ago: float = INF
var _pressed_at: float = INF          # seconds before the hit when you pressed
var _sheet: Polygon2D                 # the floor ring (a shader)
var _blades: Node2D                   # over the head
var _mat: ShaderMaterial

const HALF: float = 170.0
const SQUASH: float = 0.62            # flattened: it lies on the floor


func _ready() -> void:
	_sheet = Polygon2D.new()
	_sheet.polygon = PackedVector2Array([Vector2(-HALF, -HALF * SQUASH), Vector2(HALF, -HALF * SQUASH), Vector2(HALF, HALF * SQUASH), Vector2(-HALF, HALF * SQUASH)])
	_sheet.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	_sheet.texture = _blank()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://effects/deflect_ring.gdshader")
	_mat.set_shader_parameter("half_size", HALF)
	_mat.set_shader_parameter("near_r", NEAR_RADIUS)
	_sheet.material = _mat
	_sheet.z_index = -1   # on the floor, under the fighters
	add_child(_sheet)
	_blades = Node2D.new()
	_blades.z_index = 40
	_blades.material = GameFeel.unshaded()   # visible even in the dark
	_blades.draw.connect(_draw_blades)
	add_child(_blades)
	if player != null and player.has_signal("attack_resolved"):
		player.attack_resolved.connect(_on_resolved)
		player.action_started.connect(_on_action)


## A 1x1 white texture, so the sheet has clean 0..1 UVs.
static var _white: ImageTexture = null

static func _blank() -> Texture2D:
	if _white == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	return _white


func _process(delta: float) -> void:
	_find_threat()
	var was_in: bool = in_window
	in_window = threat_time <= WINDOW
	if in_window and not was_in:
		_flash = 1.0
		get_node("/root/Sfx").play("glint", -3.0 if not threat_unblockable else -6.0, 0.03, 0.8 if threat_unblockable else 1.0)
	_flash = maxf(_flash - delta * 5.0, 0.0)
	_mark = maxf(_mark - delta * 2.4, 0.0)
	_time += delta
	_quiet = maxf(_quiet - delta, 0.0)
	_pressed_ago += delta
	visible = _enabled() and _quiet <= 0.0 and (threat_time <= APPROACH or _flash > 0.0 or _mark > 0.0)
	if visible:
		_update_ring()
		_blades.queue_redraw()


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


## Everything the shader needs to know this frame.
func _update_ring() -> void:
	var t: float = clampf(threat_time / APPROACH, 0.0, 1.0) if threat_time < INF else 0.0
	# 0 when the ring appears, 1 the moment it touches the target.
	var heat: float = clampf((APPROACH - threat_time) / (APPROACH - WINDOW), 0.0, 1.0) if threat_time < INF else 0.0
	var color: Color = _color()
	_mat.set_shader_parameter("tint", color)
	_mat.set_shader_parameter("ring_r", _radius_at(threat_time) if threat_time < INF else 0.0)
	_mat.set_shader_parameter("heat", heat)
	_mat.set_shader_parameter("now", 1.0 if in_window else 0.0)
	_mat.set_shader_parameter("left", clampf(threat_time / WINDOW, 0.0, 1.0) if in_window else 0.0)
	_mat.set_shader_parameter("flash", _flash)
	_mat.set_shader_parameter("peril", 1.0 if threat_unblockable else 0.0)
	_mat.set_shader_parameter("facing", threat_direction.angle())
	_mat.set_shader_parameter("mark_a", _mark)
	_mat.set_shader_parameter("mark_r", _mark_radius)
	_mat.set_shader_parameter("mark_color", _mark_color)
	_sheet.modulate.a = 1.0 if threat_time < INF else maxf(_flash, _mark)
	_heat = heat if t > 0.0 else 0.0


func _color() -> Color:
	var settings: Node = get_node_or_null("/root/Settings")
	var cb: bool = settings != null and "colorblind" in settings and settings.colorblind
	if threat_unblockable:
		return settings.peril_color() if cb else RED
	return settings.cue_color() if cb else GOLD


## The ring touches the target exactly when the window opens.
func _radius_at(time: float) -> float:
	return lerpf(NEAR_RADIUS, FAR_RADIUS, clampf((time - WINDOW) / (APPROACH - WINDOW), 0.0, 1.0))


# ================= THE BLADES over the hero's head =================
## The same clock where your eyes are: two blades swing together and CROSS
## the instant you can deflect. Peril: no blades, a red sign to get away.
const BLADES_AT := Vector2(0, -122)

func _draw_blades() -> void:
	var n: Node2D = _blades
	var color: Color = _color()
	if _flash <= 0.0 and threat_time > APPROACH:
		return
	var alpha: float = clampf(_heat * 3.0, 0.0, 1.0) if not in_window else 1.0
	if threat_time == INF:
		alpha = _flash
	var c: Vector2 = BLADES_AT
	if threat_unblockable:
		_draw_escape(n, c, color, alpha)
		return
	var pop: float = 1.0 + 0.45 * _flash
	# (they speed up as they close, like a real cut)
	var open: float = 1.0 - _heat * _heat if not in_window and threat_time < INF else 0.0
	for side in [-1.0, 1.0]:
		var hand: Vector2 = c + Vector2(side * (15.0 + 24.0 * open), 13.0) * pop
		var angle: float = -PI / 2.0 - side * lerpf(0.86, -0.5, open)
		_katana(n, hand, angle, 40.0 * pop, side, color, alpha)
	if in_window or _flash > 0.0:
		# The spark where they meet.
		var s: float = (9.0 + 16.0 * _flash)
		var white := Color(1, 1, 1, alpha)
		for k in 2:
			var arm: Vector2 = Vector2.RIGHT.rotated(k * PI / 2.0) * s * (1.0 if k == 1 else 1.7)
			var thin: Vector2 = arm.orthogonal().normalized() * 2.6
			n.draw_colored_polygon(PackedVector2Array([c - arm, c + thin, c + arm, c - thin]), white)
		n.draw_circle(c, 5.0 + 5.0 * _flash, Color(color, 0.5 * alpha))


func _katana(n: Node2D, hand: Vector2, angle: float, length: float, side: float, color: Color, alpha: float) -> void:
	var d := Vector2.from_angle(angle)
	var s: Vector2 = d.orthogonal() * side
	var blade := PackedVector2Array([hand + s * 1.8, hand + d * length * 0.55 + s * 3.4, hand + d * length + s * 1.2,
		hand + d * length * 0.55 - s * 0.6, hand - s * 1.8])
	var edge := blade.duplicate()
	edge.append(blade[0])
	n.draw_polyline(edge, Color(0.02, 0.01, 0.02, alpha), 4.5, true)
	n.draw_colored_polygon(blade, Color(Color(0.8, 0.8, 0.84).lerp(color.lightened(0.45), _heat if not in_window else 1.0), alpha))
	n.draw_line(hand - s * 5.0, hand + s * 5.0, Color(color, alpha), 2.5)
	n.draw_line(hand, hand - d * 10.0, Color(0.02, 0.01, 0.02, alpha), 5.0)
	n.draw_line(hand, hand - d * 9.0, Color(color.darkened(0.35), alpha), 2.5)


## PERIL: two arrows tearing apart, sideways from the blow: dodge!
func _draw_escape(n: Node2D, c: Vector2, color: Color, alpha: float) -> void:
	var beat: float = 0.5 + 0.5 * sin(_time * 26.0)
	var push: float = 5.0 * beat + 6.0 * _flash
	for side in [-1.0, 1.0]:
		for k in 2:
			var x: float = side * (12.0 + k * 11.0 + push)
			var pts := PackedVector2Array([c + Vector2(x, -11), c + Vector2(x + side * 9.0, 0), c + Vector2(x, 11)])
			n.draw_polyline(pts, Color(0.05, 0.0, 0.0, alpha), 8.0, true)
			n.draw_polyline(pts, Color(color.lightened(0.25 * beat), alpha * (1.0 - 0.3 * k)), 4.0, true)
	var d := PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 0), c + Vector2(0, 8), c + Vector2(-6, 0)])
	n.draw_colored_polygon(d, Color(color.lightened(0.5), alpha))


# ================= WHAT YOUR PRESS WAS WORTH =================
## You pressed deflect: the ring leaves a mark where it stood.
func _on_action(what: String) -> void:
	if what != "deflect":
		return
	_pressed_ago = 0.0
	_pressed_at = threat_time
	if threat_time > APPROACH or threat_unblockable:
		return
	_mark = 1.0
	_mark_radius = _radius_at(threat_time)
	_mark_color = Color(0.75, 1.0, 0.9) if in_window else Color(0.62, 0.62, 0.7)


## Hit although you pressed? Say what went wrong.
func _on_resolved(result: String, attack: Node) -> void:
	if result == "deflected":
		_quiet = 0.16   # done: the clash takes over
		_flash = 0.0
	if result != "hit" or not _enabled() or _pressed_ago > 0.7 or _pressed_at == INF:
		return
	if attack != null and "unblockable" in attack and attack.unblockable:
		GameFeel.floating_text(player.get_parent(), player.global_position + Vector2(0, -140), "CAN'T DEFLECT: DODGE", _color_of(true), 15)
	elif _pressed_at > WINDOW:
		GameFeel.floating_text(player.get_parent(), player.global_position + Vector2(0, -140), "TOO EARLY", Color(0.78, 0.76, 0.72), 16)
	elif "deflect_spam" in player and player.deflect_spam > 0:
		GameFeel.floating_text(player.get_parent(), player.global_position + Vector2(0, -140), "MASHING: ONE PRESS", Color(0.78, 0.76, 0.72), 15)
	_pressed_ago = INF


func _color_of(peril: bool) -> Color:
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("peril_color"):
		return settings.peril_color() if peril else settings.cue_color()
	return RED if peril else GOLD
