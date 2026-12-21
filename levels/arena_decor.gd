class_name ArenaDecor
extends Node2D
## BUILDS A WHOLE ARENA from a THEME: floor, walls, obstacles, lights, fog,
## falling ash or rain... and the dark-fantasy screen effect.
##
## Every boss has his own place, shaped around how he fights:
##   keep      THE IRON WARDEN   - a forge-keep: wide open floor for his huge
##                                 swings, braziers, glowing cracks of magma
##   ruins     THE WIND ARCHER   - a wide, wind-scoured ruin: broken columns
##                                 to hide behind from his arrows
##   cathedral THE MIRROR DUELIST- a narrow moonlit nave: nowhere to run,
##                                 just you and him on the polished floor
##   henge     THE STORM SHAMAN  - a ring of rune-stones in the rain, under
##                                 a sky full of lightning
##   quarry    THE STONE RHINO   - a quarry full of BOULDERS: lure it into them!
##   forest    THE VEILED FOX    - a dead forest drowned in fog: he hides
##                                 among the trees
##   oubliette THE HOOK JAILER   - a dungeon pit with pillars to block his hook
##   shrine    THE BLOOD MONK    - a crimson shrine of wooden floorboards, red
##                                 lanterns and falling petals: room for his footwork
##   crypt     THE GRAVE REAPER  - a candlelit crypt among graves and coffins
##   glacier   THE FROST WIDOW   - a frozen lake under the snow, ice crystals
##   belfry    THE BELL TOLLER   - the floor of a ruined bell tower: wide and
##                                 open, so his rings of sound have room to roll
##   yard      (test arena)      - a grim graveyard courtyard (tests/fixtures only)
##
## Put this node (named "Decor") in an arena scene and pick `theme`.
## Obstacles become its children (find them with find_child("Pillar2")).

@export_enum("keep", "ruins", "cathedral", "henge", "quarry", "forest", "oubliette", "yard", "shrine", "crypt", "glacier", "belfry") var theme: String = "keep"

const WALL_THICK: float = 30.0
## Drawings that never change (the floor) are painted ONCE into a picture this
## many times sharper than the world, and the picture is shown instead: one
## draw call instead of hundreds, every frame.
const BAKE_SCALE: float = 1.75

## Each theme: arena half-width, top and bottom edge, colors, and obstacles.
## Obstacles: [name, kind, position, footprint, height, glow]
const THEMES := {
	"keep": {
		"half_width": 800.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.62, 0.52, 0.48), "tint": Color(1.0, 0.86, 0.74),
		"floor": Color(0.2, 0.17, 0.16), "stone": Color(0.3, 0.27, 0.26), "accent": Color(1.0, 0.45, 0.12),
		"particles": "embers",
		"props": [
			["Brazier", "brazier", Vector2(-430, -230), Vector2(48, 24), 70.0, true],
			["Brazier2", "brazier", Vector2(430, -230), Vector2(48, 24), 70.0, true],
			["Brazier3", "brazier", Vector2(-430, 270), Vector2(48, 24), 70.0, true],
			["Brazier4", "brazier", Vector2(430, 270), Vector2(48, 24), 70.0, true],
			["Pillar", "pillar", Vector2(-640, 20), Vector2(64, 24), 150.0, false],
			["Pillar2", "pillar", Vector2(640, 20), Vector2(64, 24), 150.0, false],
		],
	},
	"ruins": {
		"half_width": 950.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.56, 0.6, 0.72), "tint": Color(0.86, 0.92, 1.0),
		"floor": Color(0.22, 0.23, 0.24), "stone": Color(0.42, 0.42, 0.44), "accent": Color(0.6, 0.75, 1.0),
		"particles": "ash_wind",
		"props": [
			["Pillar", "broken_column", Vector2(-300, -80), Vector2(56, 22), 90.0, false],
			["Pillar2", "pillar", Vector2(320, 170), Vector2(56, 22), 150.0, false],
			["Pillar3", "broken_column", Vector2(-560, 260), Vector2(56, 22), 70.0, false],
			["Pillar4", "broken_column", Vector2(600, -240), Vector2(56, 22), 110.0, false],
			["Pillar5", "pillar", Vector2(-720, -260), Vector2(56, 22), 160.0, false],
			["Pillar6", "broken_column", Vector2(760, 300), Vector2(56, 22), 60.0, false],
			["Grave", "gravestone", Vector2(-160, 330), Vector2(40, 14), 52.0, false],
		],
	},
	"cathedral": {
		"half_width": 640.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.5, 0.48, 0.62), "tint": Color(0.92, 0.88, 1.0),
		"floor": Color(0.12, 0.11, 0.13), "stone": Color(0.36, 0.34, 0.38), "accent": Color(1.0, 0.75, 0.4),
		"particles": "dust",
		"props": [
			["Candle", "candelabra", Vector2(-540, -250), Vector2(30, 14), 90.0, true],
			["Candle2", "candelabra", Vector2(540, -250), Vector2(30, 14), 90.0, true],
			["Candle3", "candelabra", Vector2(-540, 260), Vector2(30, 14), 90.0, true],
			["Candle4", "candelabra", Vector2(540, 260), Vector2(30, 14), 90.0, true],
			["Statue", "statue", Vector2(-470, -390), Vector2(60, 26), 150.0, false],
			["Statue2", "statue", Vector2(470, -390), Vector2(60, 26), 150.0, false],
		],
	},
	"henge": {
		"half_width": 820.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.5, 0.55, 0.68), "tint": Color(0.84, 0.92, 1.0),
		"floor": Color(0.13, 0.16, 0.15), "stone": Color(0.36, 0.38, 0.4), "accent": Color(0.4, 0.85, 1.0),
		"particles": "rain",
		"props": [],   # the stone ring is placed in code (see _ready)
	},
	# The secret fight: the Ashen Peak, a burnt mountaintop under a blood-red sky.
	"peak": {
		"half_width": 760.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.7, 0.56, 0.54), "tint": Color(1.0, 0.86, 0.82),
		"floor": Color(0.22, 0.18, 0.18), "stone": Color(0.3, 0.27, 0.27), "accent": Color(1.0, 0.35, 0.2),
		"particles": "ash_wind",
		"props": [
			["Grave", "statue", Vector2(-520, -380), Vector2(60, 26), 150.0, false],
			["Grave2", "statue", Vector2(520, -380), Vector2(60, 26), 150.0, false],
			["Rock", "boulder", Vector2(-560, 260), Vector2(130, 44), 80.0, false],
			["Rock2", "boulder", Vector2(580, 220), Vector2(120, 40), 70.0, false],
			["Brazier", "candelabra", Vector2(-300, -400), Vector2(30, 14), 90.0, true],
			["Brazier2", "candelabra", Vector2(300, -400), Vector2(30, 14), 90.0, true],
		],
	},
	"quarry": {
		"half_width": 850.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.64, 0.57, 0.52), "tint": Color(1.0, 0.92, 0.82),
		"floor": Color(0.27, 0.23, 0.2), "stone": Color(0.44, 0.4, 0.36), "accent": Color(1.0, 0.65, 0.3),
		"particles": "dust",
		"props": [
			["Pillar", "boulder", Vector2(-300, -80), Vector2(120, 40), 70.0, false],
			["Pillar2", "boulder", Vector2(320, 170), Vector2(130, 44), 80.0, false],
			["Pillar3", "boulder", Vector2(-540, 270), Vector2(150, 50), 90.0, false],
			["Pillar4", "boulder", Vector2(570, -250), Vector2(140, 46), 85.0, false],
			["Pillar5", "broken_column", Vector2(-680, -280), Vector2(60, 24), 120.0, false],
			["Pillar6", "boulder", Vector2(700, 320), Vector2(110, 38), 60.0, false],
			["Lamp", "candelabra", Vector2(-250, -390), Vector2(24, 12), 80.0, true],
			["Lamp2", "candelabra", Vector2(260, -390), Vector2(24, 12), 80.0, true],
		],
	},
	"forest": {
		"half_width": 820.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.46, 0.56, 0.52), "tint": Color(0.86, 1.0, 0.92),
		"floor": Color(0.17, 0.18, 0.14), "stone": Color(0.2, 0.17, 0.15), "accent": Color(0.55, 1.0, 0.7),
		"particles": "wisps",
		"props": [
			["Tree", "tree", Vector2(-320, -120), Vector2(34, 18), 230.0, true],
			["Tree2", "tree", Vector2(330, 150), Vector2(34, 18), 240.0, false],
			["Tree3", "tree", Vector2(-560, 250), Vector2(36, 18), 220.0, false],
			["Tree4", "tree", Vector2(560, -260), Vector2(34, 18), 250.0, true],
			["Tree5", "tree", Vector2(-700, -300), Vector2(30, 16), 200.0, false],
			["Tree6", "tree", Vector2(720, 330), Vector2(30, 16), 210.0, false],
			["Tree7", "tree", Vector2(-180, 330), Vector2(26, 14), 180.0, false],
			["Grave", "gravestone", Vector2(200, -330), Vector2(40, 14), 50.0, false],
		],
	},
	"oubliette": {
		"half_width": 760.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.5, 0.57, 0.5), "tint": Color(0.88, 1.0, 0.86),
		"floor": Color(0.15, 0.16, 0.15), "stone": Color(0.3, 0.31, 0.3), "accent": Color(1.0, 0.6, 0.25),
		"particles": "spores",
		"props": [
			["Pillar", "pillar", Vector2(-300, -80), Vector2(56, 22), 170.0, false],
			["Pillar2", "pillar", Vector2(320, 170), Vector2(56, 22), 170.0, false],
			["Pillar3", "pillar", Vector2(-480, 260), Vector2(56, 22), 170.0, false],
			["Pillar4", "pillar", Vector2(520, -260), Vector2(56, 22), 170.0, false],
			["Cage", "cage", Vector2(-620, -250), Vector2(60, 20), 90.0, false],
			["Cage2", "cage", Vector2(640, 320), Vector2(60, 20), 90.0, false],
		],
	},
	"yard": {
		"half_width": 800.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.6, 0.58, 0.62), "tint": Color(0.95, 0.92, 0.9),
		"floor": Color(0.18, 0.18, 0.17), "stone": Color(0.36, 0.35, 0.36), "accent": Color(1.0, 0.6, 0.3),
		"particles": "ash",
		"props": [
			["Pillar", "pillar", Vector2(-300, -80), Vector2(56, 22), 130.0, false],
			["Pillar2", "pillar", Vector2(320, 170), Vector2(56, 22), 130.0, false],
			["Grave", "gravestone", Vector2(-560, 250), Vector2(40, 14), 56.0, false],
			["Grave2", "gravestone", Vector2(-470, 300), Vector2(36, 14), 48.0, false],
			["Grave3", "gravestone", Vector2(560, -240), Vector2(40, 14), 58.0, false],
			["Tree", "tree", Vector2(640, 280), Vector2(30, 16), 200.0, false],
			["Brazier", "brazier", Vector2(-600, -280), Vector2(44, 22), 66.0, true],
		],
	},
	"shrine": {
		"half_width": 780.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.6, 0.48, 0.48), "tint": Color(1.0, 0.86, 0.84),
		"floor": Color(0.24, 0.15, 0.11), "stone": Color(0.38, 0.2, 0.17), "accent": Color(1.0, 0.35, 0.25),
		"particles": "petals",
		"props": [
			["Brazier", "brazier", Vector2(-520, -250), Vector2(48, 24), 70.0, true],
			["Brazier2", "brazier", Vector2(520, -250), Vector2(48, 24), 70.0, true],
			["Statue", "statue", Vector2(-640, 230), Vector2(50, 26), 120.0, false],
			["Statue2", "statue", Vector2(640, 230), Vector2(50, 26), 120.0, false],
			["Pillar", "pillar", Vector2(-300, -330), Vector2(46, 20), 150.0, false],
			["Pillar2", "pillar", Vector2(300, -330), Vector2(46, 20), 150.0, false],
		],
	},
	"crypt": {
		"half_width": 760.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.42, 0.5, 0.5), "tint": Color(0.84, 1.0, 0.95),
		"floor": Color(0.13, 0.14, 0.14), "stone": Color(0.3, 0.32, 0.32), "accent": Color(0.5, 1.0, 0.8),
		"particles": "wisps",
		"props": [
			["Candelabra", "candelabra", Vector2(-420, -260), Vector2(30, 18), 90.0, true],
			["Candelabra2", "candelabra", Vector2(420, -260), Vector2(30, 18), 90.0, true],
			["Candelabra3", "candelabra", Vector2(-420, 300), Vector2(30, 18), 90.0, true],
			["Candelabra4", "candelabra", Vector2(420, 300), Vector2(30, 18), 90.0, true],
			["Grave", "gravestone", Vector2(-640, -100), Vector2(40, 14), 52.0, false],
			["Grave2", "gravestone", Vector2(-600, 120), Vector2(40, 14), 48.0, false],
			["Grave3", "gravestone", Vector2(620, -60), Vector2(40, 14), 56.0, false],
			["Grave4", "gravestone", Vector2(650, 170), Vector2(40, 14), 44.0, false],
			["Statue", "statue", Vector2(-230, -370), Vector2(50, 26), 130.0, true],
		],
	},
	"glacier": {
		"half_width": 880.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.56, 0.64, 0.78), "tint": Color(0.86, 0.94, 1.0),
		"floor": Color(0.32, 0.4, 0.5), "stone": Color(0.62, 0.76, 0.9), "accent": Color(0.55, 0.85, 1.0),
		"particles": "snow",
		"props": [
			["Pillar", "menhir", Vector2(-560, -200), Vector2(50, 24), 130.0, true],
			["Pillar2", "menhir", Vector2(600, -150), Vector2(50, 24), 160.0, true],
			["Pillar3", "menhir", Vector2(-680, 260), Vector2(50, 24), 110.0, false],
			["Pillar4", "menhir", Vector2(700, 300), Vector2(50, 24), 140.0, true],
		],
	},
	"belfry": {
		"half_width": 860.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.6, 0.54, 0.5), "tint": Color(1.0, 0.92, 0.82),
		"floor": Color(0.22, 0.19, 0.17), "stone": Color(0.4, 0.36, 0.32), "accent": Color(1.0, 0.65, 0.3),
		"particles": "dust",
		"props": [
			["Pillar", "pillar", Vector2(-700, -260), Vector2(60, 24), 170.0, false],
			["Pillar2", "pillar", Vector2(700, -260), Vector2(60, 24), 170.0, false],
			["Pillar3", "broken_column", Vector2(-720, 300), Vector2(60, 24), 80.0, false],
			["Pillar4", "broken_column", Vector2(720, 300), Vector2(60, 24), 100.0, false],
			["Brazier", "brazier", Vector2(-380, 330), Vector2(44, 22), 66.0, true],
			["Brazier2", "brazier", Vector2(380, -330), Vector2(44, 22), 66.0, true],
		],
	}
}

var cfg: Dictionary
var flash: float = 0.0          # storm lightning, 0..1
var _flash_timer: float = 4.0
var _modulate: CanvasModulate


func _ready() -> void:
	cfg = THEMES[theme]
	y_sort_enabled = true
	var w: float = cfg.half_width
	var top: float = cfg.top
	var bottom: float = cfg.bottom
	# Darkness: everything is dimmed, and LIGHTS bring the color back.
	_modulate = CanvasModulate.new()
	_modulate.color = cfg.ambient
	add_child(_modulate)
	# The floor.
	var ground := FloorArt.new()
	ground.decor = self
	bake(ground, Rect2(-w - 60, top - 60, w * 2 + 120, bottom - top + 120), -10)
	# Walls: solid all around. The back one is tall and decorated.
	_wall("WallTop", Vector2(0, top - WALL_THICK * 0.5), Vector2(w * 2 + WALL_THICK * 2, WALL_THICK))
	_wall("WallBottom", Vector2(0, bottom + WALL_THICK * 0.5), Vector2(w * 2 + WALL_THICK * 2, WALL_THICK))
	_wall("WallLeft", Vector2(-w - WALL_THICK * 0.5, (top + bottom) * 0.5), Vector2(WALL_THICK, bottom - top + WALL_THICK * 2))
	_wall("WallRight", Vector2(w + WALL_THICK * 0.5, (top + bottom) * 0.5), Vector2(WALL_THICK, bottom - top + WALL_THICK * 2))
	var back := BackWallArt.new()
	back.decor = self
	back.position = Vector2(0, top)
	back.z_index = -5
	add_child(back)
	var front := FrontEdgeArt.new()
	front.decor = self
	front.position = Vector2(0, bottom)
	front.z_index = 5
	add_child(front)
	# Obstacles.
	for p in cfg.props:
		_prop(p[0], p[1], p[2], p[3], p[4], p[5])
	if theme == "henge":
		# A ring of standing stones, leaving the middle and the paths open.
		var k: int = 0
		for deg in [18, 52, 128, 162, 198, 232, 308, 342]:
			var a: float = deg_to_rad(deg)
			k += 1
			_prop("Pillar" if k == 1 else "Pillar%d" % k, "menhir", Vector2(cos(a) * 600.0, sin(a) * 330.0 + 20.0), Vector2(54, 26), 140.0 + 30.0 * (k % 3), k % 2 == 0)
	# Wall torches on the back wall.
	if theme in ["keep", "ruins", "oubliette", "yard", "quarry", "crypt", "belfry"]:
		for x in [-w * 0.6, -w * 0.2, w * 0.2, w * 0.6]:
			var torch := FlickerLight.make(cfg.accent, 300.0, 1.0)
			torch.position = Vector2(x, top - 70)
			add_child(torch)
	if theme == "cathedral":
		for x in [-w * 0.6, 0.0, w * 0.6]:   # moonlight through the windows
			var moon := FlickerLight.make(Color(0.65, 0.7, 1.0), 380.0, 0.9, false)
			moon.position = Vector2(x, top + 140)
			add_child(moon)
	if theme == "shrine":   # red paper lanterns along the back
		for x in [-w * 0.7, -w * 0.4, w * 0.4, w * 0.7]:
			var lamp := FlickerLight.make(Color(1.0, 0.35, 0.25), 320.0, 1.0)
			lamp.position = Vector2(x, top - 140)
			add_child(lamp)
	if theme == "glacier":
		var sky := FlickerLight.make(Color(0.7, 0.85, 1.0), 1100.0, 0.5, false)
		sky.position = Vector2(w * 0.2, top - 100)
		add_child(sky)
	if theme in ["ruins", "henge"]:
		var moon := FlickerLight.make(Color(0.7, 0.8, 1.0), 900.0, 0.55, false)
		moon.position = Vector2(-w * 0.3, top - 100)
		add_child(moon)
	for light in get_children():   # torches, lanterns and moonlight throw shadows
		if light is PointLight2D:
			GameFeel.soft_shadows(light)
	_add_particles()
	if theme == "forest":
		_add_fog(14, 0.16)
	elif theme in ["henge", "oubliette", "cathedral", "crypt", "glacier"]:
		_add_fog(6, 0.08)
	_add_atmosphere()
	_add_post_fx()
	GameFeel.set_ink_rim((cfg.accent as Color).lerp(Color(1, 0.97, 0.9), 0.55))   # fighters catch the arena's light
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("play_ambience"):
		var amb: Array = AMBIENCE.get(theme, ["amb_wind", -16.0])
		sfx.play_ambience(amb[0], amb[1])
	var run: Node = get_node_or_null("/root/Run")
	if run != null and run.hazards_enabled:
		_add_dangers()
	set_process(theme == "henge")


## Storm: now and then the sky flashes white (thunder follows).
func _process(delta: float) -> void:
	_flash_timer -= delta
	if _flash_timer <= 0.0:
		_flash_timer = randf_range(3.0, 7.0)
		flash = 1.0
		if is_inside_tree() and not DisplayServer.get_name() == "headless":
			Sfx.play("thunder", -14.0)
	flash = maxf(flash - delta * 3.0, 0.0)
	var f: float = flash * (0.6 + 0.4 * sin(flash * 40.0))
	_modulate.color = cfg.ambient.lerp(Color(0.85, 0.9, 1.0), f * 0.7)


## PAINT ONCE: `art` is drawn a single time into a hidden canvas (a
## SubViewport) covering `area`, and a Sprite2D shows the result. The lights
## and darkness still fall on the sprite like on anything else.
## (Without a screen, as in the tests, the art is simply added as it is.)
func bake(art: Node2D, area: Rect2, z: int) -> void:
	if DisplayServer.get_name() == "headless":
		art.z_index = z
		add_child(art)
		return
	var canvas := SubViewport.new()
	canvas.name = "Baked" + art.get_class()
	canvas.size = Vector2i((area.size * BAKE_SCALE).ceil())
	canvas.transparent_bg = true
	canvas.disable_3d = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE   # paint once, then never again
	canvas.add_child(art)
	add_child(canvas)
	canvas.canvas_transform = Transform2D(0.0, Vector2(BAKE_SCALE, BAKE_SCALE), 0.0, -area.position * BAKE_SCALE)
	var picture := Sprite2D.new()
	picture.name = "FloorPicture"
	picture.texture = canvas.get_texture()
	picture.centered = false
	picture.position = area.position
	picture.scale = Vector2.ONE / BAKE_SCALE
	picture.z_index = z
	var mat := ShaderMaterial.new()   # grit, stains and wear over the painted floor
	mat.shader = load("res://effects/floor_detail.gdshader")
	mat.set_shader_parameter("world_size", area.size)
	var detail: Array = FLOOR_DETAIL.get(theme, [0.11, 0.22, Color(0.3, 0.24, 0.2), 0.08])
	mat.set_shader_parameter("grit", detail[0])
	mat.set_shader_parameter("stains", detail[1])
	mat.set_shader_parameter("stain_color", detail[2])
	mat.set_shader_parameter("wear", detail[3])
	picture.material = mat
	add_child(picture)


func _wall(wall_name: String, center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = wall_name
	body.position = center
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)


func _prop(prop_name: String, kind: String, pos: Vector2, footprint: Vector2, height: float, glow: bool) -> void:
	var p := Prop.new()
	p.name = prop_name
	p.kind = kind
	p.position = pos
	p.footprint = footprint
	p.height = height
	p.stone = cfg.stone if kind != "tree" else Color(0.34, 0.28, 0.24)
	p.accent = cfg.accent
	p.glow = glow
	add_child(p)


# ============================ AIR: particles and fog ============================
func _add_particles() -> void:
	var w: float = cfg.half_width
	var parts := CPUParticles2D.new()
	parts.position = Vector2(0, (cfg.top + cfg.bottom) * 0.5)
	parts.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	parts.emission_rect_extents = Vector2(w, (cfg.bottom - cfg.top) * 0.5)
	parts.z_index = 20
	parts.local_coords = false
	parts.gravity = Vector2.ZERO
	parts.material = _unshaded()
	match cfg.particles:
		"embers":
			parts.amount = 70
			parts.lifetime = 4.0
			parts.direction = Vector2(0.15, -1)
			parts.spread = 25.0
			parts.initial_velocity_min = 15.0
			parts.initial_velocity_max = 45.0
			parts.scale_amount_min = 1.5
			parts.scale_amount_max = 3.0
			parts.color_ramp = _ramp(Color(1.0, 0.6, 0.2, 0.0), Color(1.0, 0.5, 0.15, 0.9), Color(0.8, 0.2, 0.05, 0.0))
		"ash", "ash_wind":
			parts.amount = 90 if cfg.particles == "ash_wind" else 50
			parts.lifetime = 5.0
			parts.direction = Vector2(1, 0.35) if cfg.particles == "ash_wind" else Vector2(0.2, 1)
			parts.spread = 12.0
			parts.initial_velocity_min = 60.0 if cfg.particles == "ash_wind" else 8.0
			parts.initial_velocity_max = 140.0 if cfg.particles == "ash_wind" else 20.0
			parts.scale_amount_min = 1.5
			parts.scale_amount_max = 2.5
			parts.color_ramp = _ramp(Color(0.8, 0.8, 0.82, 0.0), Color(0.75, 0.75, 0.78, 0.55), Color(0.7, 0.7, 0.72, 0.0))
		"dust":
			parts.amount = 60
			parts.lifetime = 7.0
			parts.direction = Vector2(0.3, -0.2)
			parts.spread = 180.0
			parts.initial_velocity_min = 3.0
			parts.initial_velocity_max = 10.0
			parts.scale_amount_min = 1.0
			parts.scale_amount_max = 2.2
			parts.color_ramp = _ramp(Color(1.0, 0.9, 0.7, 0.0), Color(1.0, 0.9, 0.7, 0.45), Color(1.0, 0.9, 0.7, 0.0))
		"rain":
			parts.amount = 260
			parts.lifetime = 0.7
			parts.direction = Vector2(-0.25, 1)
			parts.spread = 2.0
			parts.initial_velocity_min = 750.0
			parts.initial_velocity_max = 900.0
			parts.scale_amount_min = 1.0
			parts.scale_amount_max = 1.0
			parts.texture = _streak_texture()
			parts.particle_flag_align_y = true
			parts.color = Color(0.7, 0.8, 0.95, 0.35)
		"wisps":
			parts.amount = 40
			parts.lifetime = 6.0
			parts.direction = Vector2(0, -1)
			parts.spread = 180.0
			parts.initial_velocity_min = 4.0
			parts.initial_velocity_max = 16.0
			parts.scale_amount_min = 1.5
			parts.scale_amount_max = 3.0
			parts.color_ramp = _ramp(Color(0.5, 1.0, 0.6, 0.0), Color(0.6, 1.0, 0.7, 0.9), Color(0.5, 1.0, 0.6, 0.0))
		"snow":
			parts.amount = 160
			parts.lifetime = 6.0
			parts.direction = Vector2(-0.3, 1)
			parts.spread = 20.0
			parts.initial_velocity_min = 25.0
			parts.initial_velocity_max = 60.0
			parts.scale_amount_min = 1.5
			parts.scale_amount_max = 3.5
			parts.color_ramp = _ramp(Color(1, 1, 1, 0.0), Color(0.95, 0.97, 1.0, 0.85), Color(1, 1, 1, 0.0))
		"petals":
			parts.amount = 45
			parts.lifetime = 7.0
			parts.direction = Vector2(0.6, 1)
			parts.spread = 25.0
			parts.initial_velocity_min = 20.0
			parts.initial_velocity_max = 45.0
			parts.angular_velocity_min = -90.0
			parts.angular_velocity_max = 90.0
			parts.scale_amount_min = 2.0
			parts.scale_amount_max = 3.5
			parts.color_ramp = _ramp(Color(0.85, 0.2, 0.25, 0.0), Color(0.9, 0.25, 0.3, 0.9), Color(0.6, 0.1, 0.15, 0.0))
		"spores":
			parts.amount = 50
			parts.lifetime = 6.0
			parts.direction = Vector2(0, 1)
			parts.spread = 30.0
			parts.initial_velocity_min = 5.0
			parts.initial_velocity_max = 18.0
			parts.scale_amount_min = 1.0
			parts.scale_amount_max = 2.0
			parts.color_ramp = _ramp(Color(0.6, 0.9, 0.4, 0.0), Color(0.6, 0.9, 0.4, 0.5), Color(0.6, 0.9, 0.4, 0.0))
	add_child(parts)


func _ramp(a: Color, b: Color, c: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([a, b, c])
	return g


func _streak_texture() -> Texture2D:
	var img := Image.create(2, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	return ImageTexture.create_from_image(img)


static func _unshaded() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


## Slow-drifting banks of fog.
func _add_fog(count: int, alpha: float) -> void:
	for i in count:
		var fog := Fog.new()
		fog.texture = FlickerLight.soft_texture()
		fog.scale = Vector2(randf_range(3.0, 5.0), randf_range(1.2, 1.8))
		fog.position = Vector2(randf_range(-cfg.half_width, cfg.half_width), randf_range(cfg.top, cfg.bottom))
		fog.modulate = Color(0.75, 0.82, 0.8, alpha)
		fog.z_index = 15
		fog.speed = randf_range(8.0, 22.0) * (1 if randf() < 0.5 else -1)
		fog.limit = cfg.half_width + 300.0
		add_child(fog)


class Fog extends Sprite2D:
	var speed: float = 12.0
	var limit: float = 1000.0
	func _process(delta: float) -> void:
		position.x += speed * delta
		if absf(position.x) > limit:
			position.x = -signf(position.x) * limit


# ============================ THE AIR ============================
## Rolling fog and soft light shafts over the whole arena (effects/atmosphere.gdshader).
## theme -> [fog amount, light-shaft amount, shaft colour, shaft slant]
const ATMOS := {
	"keep": [0.10, 0.0, Color(1, 0.8, 0.6), 0.4], "ruins": [0.12, 0.10, Color(0.7, 0.8, 1.0), 0.45],
	"cathedral": [0.10, 0.22, Color(0.75, 0.8, 1.0), 0.35], "henge": [0.15, 0.0, Color(0.7, 0.8, 1.0), 0.4],
	"quarry": [0.12, 0.12, Color(1.0, 0.85, 0.6), 0.5], "forest": [0.13, 0.18, Color(0.8, 1.0, 0.75), 0.25],
	"oubliette": [0.14, 0.14, Color(0.7, 0.9, 0.8), 0.05], "yard": [0.10, 0.0, Color(1, 0.8, 0.6), 0.4],
	"shrine": [0.10, 0.10, Color(1.0, 0.7, 0.6), 0.4], "crypt": [0.16, 0.12, Color(0.6, 0.7, 1.0), 0.3],
	"glacier": [0.14, 0.14, Color(0.8, 0.95, 1.0), 0.55], "belfry": [0.12, 0.16, Color(1.0, 0.85, 0.6), 0.3],
	"peak": [0.16, 0.0, Color(1.0, 0.5, 0.4), 0.4],
}

## The floor's surface (effects/floor_detail.gdshader):
## theme -> [grit, stains, stain colour, wear in the middle]
const FLOOR_DETAIL := {
	"keep": [0.12, 0.3, Color(0.22, 0.14, 0.1), 0.08], "ruins": [0.12, 0.25, Color(0.3, 0.28, 0.22), 0.1],
	"cathedral": [0.05, 0.12, Color(0.2, 0.2, 0.3), 0.12], "henge": [0.1, 0.3, Color(0.2, 0.28, 0.22), 0.04],
	"quarry": [0.14, 0.25, Color(0.35, 0.26, 0.18), 0.1], "forest": [0.1, 0.35, Color(0.16, 0.24, 0.12), 0.04],
	"oubliette": [0.12, 0.4, Color(0.16, 0.24, 0.12), 0.06], "yard": [0.12, 0.25, Color(0.3, 0.1, 0.08), 0.08],
	"shrine": [0.08, 0.22, Color(0.35, 0.08, 0.06), 0.12], "crypt": [0.12, 0.3, Color(0.16, 0.22, 0.24), 0.08],
	"glacier": [0.06, 0.2, Color(0.7, 0.85, 1.0), 0.1], "belfry": [0.12, 0.25, Color(0.3, 0.24, 0.16), 0.1],
	"peak": [0.14, 0.3, Color(0.3, 0.1, 0.08), 0.08],
}

## What the arena sounds like under the fight (effects/sfx.gd, play_ambience).
const AMBIENCE := {
	"keep": ["amb_fire", -13.0], "ruins": ["amb_wind", -15.0], "cathedral": ["amb_cave", -15.0],
	"henge": ["amb_rain", -19.0], "quarry": ["amb_wind", -16.0], "forest": ["amb_forest", -13.0],
	"oubliette": ["amb_cave", -13.0], "yard": ["amb_wind", -16.0], "shrine": ["amb_forest", -16.0],
	"crypt": ["amb_cave", -13.0], "glacier": ["amb_wind", -12.0], "belfry": ["amb_wind", -14.0],
	"peak": ["amb_wind", -11.0],
}


func _exit_tree() -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("stop_ambience"):
		sfx.stop_ambience(0.4)


func _add_atmosphere() -> void:
	var a: Array = ATMOS.get(theme, [0.1, 0.0, Color.WHITE, 0.4])
	var w: float = cfg.half_width
	var rect := ColorRect.new()
	rect.name = "Atmosphere"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2(-w - 60, cfg.top - 260)
	rect.size = Vector2(w * 2 + 120, cfg.bottom - cfg.top + 320)
	rect.z_index = 60
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effects/atmosphere.gdshader")
	mat.set_shader_parameter("fog_color", (cfg.tint as Color) * 0.8)
	mat.set_shader_parameter("fog_amount", a[0] * 2.4)
	mat.set_shader_parameter("ray_amount", a[1] * 2.6)
	mat.set_shader_parameter("ray_color", a[2])
	mat.set_shader_parameter("ray_angle", a[3])
	mat.set_shader_parameter("world_size", rect.size)
	rect.material = mat
	add_child(rect)


# ============================ THE SCREEN EFFECT ============================
func _add_post_fx() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PostFX"
	layer.layer = 4   # over the world, under the HUD (5) and menus
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effects/post_fx.gdshader")
	mat.set_shader_parameter("tint", cfg.tint)
	GameFeel.screen_material = mat   # big blows make the screen pulse (GameFeel.screen_pulse)
	rect.material = mat
	layer.add_child(rect)
	add_child(layer)
	GameFeel.add_glow(self)


# ============================ THE FLOOR ============================
class FloorArt extends Node2D:
	var decor: ArenaDecor
	var rng := RandomNumberGenerator.new()

	func _draw() -> void:
		var c: Dictionary = decor.cfg
		var w: float = c.half_width
		var top: float = c.top
		var bottom: float = c.bottom
		var base: Color = c.floor
		rng.seed = hash(decor.theme)
		draw_rect(Rect2(-w - 60, top - 60, w * 2 + 120, bottom - top + 120), base)
		match decor.theme:
			"keep", "oubliette", "yard": _flagstones(w, top, bottom, base, 64.0)
			"ruins": _flagstones(w, top, bottom, base, 80.0, true)
			"cathedral": _checker(w, top, bottom)
			"henge": _henge(w, top, bottom, base)
			"quarry": _gravel(w, top, bottom, base)
			"forest": _forest(w, top, bottom, base)
			"shrine": _planks(w, top, bottom, base)
			"crypt": _flagstones(w, top, bottom, base, 56.0)
			"belfry": _flagstones(w, top, bottom, base, 90.0, true)
			"glacier": _ice(w, top, bottom, base)
			"peak": _gravel(w, top, bottom, base, false)
		match decor.theme:
			"keep":   # glowing cracks of magma
				for i in 7:
					_crack(Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom)), Color(1.0, 0.4, 0.08, 0.8), 3.0)
			"oubliette":   # a drain grate in the middle, and grime
				for i in 9:
					_blob(Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom)), rng.randf_range(30, 80), Color(0.1, 0.16, 0.08, 0.5))
				draw_rect(Rect2(-40, 40, 80, 50), Color(0.05, 0.05, 0.05))
				for x in range(-36, 40, 12):
					draw_line(Vector2(x, 42), Vector2(x, 88), Color(0.25, 0.24, 0.24), 3.0)
				for i in 5:   # scattered bones
					var p := Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom))
					draw_line(p, p + Vector2(18, 4).rotated(rng.randf() * TAU), Color(0.65, 0.62, 0.52), 3.0)
			"shrine":   # the sacred circle in the middle, and petals
				draw_arc(Vector2(0, 20), 230.0, 0.0, TAU, 64, Color(0.55, 0.08, 0.06, 0.8), 6.0)
				draw_arc(Vector2(0, 20), 200.0, 0.0, TAU, 64, Color(0.55, 0.08, 0.06, 0.5), 2.0)
				for i in 12:
					var a: float = TAU * i / 12.0
					draw_line(Vector2(0, 20) + Vector2.from_angle(a) * 200.0, Vector2(0, 20) + Vector2.from_angle(a) * 230.0, Color(0.6, 0.1, 0.07, 0.8), 3.0)
				for i in 60:
					_blob(Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom)), rng.randf_range(2.0, 4.0), Color(0.75, 0.15, 0.18, 0.7))
			"crypt":   # coffins, bones and spilled candle wax
				for p in [Vector2(-300, -160), Vector2(320, 140), Vector2(-260, 300), Vector2(280, -300)]:
					var r: float = rng.randf_range(-0.3, 0.3)
					var pts := PackedVector2Array([Vector2(-16, -40), Vector2(16, -40), Vector2(22, -22), Vector2(14, 40), Vector2(-14, 40), Vector2(-22, -22)])
					for k in pts.size():
						pts[k] = p + Vector2(pts[k].y, pts[k].x * 0.6).rotated(r)
					draw_colored_polygon(pts, Color(0.16, 0.11, 0.08, 0.9))
					pts.append(pts[0])
					draw_polyline(pts, Color(0.28, 0.2, 0.14), 2.0)
				for i in 8:
					var p := Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom))
					draw_line(p, p + Vector2(18, 4).rotated(rng.randf() * TAU), Color(0.65, 0.62, 0.52), 3.0)
					draw_circle(p + Vector2(24, -4), 5.0, Color(0.62, 0.6, 0.5))
			"glacier":   # snow drifts along the edges
				for i in 16:
					var side: float = -1.0 if i % 2 == 0 else 1.0
					_blob(Vector2(side * rng.randf_range(w * 0.7, w), rng.randf_range(top, bottom)), rng.randf_range(50, 120), Color(0.85, 0.9, 0.98, 0.8))
			"yard", "ruins":
				for i in 6:   # old blood
					_blob(Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom)), rng.randf_range(20, 45), Color(0.3, 0.05, 0.05, 0.5))
		# A darker band along the edges: the arena fades into gloom.
		for i in 6:
			var m: float = i * 12.0
			var shade := Color(0, 0, 0, 0.12)
			draw_rect(Rect2(-w + m, top + m, w * 2 - m * 2, bottom - top - m * 2), shade, false, 12.0)

	func _flagstones(w: float, top: float, bottom: float, base: Color, size: float, broken: bool = false) -> void:
		draw_rect(Rect2(-w - 60, top - 60, w * 2 + 120, bottom - top + 120), base.darkened(0.35))   # the grout between stones
		var y: float = top
		var row: int = 0
		while y < bottom:
			var x: float = -w - (size * 0.5 if row % 2 else 0.0)
			while x < w:
				var shade: float = rng.randf_range(-0.05, 0.05)
				var stone := base.lightened(0.06 + shade) if shade > 0 else base.darkened(-shade)
				if broken and rng.randf() < 0.18:
					var hole := Rect2(x + 2, y + 2, size - 4, size * 0.62 - 4)
					draw_rect(hole, Color(0.16, 0.13, 0.1).lerp(base, 0.3))
					for k in 6:   # pebbles in the bare earth
						draw_circle(hole.position + Vector2(rng.randf() * hole.size.x, rng.randf() * hole.size.y), rng.randf_range(1.5, 3.5), base.lightened(rng.randf_range(0.0, 0.15)))
					x += size
					continue   # a missing tile: bare earth shows through
				_stone(Rect2(x + 2, y + 2, size - 4, size * 0.62 - 4), stone)
				if rng.randf() < 0.15:
					_crack(Vector2(x + size * 0.5, y + size * 0.3), base.darkened(0.5), 1.5)
				x += size
			y += size * 0.62
			row += 1

	func _checker(w: float, top: float, bottom: float) -> void:
		var size: float = 72.0
		var row: int = 0
		var y: float = top
		while y < bottom:
			var x: float = -w
			var col: int = 0
			while x < w:
				var dark: bool = (row + col) % 2 == 0
				_stone(Rect2(x + 1, y + 1, size - 2, size * 0.6 - 2), Color(0.08, 0.07, 0.09) if dark else Color(0.2, 0.19, 0.2), true)
				x += size
				col += 1
			y += size * 0.6
			row += 1
		# The long crimson carpet down the middle: the dueling line.
		draw_rect(Rect2(-110, top, 220, bottom - top), Color(0.32, 0.04, 0.06))
		draw_rect(Rect2(-110, top, 10, bottom - top), Color(0.55, 0.42, 0.18))
		draw_rect(Rect2(100, top, 10, bottom - top), Color(0.55, 0.42, 0.18))

	func _henge(w: float, top: float, bottom: float, base: Color) -> void:
		for i in 260:   # wet grass tufts
			var p := Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom))
			var g := Color(0.16, 0.22, 0.17).darkened(rng.randf_range(0, 0.4))
			draw_line(p, p + Vector2(rng.randf_range(-3, 3), -rng.randf_range(4, 10)), g, 2.0)
		for i in 8:   # puddles reflecting the sky
			var p := Vector2(rng.randf_range(-w * 0.9, w * 0.9), rng.randf_range(top + 40, bottom - 40))
			draw_colored_polygon(Prop._ellipse(p, Vector2(rng.randf_range(40, 90), rng.randf_range(12, 26)), 16), Color(0.3, 0.38, 0.48, 0.55))
		# The worn stone ring and the rune circle in the middle.
		draw_arc(Vector2(0, 20), 600.0, 0.0, TAU, 96, Color(0.24, 0.25, 0.24), 36.0)
		var rune := Color(0.35, 0.75, 0.95, 0.35)
		draw_colored_polygon(Prop._ellipse(Vector2(0, 20), Vector2(200, 110), 48), Color(0.1, 0.12, 0.13))
		for i in 8:
			var a: float = TAU * i / 8.0
			draw_line(Vector2(0, 20) + Vector2(cos(a) * 120, sin(a) * 66), Vector2(0, 20) + Vector2(cos(a) * 190, sin(a) * 104), rune, 3.0)

	func _gravel(w: float, top: float, bottom: float, base: Color, tracks: bool = true) -> void:
		for i in 1300:   # pebbles, each with its shadow and a glint of light on top
			var p := Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom))
			var r: float = rng.randf_range(1.2, 4.5)
			var col := base.lightened(rng.randf_range(0.0, 0.25)) if rng.randf() < 0.5 else base.darkened(rng.randf_range(0.1, 0.4))
			draw_circle(p + Vector2(0.8, r * 0.45), r, base.darkened(0.45))
			draw_circle(p, r, col)
			if r > 2.2:
				draw_circle(p - Vector2(r * 0.3, r * 0.35), r * 0.35, col.lightened(0.2))
		if not tracks:
			return
		# Old cart tracks.
		for y in [-300.0, 380.0]:
			draw_line(Vector2(-w, y), Vector2(w, y), Color(0.3, 0.2, 0.12), 6.0)
			draw_line(Vector2(-w, y + 26), Vector2(w, y + 26), Color(0.3, 0.2, 0.12), 6.0)
			var x: float = -w
			while x < w:
				draw_rect(Rect2(x, y - 6, 10, 38), Color(0.24, 0.16, 0.1))
				x += 40.0

	func _forest(w: float, top: float, bottom: float, base: Color) -> void:
		for i in 18:   # moss
			_blob(Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom)), rng.randf_range(40, 110), Color(0.16, 0.22, 0.12, 0.6))
		for i in 300:   # dead leaves
			var p := Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom))
			var leaf := Color(0.35, 0.2, 0.1).darkened(rng.randf_range(0.0, 0.5))
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(5, -2).rotated(rng.randf() * TAU), p + Vector2(9, 1).rotated(rng.randf() * TAU)]), leaf)
		for i in 12:   # roots
			var p := Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom))
			var pts := PackedVector2Array([p])
			for k in 5:
				p += Vector2(rng.randf_range(10, 30), rng.randf_range(-12, 12))
				pts.append(p)
			draw_polyline(pts, Color(0.18, 0.12, 0.09), 4.0)

	func _planks(w: float, top: float, bottom: float, base: Color) -> void:
		var y: float = top
		while y < bottom:
			var shade: float = rng.randf_range(-0.06, 0.06)
			var plank := base.lightened(shade) if shade > 0 else base.darkened(-shade)
			draw_rect(Rect2(-w, y, w * 2, 28), plank)
			for k in 3:   # the grain of the wood
				var gy: float = y + rng.randf_range(5, 24)
				var pts := PackedVector2Array()
				var gx: float = -w
				while gx <= w:
					pts.append(Vector2(gx, gy + sin(gx / rng.randf_range(60, 140) + k) * 2.0))
					gx += 40.0
				draw_polyline(pts, plank.darkened(rng.randf_range(0.08, 0.2)), 1.2)
			draw_rect(Rect2(-w, y + 2, w * 2, 2), plank.lightened(0.14))   # the lit edge
			draw_rect(Rect2(-w, y + 24, w * 2, 4), plank.darkened(0.3))   # the shadowed edge
			draw_line(Vector2(-w, y), Vector2(w, y), base.darkened(0.6), 2.0)
			var x: float = -w + rng.randf_range(0, 200)
			while x < w:   # plank ends and nails
				draw_line(Vector2(x, y), Vector2(x, y + 28), base.darkened(0.45), 2.0)
				draw_circle(Vector2(x + 6, y + 6), 1.5, Color(0.12, 0.1, 0.1))
				x += rng.randf_range(160, 320)
			y += 28.0

	func _ice(w: float, top: float, bottom: float, base: Color) -> void:
		for i in 14:   # pale patches where the snow was swept away
			_blob(Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom)), rng.randf_range(60, 160), base.lightened(rng.randf_range(0.05, 0.15)))
		for i in 40:   # cracks in the ice
			_crack(Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom)), Color(0.85, 0.95, 1.0, 0.55), 1.5)
		for i in 10:   # shine
			var p := Vector2(rng.randf_range(-w, w), rng.randf_range(top, bottom))
			draw_line(p, p + Vector2(40, -14), Color(1, 1, 1, 0.25), 3.0)

	## One floor stone with some depth: a lit top edge, a shadowed bottom
	## edge, a worn, paler middle and a few pits.
	func _stone(r: Rect2, col: Color, polished: bool = false) -> void:
		draw_rect(r, col)
		var worn := Rect2(r.position + r.size * 0.12, r.size * 0.76)
		draw_rect(worn, col.lightened(0.035))
		draw_rect(Rect2(r.position + r.size * 0.25, r.size * 0.5), col.lightened(0.06))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2.5)), col.lightened(0.22 if polished else 0.16))
		draw_rect(Rect2(r.position, Vector2(2.0, r.size.y)), col.lightened(0.09))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3.5), Vector2(r.size.x, 3.5)), col.darkened(0.32))
		draw_rect(Rect2(r.position + Vector2(r.size.x - 2.5, 0), Vector2(2.5, r.size.y)), col.darkened(0.2))
		if polished:   # a soft reflection across the polished stone
			draw_line(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.7), r.position + Vector2(r.size.x * 0.55, r.size.y * 0.2), Color(1, 1, 1, 0.05), 6.0)
		else:
			for k in rng.randi_range(1, 4):
				var p := r.position + Vector2(rng.randf_range(4, r.size.x - 4), rng.randf_range(4, r.size.y - 4))
				draw_circle(p, rng.randf_range(0.8, 2.0), col.darkened(0.3))

	func _crack(at: Vector2, color: Color, width: float) -> void:
		var pts := PackedVector2Array([at])
		var p := at
		for k in 6:
			p += Vector2(rng.randf_range(-22, 22), rng.randf_range(4, 18))
			pts.append(p)
		draw_polyline(pts, color, width)

	func _blob(at: Vector2, r: float, color: Color) -> void:
		draw_colored_polygon(Prop._ellipse(at, Vector2(r, r * 0.55), 14), color)


# ============================ THE BACK WALL ============================
class BackWallArt extends Node2D:
	var decor: ArenaDecor
	var rng := RandomNumberGenerator.new()

	func _draw() -> void:
		var c: Dictionary = decor.cfg
		var w: float = c.half_width + WALL_THICK
		var stone: Color = c.stone
		rng.seed = hash(decor.theme) + 7
		var h: float = 190.0
		match decor.theme:
			"henge", "quarry", "glacier":
				_cliff(w, h, stone)
			"forest":
				_tree_line(w, h)
			_:
				_masonry(w, h, stone)
		match decor.theme:
			"keep":
				_portcullis(Vector2(0, 0), 130.0, 150.0)
				for x in [-w * 0.4, w * 0.4]:
					_banner(Vector2(x, -h + 30), Color(0.42, 0.06, 0.06))
				for x in [-w * 0.8, -w * 0.15, w * 0.15, w * 0.8]:
					_chain(Vector2(x, -h + 10), 90.0)
			"oubliette":
				for x in [-w * 0.75, -w * 0.4, w * 0.4, w * 0.75]:
					_cell(Vector2(x, 0), 120.0, 130.0)
				for x in [-w * 0.15, w * 0.15]:
					_chain(Vector2(x, -h + 10), 120.0)
			"cathedral":
				for x in [-w * 0.6, 0.0, w * 0.6]:
					_window(Vector2(x, -h * 0.55), 70.0, 120.0)
			"ruins":
				for x in [-w * 0.5, w * 0.1, w * 0.65]:
					_breach(Vector2(x, -h + 20), rng.randf_range(80, 140))
			"shrine":
				_gate(Vector2(0, 0), 260.0, 170.0)
				for x in [-w * 0.7, -w * 0.4, w * 0.4, w * 0.7]:
					_lantern(Vector2(x, -h + 40))
			"crypt":
				for x in [-w * 0.75, -w * 0.45, -w * 0.15, w * 0.15, w * 0.45, w * 0.75]:
					_ossuary(Vector2(x, -20), 80.0, 120.0)
			"belfry":
				for x in [-w * 0.55, 0.0, w * 0.55]:
					_hanging_bell(Vector2(x, -h + 20), 1.3 if x == 0.0 else 1.0)
			"glacier":
				for i in 9:   # icicles hanging off the cliff
					var x: float = rng.randf_range(-w, w)
					draw_colored_polygon(PackedVector2Array([Vector2(x - 8, -h * 0.35), Vector2(x + 8, -h * 0.35), Vector2(x, -h * 0.35 + rng.randf_range(30, 70))]), Color(0.8, 0.92, 1.0, 0.85))
			"yard":
				_portcullis(Vector2(0, 0), 110.0, 130.0)
				_banner(Vector2(-w * 0.45, -h + 30), Color(0.2, 0.2, 0.25))
				_banner(Vector2(w * 0.45, -h + 30), Color(0.2, 0.2, 0.25))
		# Torches (their lights are added by the arena).
		if decor.theme in ["keep", "ruins", "oubliette", "yard", "quarry", "crypt", "belfry"]:
			for x in [-c.half_width * 0.6, -c.half_width * 0.2, c.half_width * 0.2, c.half_width * 0.6]:
				draw_rect(Rect2(x - 4, -76, 8, 22), Color(0.2, 0.15, 0.1))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 8, -76), Vector2(x, -100), Vector2(x + 8, -76)]), Color(1.0, 0.7, 0.3))

	func _masonry(w: float, h: float, stone: Color) -> void:
		draw_rect(Rect2(-w, -h, w * 2, h), stone.darkened(0.25))
		var y: float = -h
		var row: int = 0
		while y < 0:
			var x: float = -w + (24.0 if row % 2 else 0.0)
			while x < w:
				var s: float = rng.randf_range(-0.06, 0.08)
				draw_rect(Rect2(x + 1.5, y + 1.5, 45, 21), stone.lightened(s) if s > 0 else stone.darkened(-s))
				x += 48.0
			y += 24.0
			row += 1
		draw_rect(Rect2(-w, -12, w * 2, 12), Color(0, 0, 0, 0.45))   # shadow at its foot
		draw_rect(Rect2(-w, -h - 10, w * 2, 12), stone.lightened(0.1))   # the top ledge

	func _cliff(w: float, h: float, stone: Color) -> void:
		var pts := PackedVector2Array([Vector2(-w, 0)])
		var x: float = -w
		while x < w:
			pts.append(Vector2(x, -h + rng.randf_range(-40, 40)))
			x += rng.randf_range(40, 90)
		pts.append(Vector2(w, -h))
		pts.append(Vector2(w, 0))
		draw_colored_polygon(pts, stone.darkened(0.35))
		for i in 6:   # rock strata
			var y: float = -h * (i + 1) / 7.0
			draw_line(Vector2(-w, y + rng.randf_range(-6, 6)), Vector2(w, y + rng.randf_range(-6, 6)), stone.darkened(0.5), 2.0)
		draw_rect(Rect2(-w, -12, w * 2, 12), Color(0, 0, 0, 0.45))

	func _tree_line(w: float, h: float) -> void:
		var x: float = -w
		while x < w:
			var tw: float = rng.randf_range(16, 34)
			var th: float = rng.randf_range(h * 0.9, h * 1.6)
			var dark := Color(0.1, 0.12, 0.11).lerp(Color(0.16, 0.2, 0.18), rng.randf())
			draw_colored_polygon(PackedVector2Array([Vector2(x - tw, 0), Vector2(x - tw * 0.4, -th), Vector2(x + tw * 0.4, -th), Vector2(x + tw, 0)]), dark)
			for k in 3:
				var y: float = -th * rng.randf_range(0.5, 0.95)
				draw_line(Vector2(x, y), Vector2(x + rng.randf_range(-60, 60), y - rng.randf_range(20, 50)), dark, 4.0)
			x += rng.randf_range(30, 70)

	func _portcullis(at: Vector2, width: float, height: float) -> void:
		draw_rect(Rect2(at.x - width * 0.5 - 12, at.y - height - 12, width + 24, height + 12), Color(0.12, 0.1, 0.1))
		draw_rect(Rect2(at.x - width * 0.5, at.y - height, width, height), Color(0.02, 0.02, 0.03))
		var x: float = at.x - width * 0.5 + 10
		while x < at.x + width * 0.5:
			draw_line(Vector2(x, at.y - height), Vector2(x, at.y - 6), Color(0.28, 0.26, 0.26), 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, at.y - 8), Vector2(x, at.y), Vector2(x + 4, at.y - 8)]), Color(0.28, 0.26, 0.26))
			x += 18.0
		for y in [at.y - height * 0.7, at.y - height * 0.35]:
			draw_line(Vector2(at.x - width * 0.5, y), Vector2(at.x + width * 0.5, y), Color(0.25, 0.23, 0.23), 4.0)

	func _cell(at: Vector2, width: float, height: float) -> void:
		draw_rect(Rect2(at.x - width * 0.5, at.y - height, width, height), Color(0.02, 0.025, 0.02))
		# Something pale, sitting in the dark of the cell.
		draw_circle(Vector2(at.x - 10, at.y - 50), 7.0, Color(0.55, 0.52, 0.45))
		draw_line(Vector2(at.x - 10, at.y - 42), Vector2(at.x - 4, at.y - 16), Color(0.55, 0.52, 0.45), 3.0)
		var x: float = at.x - width * 0.5 + 8
		while x < at.x + width * 0.5:
			draw_line(Vector2(x, at.y - height), Vector2(x, at.y), Color(0.24, 0.23, 0.22), 3.0)
			x += 16.0
		draw_line(Vector2(at.x - width * 0.5, at.y - height), Vector2(at.x + width * 0.5, at.y - height), Color(0.24, 0.23, 0.22), 5.0)

	func _window(center: Vector2, width: float, height: float) -> void:
		var pts := PackedVector2Array()
		pts.append(center + Vector2(-width * 0.5, height * 0.5))
		for i in 13:
			var a: float = PI + PI * i / 12.0
			pts.append(center + Vector2(cos(a) * width * 0.5, -height * 0.5 + width * 0.5 + sin(a) * width * 0.8))
		pts.append(center + Vector2(width * 0.5, height * 0.5))
		draw_colored_polygon(pts, Color(0.06, 0.06, 0.1))
		var glass := [Color(0.5, 0.1, 0.15), Color(0.15, 0.2, 0.55), Color(0.55, 0.45, 0.15), Color(0.2, 0.4, 0.3)]
		for i in 10:
			var p: Vector2 = center + Vector2(rng.randf_range(-width * 0.38, width * 0.38), rng.randf_range(-height * 0.35, height * 0.45))
			draw_rect(Rect2(p - Vector2(7, 9), Vector2(14, 18)), glass[i % 4])
		draw_polyline(pts, Color(0.2, 0.19, 0.2), 4.0)
		draw_line(center + Vector2(0, -height * 0.5), center + Vector2(0, height * 0.5), Color(0.2, 0.19, 0.2), 3.0)

	func _breach(at: Vector2, width: float) -> void:
		var pts := PackedVector2Array([at + Vector2(-width * 0.5, -12)])
		for i in 6:
			pts.append(at + Vector2(-width * 0.5 + width * (i + 0.5) / 6.0, rng.randf_range(10, 80)))
		pts.append(at + Vector2(width * 0.5, -12))
		draw_colored_polygon(pts, Color(0.09, 0.11, 0.16))   # night sky through the hole

	## A great red gate (two posts, two beams).
	func _gate(at: Vector2, width: float, height: float) -> void:
		var red := Color(0.55, 0.08, 0.06)
		for s in [-1.0, 1.0]:
			draw_rect(Rect2(at.x + s * width * 0.38 - 9, at.y - height, 18, height), red)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-width * 0.6, -height - 10), at + Vector2(width * 0.6, -height - 10), at + Vector2(width * 0.52, -height + 8), at + Vector2(-width * 0.52, -height + 8)]), Color(0.12, 0.06, 0.05))
		draw_rect(Rect2(at.x - width * 0.45, at.y - height + 32, width * 0.9, 12), red)
		draw_rect(Rect2(at.x - 20, at.y - height + 8, 40, 26), Color(0.15, 0.08, 0.06))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-width * 0.3, 0), at + Vector2(width * 0.3, 0), at + Vector2(width * 0.3, -height * 0.7), at + Vector2(-width * 0.3, -height * 0.7)]), Color(0.05, 0.03, 0.04))

	func _lantern(at: Vector2) -> void:
		draw_line(at + Vector2(0, -30), at, Color(0.2, 0.15, 0.1), 2.0)
		draw_colored_polygon(Prop._ellipse(at + Vector2(0, 16), Vector2(13, 18), 14), Color(0.85, 0.2, 0.12))
		draw_rect(Rect2(at.x - 8, at.y - 2, 16, 4), Color(0.15, 0.1, 0.08))
		draw_rect(Rect2(at.x - 8, at.y + 32, 16, 4), Color(0.15, 0.1, 0.08))

	func _hanging_bell(at: Vector2, s: float) -> void:
		draw_line(at + Vector2(0, -40), at + Vector2(0, 10), Color(0.2, 0.15, 0.1), 3.0)
		var bronze := Color(0.42, 0.32, 0.18)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-12, 10) * s, at + Vector2(12, 10) * s, at + Vector2(20, 28) * s, at + Vector2(24, 60) * s, at + Vector2(34, 72) * s, at + Vector2(-34, 72) * s, at + Vector2(-24, 60) * s, at + Vector2(-20, 28) * s]), bronze)
		draw_line(at + Vector2(-34, 72) * s, at + Vector2(34, 72) * s, bronze.darkened(0.4), 4.0)
		draw_line(at + Vector2(-10, 18) * s, at + Vector2(-18, 60) * s, bronze.lightened(0.3), 3.0)
		draw_line(at + Vector2(40, 0) * s, at + Vector2(50, 170), Color(0.45, 0.38, 0.25), 2.0)   # its rope

	## An arched niche stacked with skulls.
	func _ossuary(at: Vector2, width: float, height: float) -> void:
		var pts := PackedVector2Array([at + Vector2(-width * 0.5, 0)])
		for i in 13:
			var a: float = PI + PI * i / 12.0
			pts.append(at + Vector2(cos(a) * width * 0.5, -height + width * 0.5 + sin(a) * width * 0.5))
		pts.append(at + Vector2(width * 0.5, 0))
		draw_colored_polygon(pts, Color(0.03, 0.035, 0.035))
		var y: float = -10.0
		while y > -height + 30:
			var x: float = -width * 0.5 + 12
			while x < width * 0.5 - 8:
				draw_circle(at + Vector2(x, y), 7.0, Color(0.5, 0.48, 0.4))
				draw_circle(at + Vector2(x - 2.5, y - 1), 1.8, Color(0.05, 0.05, 0.05))
				draw_circle(at + Vector2(x + 2.5, y - 1), 1.8, Color(0.05, 0.05, 0.05))
				x += 16.0
			y -= 16.0
		draw_polyline(pts, Color(0.22, 0.24, 0.24), 4.0)

	func _banner(at: Vector2, color: Color) -> void:
		draw_line(at + Vector2(-26, 0), at + Vector2(26, 0), Color(0.3, 0.25, 0.2), 4.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-22, 0), at + Vector2(22, 0), at + Vector2(22, 110), at + Vector2(10, 96), at + Vector2(0, 116), at + Vector2(-12, 98), at + Vector2(-22, 110)]), color)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, 30), at + Vector2(10, 48), at + Vector2(0, 66), at + Vector2(-10, 48)]), Color(0.7, 0.6, 0.35))

	func _chain(at: Vector2, length: float) -> void:
		var y: float = 0.0
		while y < length:
			draw_arc(at + Vector2(0, y), 5.0, 0.0, TAU, 8, Color(0.3, 0.28, 0.28), 2.0)
			y += 9.0


# ============================ THE FRONT EDGE ============================
## A low ledge along the bottom edge (in front of everything).
class FrontEdgeArt extends Node2D:
	var decor: ArenaDecor

	func _draw() -> void:
		var c: Dictionary = decor.cfg
		var w: float = c.half_width + WALL_THICK
		var stone: Color = c.stone
		if decor.theme == "forest":
			stone = Color(0.08, 0.09, 0.08)
		draw_rect(Rect2(-w, 0, w * 2, 40), stone.darkened(0.45))
		draw_rect(Rect2(-w, 0, w * 2, 5), stone.lightened(0.05))
		# The sides: a dark border.
		draw_rect(Rect2(-w, c.top - c.bottom - 200, WALL_THICK, c.bottom - c.top + 240), stone.darkened(0.6))
		draw_rect(Rect2(w - WALL_THICK, c.top - c.bottom - 200, WALL_THICK, c.bottom - c.top + 240), stone.darkened(0.6))


# ============================ DANGERS: hazards and barrels ============================
const BarrelScript = preload("res://levels/barrel.gd")
const HazardScript = preload("res://levels/hazard.gd")

## Each arena's hazard: [kind, style, how many vents]. "fall" = things fall
## from above; "vent" = fixed spots that erupt.
const DANGERS := {
	"keep": ["vent", "lava", 3],
	"oubliette": ["vent", "steam", 3],
	"shrine": ["vent", "flame", 3],
	"crypt": ["vent", "miasma", 3],
	"yard": ["vent", "miasma", 2],
	"quarry": ["fall", "rock", 0],
	"ruins": ["fall", "masonry", 0],
	"cathedral": ["fall", "glass", 0],
	"glacier": ["fall", "icicle", 0],
	"henge": ["fall", "lightning", 0],
	"forest": ["fall", "branch", 0],
	"belfry": ["fall", "debris", 0],
}

## Barrels and vents go on a grid of spots across the floor (shuffled the
## same way every time for each arena). Spots too close to a pillar, to each
## other, a wall or where the fighters start are skipped.
const BARRELS: int = 3       # spots with barrels (the first one gets a pair: chain reaction)


func _add_dangers() -> void:
	var taken: Array = []
	for child in get_children():
		if child is Prop:
			taken.append(child.position)
	var starts: Array = [Vector2(0, 300), Vector2(0, -160), Vector2(0, -40)]
	var grid: Array = []
	for gx in range(-5, 6):
		for gy in range(-3, 4):
			grid.append(Vector2(gx * cfg.half_width * 0.14, 15.0 + gy * 105.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme)
	for i in range(grid.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Vector2 = grid[i]
		grid[i] = grid[j]
		grid[j] = swap
	var spots: Array = []
	for at in grid:
		if at.y < cfg.top + 80.0 or at.y > cfg.bottom - 60.0:
			continue
		var ok: bool = true
		for p in taken + spots:
			if at.distance_to(p) < 160.0:
				ok = false
		for p in starts:
			if at.distance_to(p) < 190.0:
				ok = false
		if ok:
			spots.append(at)
	var d: Array = DANGERS.get(theme, ["fall", "rock", 0])
	var vents: int = d[2] if d[0] == "vent" else 0
	# Barrels first (from the front of the list), vents from the back.
	for i in mini(BARRELS, spots.size()):
		_barrel("Barrel%d" % (i + 1), spots[i])
		if i == 0:
			_barrel("Barrel%db" % (i + 1), spots[i] + Vector2(46, 22))
	for i in vents:
		var k: int = spots.size() - 1 - i
		if k < BARRELS:
			break
		var vent := HazardScript.new()
		vent.name = "Vent%d" % (i + 1)
		vent.kind = "vent"
		vent.style = d[1]
		vent.position = spots[k]
		add_child(vent)
	if d[0] == "fall":
		var sky := HazardScript.new()
		sky.name = "Falling"
		sky.kind = "fall"
		sky.style = d[1]
		sky.area = Rect2(-cfg.half_width + 80.0, cfg.top + 80.0, cfg.half_width * 2.0 - 160.0, cfg.bottom - cfg.top - 140.0)
		add_child(sky)


func _barrel(barrel_name: String, at: Vector2) -> void:
	var b := BarrelScript.new()
	b.name = barrel_name
	b.position = at
	add_child(b)
