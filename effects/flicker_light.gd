class_name FlickerLight
extends PointLight2D
## A FIRE LIGHT that flickers: torches, braziers, candles.
## Its brightness wobbles randomly around `base_energy`.

@export var base_energy: float = 1.0
@export var flicker: float = 0.18      # how much it wobbles (0 = steady)
@export var flicker_speed: float = 9.0

var _t: float = 0.0


func _ready() -> void:
	_t = randf() * 100.0   # every flame flickers differently
	energy = base_energy


func _process(delta: float) -> void:
	_t += delta * flicker_speed
	# Two waves plus a bit of noise: looks like a living flame.
	var wobble: float = sin(_t) * 0.5 + sin(_t * 2.37 + 1.3) * 0.35 + randf_range(-0.15, 0.15)
	energy = base_energy * (1.0 + wobble * flicker)


## A soft round light texture (bright middle, fading to nothing), made once
## and shared by every light in the game.
static var _texture: Texture2D = null

static func soft_texture() -> Texture2D:
	if _texture == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 256
		tex.height = 256
		_texture = tex
	return _texture


## Make a light: `radius` in pixels. Flickers if `fire` is true.
static func make(color: Color, radius: float, energy: float, fire: bool = true) -> PointLight2D:
	var light: PointLight2D
	if fire:
		light = FlickerLight.new()
		light.base_energy = energy
	else:
		light = PointLight2D.new()
		light.energy = energy
	light.range_item_cull_mask = 1 | 4      # 4 = the light map (levels/light_map.gd)
	light.shadow_item_cull_mask = 1 | 4
	light.texture = soft_texture()
	light.texture_scale = radius / 128.0
	light.color = color
	return light


## Glowing parts stay BRIGHT in the dark: every node named "Eye..." or
## "Glow..." under `root` ignores the darkness (unshaded).
static func light_up_glows(root: Node) -> void:
	var mat: CanvasItemMaterial = GameFeel.unshaded()   # one shared material for every glow
	for node in root.find_children("*", "CanvasItem", true, false):
		if node.name.begins_with("Eye") or node.name.begins_with("Glow") or node.get_parent().name == "CriticalMark":
			node.material = mat
