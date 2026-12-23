extends Node2D
## A SMALL, DYING FIRE: coals in a brazier, a torch, a candle
## (effects/flame.gdshader), with a faint glow and a few embers drifting up.
## Its foot is at (0, 0).

const PaintNoise = preload("res://effects/paint_noise.gd")

var size := Vector2(40, 60)      # width and height of the picture
var color := Color(0.91, 0.54, 0.24)
var sparks: int = 0


static func make(at: Vector2, flame_size: Vector2, fire: Color, spark_count: int = 0) -> Node2D:
	var f = load("res://levels/flame.gd").new()
	f.position = at
	f.size = flame_size
	f.color = fire
	f.sparks = spark_count
	f.name = "Flame"
	return f


func _ready() -> void:
	material = PaintNoise.material("res://effects/flame.gdshader", {
		"fire": color, "seed": randf() * 10.0, "speed": 1.0 if size.y > 30.0 else 0.6,
		"smoke": 0.8 if size.y > 30.0 else 0.0,
	})
	var halo := Sprite2D.new()   # the air around it glows
	halo.texture = FlickerLight.soft_texture()
	var add := CanvasItemMaterial.new()
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = add
	halo.modulate = Color(color, 0.2)
	halo.position = Vector2(0, -size.y * 0.3)
	halo.scale = Vector2.ONE * (size.y * 2.4 + 24.0) / 256.0
	halo.show_behind_parent = true
	add_child(halo)
	if sparks > 0:
		var fly := CPUParticles2D.new()
		fly.amount = sparks
		fly.lifetime = 2.6
		fly.preprocess = 2.5
		fly.position = Vector2(0, -size.y * 0.2)
		fly.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fly.emission_rect_extents = Vector2(size.x * 0.25, 4)
		fly.direction = Vector2(0.1, -1)
		fly.spread = 24.0
		fly.gravity = Vector2(5, -14)
		fly.initial_velocity_min = 8.0
		fly.initial_velocity_max = 34.0
		fly.tangential_accel_min = -18.0
		fly.tangential_accel_max = 18.0
		fly.scale_amount_min = 0.9
		fly.scale_amount_max = 1.9
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([color.lightened(0.3), Color(color.darkened(0.25), 0.9), Color(0.2, 0.17, 0.17, 0.0)])
		fly.color_ramp = g
		fly.material = GameFeel.unshaded()
		add_child(fly)


func _draw() -> void:
	var w: float = size.x * 0.5
	draw_polygon(PackedVector2Array([Vector2(-w, -size.y), Vector2(w, -size.y), Vector2(w, 2), Vector2(-w, 2)]), PackedColorArray([Color.WHITE]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
