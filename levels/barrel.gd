extends StaticBody2D
## AN EXPLODING BARREL. Solid, like a pillar (its footprint blocks you).
##
## Cut it with your sword or hit it with a knife: the fuse catches, it hisses
## and flashes for a moment... then BOOM. The blast hurts EVERYONE whose
## feet are in it: the boss (damage and a big blow to its posture) and you.
## Hit it, then get away (or lure the boss next to it first).
##   - a charging rhino that crashes into one sets it off at once
##   - an explosion sets off barrels near it (chain reactions!)
##   - a lava vent or a falling rock sets it off too (levels/hazard.gd)

const FOOTPRINT := Vector2(34, 16)
const HEIGHT: float = 44.0
const FUSE: float = 0.7              # seconds from being hit to the blast
const CHAIN_FUSE: float = 0.18       # set off by another explosion
const BLAST_RADII := Vector2(150, 90)   # the blast on the floor (an ellipse)
const PLAYER_DAMAGE: float = 22.0
const BOSS_DAMAGE: float = 30.0
const BOSS_POSTURE: float = 45.0

var lit: bool = false
var exploded: bool = false
var _fuse_left: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	add_to_group("barrel")
	collision_layer = 1
	collision_mask = 0
	var feet := CollisionShape2D.new()
	var poly := ConvexPolygonShape2D.new()
	poly.points = _ellipse(Vector2.ZERO, FOOTPRINT * 0.5, 12)
	feet.shape = poly
	add_child(feet)
	# Where blades find it: a box around its body, on the "enemy hurtbox"
	# layer, so the player's sword and knives can hit it (bosses' can't).
	var hurt := Hurtbox.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 4
	hurt.collision_mask = 0
	var box := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(FOOTPRINT.x + 6, HEIGHT)
	box.shape = rect
	box.position = Vector2(0, -HEIGHT * 0.5)
	hurt.add_child(box)
	add_child(hurt)
	hurt.entity = self
	set_process(false)


## The player's sword or knife hits it.
func receive_hit(_attack: Hitbox) -> String:
	if exploded:
		return "dodged"
	light(FUSE)
	return "hit"


## A charging rhino crashes into it (enemies/rhino.gd calls this on props).
func crack() -> bool:
	light(0.0)
	return true


## Catch fire: explode in `fuse` seconds (a shorter fuse wins).
func light(fuse: float) -> void:
	if exploded:
		return
	if lit and fuse >= _fuse_left:
		return
	if not lit:
		get_node("/root/Sfx").play("vanish", -6.0, 0.05, 1.6)   # the fuse hisses
		GameFeel.spark(get_parent(), global_position + Vector2(0, -HEIGHT), Color(1.0, 0.7, 0.3), 16.0)
	lit = true
	_fuse_left = fuse
	set_process(true)
	if fuse <= 0.0:
		explode.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	if lit and not exploded:
		_fuse_left -= delta
		if _fuse_left <= 0.0:
			explode()
	queue_redraw()


func explode() -> void:
	if exploded:
		return
	exploded = true
	var parent: Node = get_parent()
	var at: Vector2 = global_position
	collision_layer = 0
	$Hurtbox.collision_layer = 0
	if get_parent().has_method("map_things"):
		get_parent().map_things()   # the way is clear now
	get_node("/root/Sfx").play("explosion", 1.0, 0.05)
	GameFeel.impact(parent, at + Vector2(0, -HEIGHT * 0.5), Vector2.ZERO, Color(1.0, 0.55, 0.15), 2.4)
	GameFeel.shockwave(parent, at, Color(1.0, 0.55, 0.2, 0.9), BLAST_RADII.x, BLAST_RADII.y / BLAST_RADII.x)
	GameFeel.spark(parent, at + Vector2(0, -HEIGHT * 0.5), Color(1.0, 0.8, 0.4), 120.0)
	var light := FlickerLight.make(Color(1.0, 0.55, 0.2), 520.0, 1.6, false)
	parent.add_child(light)
	light.global_position = at + Vector2(0, -30)
	var fade := light.create_tween()
	fade.tween_property(light, "energy", 0.0, 0.5)
	fade.tween_callback(light.queue_free)
	_scorch(parent, at)
	blast(get_tree(), at, BLAST_RADII, PLAYER_DAMAGE, BOSS_DAMAGE, BOSS_POSTURE, self)
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if p != null and p.has_method("shake"):
		p.shake(9.0, 0.35)
	queue_free()


## Hurt whoever stands in the ellipse `radii` around `at` (feet inside),
## and set off barrels in it. Shared with the hazards.
static func blast(tree: SceneTree, at: Vector2, radii: Vector2, player_damage: float, boss_damage: float, boss_posture: float, source: Node = null) -> void:
	for p in tree.get_nodes_in_group("player"):
		if _inside(p.global_position, at, radii) and p.has_method("receive_blast"):
			p.receive_blast(player_damage, at)
	for b in tree.get_nodes_in_group("boss"):
		if _inside(b.global_position, at, radii) and b.has_method("receive_blast"):
			if b.receive_blast(boss_damage, boss_posture) and source != null and is_instance_valid(source) and source.is_in_group("barrel"):
				tree.root.get_node("Progress").unlock("fireworks")
	for barrel in tree.get_nodes_in_group("barrel"):
		if barrel != source and _inside(barrel.global_position, at, radii * 1.1):
			barrel.light(CHAIN_FUSE)


static func _inside(feet: Vector2, at: Vector2, radii: Vector2) -> bool:
	var d: Vector2 = feet - at
	return (d.x * d.x) / (radii.x * radii.x) + (d.y * d.y) / (radii.y * radii.y) <= 1.0


## A black burn mark on the floor, fading away slowly.
func _scorch(parent: Node, at: Vector2) -> void:
	var mark := Polygon2D.new()
	mark.polygon = _ellipse(Vector2.ZERO, Vector2(BLAST_RADII.x * 0.55, BLAST_RADII.y * 0.5), 20)
	mark.color = Color(0.04, 0.03, 0.03, 0.6)
	mark.z_index = -8
	parent.add_child(mark)
	mark.global_position = at
	var tween := mark.create_tween()
	tween.tween_interval(6.0)
	tween.tween_property(mark, "modulate:a", 0.0, 3.0)
	tween.tween_callback(mark.queue_free)


func _draw() -> void:
	var w: float = FOOTPRINT.x * 0.5
	var wood := Color(0.36, 0.22, 0.13)
	var band := Color(0.18, 0.16, 0.16)
	draw_colored_polygon(_ellipse(Vector2(5, -2), Vector2(w * 1.3, FOOTPRINT.y * 0.7), 14), Color(0, 0, 0, 0.35))
	# The body, slightly bulging, lit from the left.
	var body := PackedVector2Array([Vector2(-w, -2), Vector2(-w - 3, -HEIGHT * 0.5), Vector2(-w, -HEIGHT), Vector2(w, -HEIGHT), Vector2(w + 3, -HEIGHT * 0.5), Vector2(w, -2)])
	var flash: float = 0.0
	if lit:
		flash = 0.5 + 0.5 * sin(_t * (14.0 + 30.0 * (1.0 - clampf(_fuse_left / FUSE, 0.0, 1.0))))
	draw_colored_polygon(body, wood.lerp(Color(1.0, 0.35, 0.15), flash * 0.6))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.3, -2), Vector2(w, -2), Vector2(w + 3, -HEIGHT * 0.5), Vector2(w, -HEIGHT), Vector2(w * 0.3, -HEIGHT)]), Color(0, 0, 0, 0.25))
	for y in [-8.0, -HEIGHT * 0.5, -HEIGHT + 6.0]:
		draw_line(Vector2(-w - 2, y), Vector2(w + 2, y), band, 3.0)
	# The lid, and a red mark: a warning.
	draw_colored_polygon(_ellipse(Vector2(0, -HEIGHT), Vector2(w, 5), 12), wood.lightened(0.15))
	var mark := Vector2(-2, -HEIGHT * 0.5 - 7)
	draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -6), mark + Vector2(5, 3), mark + Vector2(-5, 3)]), Color(0.85, 0.15, 0.08))
	# The fuse on top: a spark while it burns.
	draw_line(Vector2(4, -HEIGHT - 2), Vector2(9, -HEIGHT - 10), Color(0.6, 0.55, 0.4), 1.5)
	if lit:
		draw_circle(Vector2(9, -HEIGHT - 11), 3.0 + 2.0 * flash, Color(1.0, 0.85, 0.4, 0.95))


static func _ellipse(center: Vector2, radii: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts
