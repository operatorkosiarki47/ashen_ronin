extends Node2D
## A GROUND STRIKE: a boss marks a spot on the floor with a red circle.
## The circle fills up (a countdown)... then something crashes down on it.
## What it is depends on "style" (same danger, different look and sound):
##   "lightning" - the shaman's bolt from the sky
##   "arrows"    - the archer's arrow rain
##   "rubble"    - rocks falling after the rhino crashes into a wall
##   "eruption"  - the ground bursting after the warden's slam
##   "chain"     - the jailer's chain smashing down
##
## UNBLOCKABLE: a red circle can't be deflected. Step out of it, or dodge
## through the strike (the dodge's invincibility saves you).

@export var delay: float = 0.9      # from the warning circle appearing to the bolt
@export var radius: float = 70.0
@export var damage: float = 24.0
@export var style: String = "lightning"

const BOLT_TIME: float = 0.18

@onready var ring: Line2D = $Ring
@onready var fill: Polygon2D = $Fill
@onready var bolt: Line2D = $Bolt
@onready var hitbox: Hitbox = $Hitbox

var time: float = 0.0
var struck: bool = false
var caster: Node = null   # the shaman, for stats


func _ready() -> void:
	add_to_group("lightning")
	material = GameFeel.unshaded()   # the warning stays bright in the dark
	for child in get_children():
		if child is CanvasItem and child != hitbox:
			child.use_parent_material = true
	add_to_group("ground_strike")
	hitbox.damage = damage
	hitbox.unblockable = true
	hitbox.attacker = self   # knockback pushes you away from the circle's center
	# The hit area IS the drawn circle: it hits if your FEET are inside it.
	hitbox.ground_radii = Vector2(radius, radius * 0.5)
	var circle := PackedVector2Array()
	for i in 49:
		var a: float = TAU * i / 48.0
		circle.append(Vector2(cos(a) * radius, sin(a) * radius * 0.5))  # squashed: it's on the floor
	ring.points = circle
	fill.polygon = circle
	fill.scale = Vector2.ZERO
	fill.use_parent_material = false
	fill.material = preload("res://effects/paint_noise.gd").material("res://enemies/strike_fill.gdshader", {"radius": radius, "seed": randf()})
	bolt.visible = false


func _physics_process(delta: float) -> void:
	time += delta
	if not struck:
		var p: float = minf(time / delay, 1.0)
		fill.scale = Vector2.ONE * p                 # the circle fills up: a countdown
		ring.modulate.a = 0.5 + 0.5 * sin(time * 30.0) if p > 0.7 else 1.0  # flickers just before
		if time >= delay:
			_strike()
	elif time >= delay + BOLT_TIME:
		hitbox.stop()
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.25)
		tween.tween_callback(queue_free)
		set_physics_process(false)


func _strike() -> void:
	struck = true
	hitbox.start()
	fill.color = Color(0.86, 0.85, 0.83, 0.62)   # the ash on the floor lights up
	match style:
		"lightning":
			# A jagged bolt from the sky down to the circle: thin, pale, dying.
			var points := PackedVector2Array()
			var y: float = -700.0
			while y < 0.0:
				points.append(Vector2(randf_range(-18.0, 18.0), y))
				y += randf_range(28.0, 70.0)
			points.append(Vector2.ZERO)
			bolt.points = points
			bolt.visible = true
			_dress_bolt(points)
			_dust(12, Color(0.55, 0.57, 0.58))
			Sfx.play("thunder", -2.0)
			GameFeel.shockwave(get_parent(), global_position, Color(0.74, 0.8, 0.84, 0.85), radius * 1.3)
		"arrows":
			for i in 6:   # arrows stuck in the ground, feathers up
				var shaft: Polygon2D = _debris(PackedVector2Array([Vector2(-1, -24), Vector2(1, -24), Vector2(1, 0), Vector2(-1, 0)]), Color(0.36, 0.31, 0.26))
				_bit(shaft, PackedVector2Array([Vector2(0, -15), Vector2(-4, -19), Vector2(-3.4, -28), Vector2(0, -24), Vector2(3.6, -27), Vector2(3.8, -18)]), Color(0.22, 0.21, 0.23))
				_bit(shaft, PackedVector2Array([Vector2(-0.4, -16), Vector2(0.5, -16), Vector2(0.5, -26), Vector2(-0.4, -26)]), Color(0.6, 0.57, 0.52))
			_dust(6, Color(0.4, 0.39, 0.38))
			Sfx.play("arrow_thunk", 0.0)
			Sfx.play("bow_release", -6.0)
		"rubble":
			for i in 4:
				var rock: Polygon2D = _debris(PackedVector2Array([Vector2(-15, 1), Vector2(-12, -14), Vector2(-3, -21), Vector2(8, -18), Vector2(15, -6), Vector2(11, 4), Vector2(-4, 5)]), Color(0.23, 0.225, 0.225))
				_bit(rock, PackedVector2Array([Vector2(-12, -13), Vector2(-3, -20), Vector2(7, -17), Vector2(1, -9), Vector2(-7, -7)]), Color(0.47, 0.455, 0.44))
				_bit(rock, PackedVector2Array([Vector2(-14, 0), Vector2(-12, -12), Vector2(-7, -7), Vector2(-5, 4)]), Color(0.33, 0.32, 0.315))
			_dust(12, Color(0.42, 0.41, 0.4))
			Sfx.play("slam", -2.0)
			GameFeel.shockwave(get_parent(), global_position, Color(0.62, 0.6, 0.57, 0.75), radius * 1.2)
		"eruption":
			for i in 5:   # slabs of the burnt floor thrown up, still glowing at the foot
				var slab: Polygon2D = _spike(9.0, 40.0, Color(0.2, 0.18, 0.18), Color(0.4, 0.36, 0.34))
				_bit(slab, PackedVector2Array([Vector2(-8, 0), Vector2(-5, -8), Vector2(-1, -4), Vector2(3, -11), Vector2(8, 0)]), Color(0.85, 0.42, 0.18))
			_dust(12, Color(0.46, 0.36, 0.31))
			Sfx.play("slam", -3.0)
			GameFeel.shockwave(get_parent(), global_position, Color(0.86, 0.5, 0.28, 0.85), radius * 1.3)
		"blood":
			for i in 6:   # thorns of old blood
				_spike(5.5, 34.0, Color(0.23, 0.045, 0.05), Color(0.52, 0.13, 0.12))
			_dust(9, Color(0.34, 0.11, 0.11))
			Sfx.play("slam", -6.0, 0.2)
			GameFeel.shockwave(get_parent(), global_position, Color(0.72, 0.18, 0.16, 0.8), radius * 1.2)
		"souls":
			for i in 5:   # the hands of the buried
				_hand()
			_dust(10, Color(0.5, 0.58, 0.55))
			Sfx.play("thunder", -10.0, 0.2)
			GameFeel.shockwave(get_parent(), global_position, Color(0.68, 0.8, 0.75, 0.75), radius * 1.2)
		"ice":
			for i in 6:   # splinters of black winter
				_spike(6.5, 42.0, Color(0.38, 0.45, 0.5), Color(0.8, 0.87, 0.9))
			_dust(8, Color(0.62, 0.68, 0.72))
			Sfx.play("ice_break", -5.0, 0.12, 1.15)
			GameFeel.shockwave(get_parent(), global_position, Color(0.72, 0.81, 0.87, 0.8), radius * 1.2)
		"sun":
			# A spear of dead light, straight down: a burnt core in a pale sheath.
			for w in [[radius * 0.62, Color(0.85, 0.36, 0.14, 0.3)], [radius * 0.26, Color(1.0, 0.72, 0.42, 0.75)], [radius * 0.12, Color(0.05, 0.02, 0.02, 1.0)]]:
				var beam := Polygon2D.new()
				beam.polygon = PackedVector2Array([Vector2(-w[0] * 0.55, -900), Vector2(w[0] * 0.55, -900), Vector2(w[0], -6), Vector2(0, w[0] * 0.3), Vector2(-w[0], -6)])
				beam.vertex_colors = PackedColorArray([Color(w[1], 0.0), Color(w[1], 0.0), w[1], w[1], w[1]])
				beam.use_parent_material = true
				add_child(beam)
				create_tween().tween_property(beam, "scale:x", 0.0, 0.3).set_ease(Tween.EASE_IN)
			_dust(10, Color(0.5, 0.36, 0.28))
			Sfx.play("thunder", -8.0, 0.08, 0.75)
			GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.55, 0.28, 0.85), radius * 1.3)
		"chain":
			for i in 3:
				var link: Polygon2D = _debris(PackedVector2Array([Vector2(-17, -1), Vector2(-13, -5), Vector2(13, -5), Vector2(17, -1), Vector2(17, 2), Vector2(13, 5), Vector2(-13, 5), Vector2(-17, 2)]), Color(0.24, 0.22, 0.215))
				_bit(link, PackedVector2Array([Vector2(-15, -2), Vector2(-12, -4), Vector2(12, -4), Vector2(15, -2)]), Color(0.52, 0.49, 0.47))
				_bit(link, PackedVector2Array([Vector2(-11, -1.5), Vector2(11, -1.5), Vector2(11, 2), Vector2(-11, 2)]), Color(0.06, 0.055, 0.06))
			_dust(8, Color(0.42, 0.39, 0.37))
			Sfx.play("chain", -2.0)
			GameFeel.shockwave(get_parent(), global_position, Color(0.6, 0.58, 0.56, 0.75), radius * 1.1)
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player.global_position.distance_to(global_position) < 500.0:
		player.shake(5.0, 0.2)


## Seconds until the bolt lands (INF once it has).
func time_until_strike() -> float:
	return INF if struck else delay - time


## A bit of debris (arrow, rock, spike...) popping up somewhere in the circle.
func _debris(shape: PackedVector2Array, color: Color) -> Polygon2D:
	var piece := Polygon2D.new()
	piece.polygon = shape
	piece.color = color
	piece.use_parent_material = true
	var a: float = randf() * TAU
	var r: float = sqrt(randf()) * radius * 0.8
	piece.position = Vector2(cos(a) * r, sin(a) * r * 0.5)
	piece.rotation = randf_range(-0.4, 0.4)
	piece.z_index = 3   # above the circle
	add_child(piece)
	_ink(piece, shape)
	piece.scale = Vector2(1.0, 0.0)
	create_tween().tween_property(piece, "scale", Vector2.ONE, 0.08)
	return piece


## A lighter (or darker) plane painted on a piece.
func _bit(on: Node2D, shape: PackedVector2Array, color: Color) -> void:
	var bit := Polygon2D.new()
	bit.polygon = shape
	bit.color = color
	bit.use_parent_material = true
	on.add_child(bit)


## The dark contour every painted thing here has.
func _ink(on: Node2D, shape: PackedVector2Array) -> void:
	var line := Line2D.new()
	line.points = shape
	line.closed = true
	line.width = 1.6
	line.default_color = Color(0.03, 0.03, 0.035, 0.95)
	line.use_parent_material = true
	on.add_child(line)


## A crooked spike with a lit side, never twice the same.
func _spike(wide: float, high: float, dark: Color, light: Color) -> Polygon2D:
	var h: float = high * randf_range(0.65, 1.1)
	var lean: float = randf_range(-6.0, 6.0)
	var knee := Vector2(lean * 0.2, -h * 0.5)
	var tip := Vector2(lean, -h)
	var piece: Polygon2D = _debris(PackedVector2Array([Vector2(-wide, 0), knee + Vector2(-wide * 0.6, 0), tip, knee + Vector2(wide * 0.45, 3), Vector2(wide, 0)]), dark)
	_bit(piece, PackedVector2Array([Vector2(-wide * 0.85, 0), knee + Vector2(-wide * 0.5, 0), tip, knee + Vector2(-wide * 0.05, 2), Vector2(-wide * 0.2, 0)]), light)
	return piece


## A skeletal hand and forearm, clawing out of the floor.
func _hand() -> void:
	var arm: Polygon2D = _debris(PackedVector2Array([Vector2(-2.6, 0), Vector2(-1.8, -13), Vector2(-3.6, -18), Vector2(3.4, -18), Vector2(1.8, -13), Vector2(2.6, 0)]), Color(0.5, 0.56, 0.53))
	_bit(arm, PackedVector2Array([Vector2(-0.4, 0), Vector2(-0.3, -13), Vector2(0.5, -13), Vector2(0.6, 0)]), Color(0.1, 0.12, 0.12))
	for f in [[-3.0, -7.5, -25.0, -5.0, -31.0], [-1.2, -2.6, -28.0, -0.6, -35.0], [0.9, 2.0, -28.0, 3.6, -34.0], [2.8, 6.0, -24.0, 6.6, -29.0]]:
		var bend: float = randf_range(-1.5, 1.5)
		for look in [[3.4, Color(0.03, 0.03, 0.035, 0.95)], [1.9, Color(0.74, 0.8, 0.76)]]:
			var finger := Line2D.new()
			finger.points = PackedVector2Array([Vector2(f[0], -17.0), Vector2(f[1], f[2]), Vector2(f[3] + bend, f[4])])
			finger.width = look[0]
			finger.default_color = look[1]
			finger.joint_mode = Line2D.LINE_JOINT_ROUND
			finger.use_parent_material = true
			arm.add_child(finger)


## The bolt's faint halo and the side branches that never reach the ground.
func _dress_bolt(points: PackedVector2Array) -> void:
	var taper := Curve.new()
	taper.add_point(Vector2(0, 0.35))
	taper.add_point(Vector2(1, 1))
	bolt.width_curve = taper
	var halo := Line2D.new()
	halo.points = points
	halo.width = 20.0
	halo.width_curve = taper
	halo.default_color = Color(0.5, 0.6, 0.66, 0.2)
	halo.use_parent_material = true
	halo.show_behind_parent = true
	bolt.add_child(halo)
	var thin := Curve.new()
	thin.add_point(Vector2(0, 1))
	thin.add_point(Vector2(1, 0.1))
	for k in 4:
		var from: Vector2 = points[randi_range(1, maxi(points.size() - 3, 1))]
		var side: float = 1.0 if k % 2 == 0 else -1.0
		var line := PackedVector2Array([from])
		for j in 4:
			from += Vector2(side * randf_range(6.0, 26.0), randf_range(12.0, 40.0))
			line.append(from)
		var branch := Line2D.new()
		branch.points = line
		branch.width = 2.6
		branch.width_curve = thin
		branch.default_color = Color(0.7, 0.76, 0.79, 0.8)
		branch.use_parent_material = true
		bolt.add_child(branch)


## Ash thrown up from the circle.
func _dust(amount: int, color: Color) -> void:
	var puff := CPUParticles2D.new()
	puff.amount = amount
	puff.one_shot = true
	puff.explosiveness = 0.95
	puff.lifetime = 0.42
	puff.texture = FlickerLight.soft_texture()
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	puff.emission_rect_extents = Vector2(radius * 0.7, radius * 0.3)
	puff.direction = Vector2(0, -1)
	puff.spread = 60.0
	puff.gravity = Vector2(0, -20)
	puff.initial_velocity_min = 25.0
	puff.initial_velocity_max = 95.0
	puff.scale_amount_min = radius * 0.0022
	puff.scale_amount_max = radius * 0.0048
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(color, 0.55), Color(color.darkened(0.4), 0.0)])
	puff.color_ramp = g
	puff.z_index = 3
	puff.use_parent_material = true
	add_child(puff)
	puff.emitting = true
