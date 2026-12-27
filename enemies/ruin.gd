extends Node
## HE COMES APART. Watches a boss's health: cracks spread over his painted body
## (effects/figure_ruin.gdshader), and at set moments a piece of him breaks off,
## flies, bounces and stays lying on the floor. What is lost stays lost: he rises
## for his second phase as broken as he fell, and gets worse.
## Only the picture: hit areas, reach and timing are untouched.

## Who loses what, and when: [how worn he is (0..1), the parts, what they are made of].
## 0 .. 0.55 is the first bar, 0.55 .. 1 the second one.
const BREAKS := {
	"iron_warden": [[0.14, ["Visual/SpiresBack"], "iron"], [0.3, ["Visual/HornBack"], "bone"], [0.44, ["Visual/PauldronFront", "Visual/SpiresFront"], "iron"], [0.66, ["Visual/HornFront"], "bone"], [0.78, ["Visual/PauldronBack"], "iron"], [0.9, ["Visual/Cape", "Visual/Tabard"], "cloth"]],
	"jailer": [[0.14, ["Visual/Keys"], "iron"], [0.3, ["Visual/LanternGibbet"], "iron"], [0.44, ["Visual/Apron"], "cloth"], [0.68, ["Visual/CageIron"], "iron"], [0.85, ["Visual/CageBack"], "iron"]],
	"rhino": [[0.14, ["Visual/HornStub"], "bone"], [0.3, ["Visual/TattersMoss"], "cloth"], [0.44, ["Visual/TailBones"], "bone"], [0.66, ["Visual/Graves"], "stone"], [0.85, ["Visual/Slabs"], "stone"]],
	"archer": [[0.15, ["Visual/MaskRag"], "cloth"], [0.32, ["Visual/FeatherRuff"], "feather"], [0.46, ["Visual/Mantle"], "feather"], [0.7, ["Visual/Quiver"], "wood"], [0.88, ["Visual/Cloak"], "feather"]],
	"duelist": [[0.16, ["Visual/PauldronShards"], "glass"], [0.42, ["Visual/CrownMirror"], "glass"], [0.68, ["Visual/HeadRuff"], "cloth"], [0.86, ["Visual/Mask"], "glass"]],
	"blood_monk": [[0.16, ["Visual/Papers"], "cloth"], [0.3, ["Visual/Shoulder"], "bone"], [0.45, ["Visual/TabardPapers"], "cloth"], [0.68, ["Visual/CrownThorns"], "wood"], [0.86, ["Visual/PrayerArm"], "bone"]],
	"frost_widow": [[0.16, ["Visual/Bouquet"], "wood"], [0.32, ["Visual/HemIce"], "ice"], [0.46, ["Visual/Veil"], "cloth"], [0.68, ["Visual/Crown"], "ice"], [0.86, ["Visual/TrainVeil"], "cloth"]],
	"shaman": [[0.16, ["Visual/KeysCharms"], "bone"], [0.36, ["Visual/Antler2"], "bone"], [0.5, ["Visual/CloakMantle"], "cloth"], [0.7, ["Visual/Antler"], "bone"], [0.87, ["Visual/Jaw", "Visual/OldArm"], "bone"]],
	"grave_reaper": [[0.16, ["Visual/TabardStole"], "cloth"], [0.32, ["Visual/TailRope", "Visual/Rope"], "cloth"], [0.48, ["Visual/LongArm"], "bone"], [0.72, ["Visual/TatterSleeve"], "cloth"], [0.88, ["Visual/CloakCowl"], "cloth"]],
	"fox": [[0.16, ["Visual/HeadPaper"], "cloth"], [0.32, ["Visual/VeilSheer"], "cloth"], [0.48, ["Visual/HeadEarFar"], "bone"], [0.7, ["Visual/KnotTail"], "cloth"], [0.88, ["Visual/HeadEar"], "bone"]],
	"bell_toller": [[0.16, ["Visual/HoodRag"], "cloth"], [0.34, ["Visual/TattersRope"], "cloth"], [0.48, ["Visual/Apron"], "cloth"], [0.72, ["Visual/RopeBelt"], "cloth"], [0.86, ["Visual/ArmBack"], "bone"]],
	"ronin": [[0.16, ["Visual/Pauldron"], "iron"], [0.34, ["Visual/Swords"], "iron"], [0.5, ["Visual/CapeMantle"], "cloth"], [0.7, ["Visual/Hat/Brim", "Visual/Hat/HatEmbers", "Visual/HatBack"], "wood"], [0.88, ["Visual/ScarfTail"], "cloth"]],
	"black_sun": [[0.12, ["Visual/HaloShardA"], "stone"], [0.26, ["Visual/CloakMantle"], "cloth"], [0.45, ["Visual/HaloShardB"], "stone"], [0.6, ["Visual/ArmsBack"], "bone"], [0.75, ["Visual/CrownRays"], "iron"], [0.9, ["Visual/TabardStole"], "cloth"]],
}

## What it is made of: [splinter colour, weight (cloth floats), sound, its pitch]
const STUFF := {
	"iron": [Color(0.5, 0.5, 0.52), 1.0, "mat_metal", 0.75], "bone": [Color(0.72, 0.67, 0.56), 0.9, "mat_bone", 0.85],
	"stone": [Color(0.5, 0.48, 0.45), 1.1, "mat_stone", 0.8], "glass": [Color(0.8, 0.86, 0.94), 0.9, "mat_ice", 1.1],
	"ice": [Color(0.78, 0.87, 0.95), 0.9, "mat_ice", 0.9], "wood": [Color(0.4, 0.33, 0.27), 0.8, "mat_bone", 0.65],
	"cloth": [Color(0.3, 0.27, 0.26), 0.28, "mat_flesh", 0.8], "feather": [Color(0.33, 0.32, 0.33), 0.2, "mat_flesh", 1.1],
}
const STAYS: float = 14.0     # how long a lost piece lies there

var boss: Node2D
var wear: float = 0.0         # only ever grows
var lost: int = 0             # (tests)
var _shown: float = 0.0
var _shock: float = 0.0
var _mat: ShaderMaterial
var _list: Array = []
var _cinders: CPUParticles2D


static func attach(to: Node2D, who: String) -> Node:
	var r: Node = load("res://enemies/ruin.gd").new()
	r.name = "Ruin"
	r.boss = to
	r._list = BREAKS.get(who, []).duplicate(true)
	r._mat = ShaderMaterial.new()
	r._mat.shader = load("res://effects/figure_ruin.gdshader")
	LightMap.wear(r._mat)
	r._mat.set_shader_parameter("seed", float(hash(who) % 50))
	r._mat.set_shader_parameter("inner", Vector3(to.second_phase_aura.r, to.second_phase_aura.g, to.second_phase_aura.b))
	var plain: Material = preload("res://effects/figure_skin.gd")._lit()
	for part in to.get_node("Visual").find_children("*", "Polygon2D", true, false):
		if part.material == plain:
			part.material = r._mat
	to.add_child(r)
	return r


## How far gone he is: the first bar counts to 0.55, the last to 1.
func _now() -> float:
	var left: float = clampf(boss.health / maxf(boss.max_health, 1.0), 0.0, 1.0)
	var part: Vector2 = boss.wear_range() if boss.has_method("wear_range") else Vector2(0, 1)
	return lerpf(part.x, part.y, 1.0 - left)


func _process(delta: float) -> void:
	if boss.state != boss.State.REBORN:   # (rising: his bar fills, his body does not heal)
		wear = maxf(wear, _now())
	while not _list.is_empty() and wear >= _list[0][0]:
		var b: Array = _list.pop_front()
		_break(b[1], b[2])
	_shock = maxf(_shock - delta * 1.6, 0.0)
	_shown = move_toward(_shown, wear, delta * 0.7)
	_mat.set_shader_parameter("ruin", _shown)
	_mat.set_shader_parameter("shock", _shock)
	if _cinders == null and wear > 0.72:
		_burn()


func _break(parts: Array, stuff: String) -> void:
	var s: Array = STUFF[stuff]
	var any: bool = false
	for path in parts:
		var part: CanvasItem = boss.get_node_or_null(path)
		if part == null or not part.visible:
			continue
		any = true
		if part is Polygon2D:
			_throw(part, s[1])
		part.visible = false
	if not any:
		return
	lost += 1
	_shock = 1.0
	var at: Vector2 = boss.global_position + Vector2(0, -boss.body_center * 1.2)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play(s[2], 2.0, 0.05, s[3])
		if s[1] > 0.5:
			sfx.play("crumble", -5.0, 0.08, 1.15)
	GameFeel.shreds(boss.get_parent(), at, Vector2.UP, s[0], 14 if s[1] > 0.5 else 9, 1.2)


## The piece itself, spinning away from him.
func _throw(part: Polygon2D, weight: float) -> void:
	if part.polygon.size() < 3:
		return
	var piece := Piece.new()
	var mid := Vector2.ZERO
	for p in part.polygon:
		mid += p
	mid /= part.polygon.size()
	var shape := PackedVector2Array()
	for p in part.polygon:
		shape.append(p - mid)
	piece.polygon = shape
	piece.uv = part.uv
	piece.texture = part.texture
	piece.texture_filter = part.texture_filter
	piece.material = preload("res://effects/figure_skin.gd")._lit()
	piece.light_mask = 0
	piece.color = Color(0.8, 0.8, 0.82)
	piece.weight = weight
	piece.ground = boss.global_position.y + randf_range(-14.0, 26.0)
	boss.get_parent().add_child(piece)
	piece.global_transform = part.global_transform * Transform2D(0.0, mid)
	var away: float = -1.0 if boss.player != null and boss.player.global_position.x > boss.global_position.x else 1.0
	piece.speed = Vector2(away * randf_range(60, 240) * (0.4 + weight * 0.6) + randf_range(-50, 50), -randf_range(210, 380) * (0.5 + weight * 0.5))
	piece.spin = randf_range(3.0, 8.0) * away * (0.3 + weight * 0.7)


## Near the end, cinders leak out of him.
func _burn() -> void:
	_cinders = CPUParticles2D.new()
	_cinders.name = "Cinders"
	_cinders.amount = 16
	_cinders.lifetime = 1.5
	_cinders.local_coords = false
	_cinders.position = Vector2(0, -boss.body_center)
	_cinders.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_cinders.emission_rect_extents = Vector2(26, boss.body_center * 0.6)
	_cinders.direction = Vector2(0, -1)
	_cinders.spread = 30.0
	_cinders.gravity = Vector2(0, -50)
	_cinders.initial_velocity_min = 10.0
	_cinders.initial_velocity_max = 46.0
	_cinders.scale_amount_min = 1.0
	_cinders.scale_amount_max = 2.6
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var c: Color = boss.second_phase_aura
	g.colors = PackedColorArray([c.lightened(0.4), Color(c.darkened(0.2), 0.85), Color(0.15, 0.13, 0.13, 0.0)])
	_cinders.color_ramp = g
	_cinders.material = GameFeel.unshaded()
	boss.add_child(_cinders)
	boss.defeated.connect(func(): _cinders.emitting = false)


class Piece extends Polygon2D:
	var speed := Vector2.ZERO
	var spin: float = 0.0
	var weight: float = 1.0
	var ground: float = 0.0
	var _t: float = 0.0
	var _down: bool = false

	func _ready() -> void:
		z_index = 1
		add_to_group("ruin_piece")

	func _process(delta: float) -> void:
		_t += delta
		if not _down:
			speed.y += 900.0 * delta * weight
			if weight < 0.5:   # cloth and feathers sail down
				speed.y = minf(speed.y, 120.0)
				speed.x *= 1.0 - 1.4 * delta
				global_position.x += sin(_t * 5.0) * 26.0 * delta
			global_position += speed * delta
			rotation += spin * delta
			if global_position.y >= ground and speed.y > 0.0:
				global_position.y = ground
				if speed.y > 130.0 and weight >= 0.5:
					speed = Vector2(speed.x * 0.5, -speed.y * 0.34)
					spin *= 0.5
				else:
					_down = true
					z_index = -3   # (fighters walk over it)
					var flat: Tween = create_tween().set_parallel(true)
					flat.tween_property(self, "scale:y", scale.y * 0.62, 0.18)
					flat.tween_property(self, "color", Color(0.5, 0.5, 0.52), 0.4)
		elif _t > STAYS:
			modulate.a -= delta * 0.6
			if modulate.a <= 0.0:
				queue_free()
