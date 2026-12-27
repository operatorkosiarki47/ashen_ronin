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
##   peak      THE HOLLOW RONIN  - a mountaintop over the void (the secret fight)
##   eclipse   THE BLACK SUN     - the last round floor in the world, and the sun
##   yard      (test arena)      - a grim graveyard courtyard (tests/fixtures only)
##
## Put this node (named "Decor") in an arena scene and pick `theme`.
## Obstacles become its children (find them with find_child("Pillar2")).

@export_enum("keep", "ruins", "cathedral", "henge", "quarry", "forest", "oubliette", "yard", "shrine", "crypt", "glacier", "belfry", "peak", "eclipse") var theme: String = "keep"

const Layouts = preload("res://levels/arena_layouts.gd")   # the shape of each arena
const FloorArt = preload("res://levels/floor_art.gd")
const WallArt = preload("res://levels/wall_art.gd")
const OutsideArt = preload("res://levels/outside_art.gd")
const PitArt = preload("res://levels/pit_art.gd")
const Pieces = preload("res://levels/pieces.gd")
const Flame = preload("res://levels/flame.gd")
const PaintNoise = preload("res://effects/paint_noise.gd")

const WALL_THICK: float = 30.0
const WALL_HEIGHT: float = 190.0
const PIT_LAYER: int = 32       # pits stop feet (layer 6), but nothing that flies
const NAV_CELL: float = 40.0    # the bosses' map of the floor, in squares this big
const NAV_MARGIN: float = 36.0  # ...how far they keep from walls and pits
## Drawings that never change (the floor) are painted ONCE into a picture this
## many times sharper than the world, and the picture is shown instead: one
## draw call instead of hundreds, every frame.
const BAKE_SCALE: float = 1.75

## Each theme: arena half-width, top and bottom edge, colors, and obstacles.
## Obstacles: [name, kind, position, footprint, height, glow]
const THEMES := {
	"keep": {
		"half_width": 800.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.64, 0.62, 0.63), "tint": Color(1.02, 0.98, 0.95),
		"floor": Color(0.25, 0.24, 0.235), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
		"particles": "embers",
		"props": [
			["Brazier", "brazier", Vector2(-430, -230), Vector2(48, 24), 70.0, true],
			["Brazier2", "brazier", Vector2(430, -230), Vector2(48, 24), 70.0, true],
			["Brazier3", "brazier", Vector2(-430, 270), Vector2(48, 24), 70.0, true],
			["Brazier4", "brazier", Vector2(430, 270), Vector2(48, 24), 70.0, true],
			["Pillar", "pillar", Vector2(-350, -290), Vector2(64, 24), 150.0, false],
			["Pillar2", "pillar", Vector2(350, -290), Vector2(64, 24), 150.0, false],
		],
	},
	"ruins": {
		"half_width": 950.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.66, 0.68, 0.72), "tint": Color(0.98, 1.0, 1.02),
		"floor": Color(0.265, 0.265, 0.265), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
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
		"half_width": 760.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.58, 0.59, 0.65), "tint": Color(0.97, 0.98, 1.04),
		"floor": Color(0.225, 0.225, 0.235), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
		"particles": "dust",
		"props": [
			["Candle", "candelabra", Vector2(-695, -130), Vector2(30, 14), 90.0, true],
			["Candle2", "candelabra", Vector2(695, -130), Vector2(30, 14), 90.0, true],
			["Candle3", "candelabra", Vector2(-345, 390), Vector2(30, 14), 90.0, true],
			["Candle4", "candelabra", Vector2(345, 390), Vector2(30, 14), 90.0, true],
			["Statue", "statue", Vector2(-335, -300), Vector2(60, 26), 150.0, false],
			["Statue2", "statue", Vector2(335, -300), Vector2(60, 26), 150.0, false],
		],
	},
	"henge": {
		"half_width": 820.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.64, 0.67, 0.71), "tint": Color(0.96, 1.0, 1.03),
		"floor": Color(0.25, 0.25, 0.242), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.74, 0.79, 0.85),
		"particles": "rain",
		"props": [],   # the stone ring is placed in code (see _ready)
	},
	# The secret fight: the Ashen Peak, a burnt mountaintop under a blood-red sky.
	"peak": {
		"half_width": 760.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.68, 0.66, 0.67), "tint": Color(1.03, 0.98, 0.97),
		"floor": Color(0.25, 0.24, 0.24), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
		"particles": "ash_wind",
		"props": [
			["Grave", "statue", Vector2(-430, -335), Vector2(60, 26), 150.0, false],
			["Grave2", "statue", Vector2(430, -335), Vector2(60, 26), 150.0, false],
			["Rock", "boulder", Vector2(-560, 260), Vector2(130, 44), 80.0, false],
			["Rock2", "boulder", Vector2(580, 220), Vector2(120, 40), 70.0, false],
			["Brazier", "candelabra", Vector2(-230, -400), Vector2(30, 14), 90.0, true],
			["Brazier2", "candelabra", Vector2(230, -400), Vector2(30, 14), 90.0, true],
		],
	},
	# The last fight: one round floor hung in nothing, right under the sun.
	"eclipse": {
		"half_width": 740.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.64, 0.61, 0.63), "tint": Color(1.03, 0.97, 0.96),
		"floor": Color(0.235, 0.228, 0.232), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.52, 0.3),
		"particles": "ash_wind",
		"props": [
			["Saint", "statue", Vector2(-560, -110), Vector2(60, 26), 160.0, false],
			["Saint2", "statue", Vector2(560, -110), Vector2(60, 26), 160.0, false],
			["Saint3", "statue", Vector2(-330, -310), Vector2(60, 26), 150.0, false],
			["Saint4", "statue", Vector2(330, -310), Vector2(60, 26), 150.0, false],
			["Candle", "candelabra", Vector2(-470, 230), Vector2(30, 14), 90.0, true],
			["Candle2", "candelabra", Vector2(470, 230), Vector2(30, 14), 90.0, true],
		],
	},
	"quarry": {
		"half_width": 850.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.68, 0.67, 0.66), "tint": Color(1.03, 1.0, 0.95),
		"floor": Color(0.27, 0.262, 0.252), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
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
		"ambient": Color(0.62, 0.65, 0.65), "tint": Color(0.97, 1.01, 0.99),
		"floor": Color(0.25, 0.248, 0.236), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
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
		"ambient": Color(0.6, 0.62, 0.62), "tint": Color(0.98, 1.01, 0.97),
		"floor": Color(0.225, 0.23, 0.225), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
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
		"ambient": Color(0.65, 0.65, 0.67), "tint": Color(1.0, 1.0, 1.0),
		"floor": Color(0.24, 0.24, 0.24), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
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
		"ambient": Color(0.64, 0.61, 0.62), "tint": Color(1.04, 0.98, 0.96),
		"floor": Color(0.235, 0.21, 0.195), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
		"particles": "petals",
		"props": [
			["Brazier", "brazier", Vector2(-520, -250), Vector2(48, 24), 70.0, true],
			["Brazier2", "brazier", Vector2(520, -250), Vector2(48, 24), 70.0, true],
			["Statue", "statue", Vector2(-640, 230), Vector2(50, 26), 120.0, false],
			["Statue2", "statue", Vector2(640, 230), Vector2(50, 26), 120.0, false],
			["Pillar", "pillar", Vector2(-350, -300), Vector2(46, 20), 150.0, false],
			["Pillar2", "pillar", Vector2(350, -300), Vector2(46, 20), 150.0, false],
		],
	},
	"crypt": {
		"half_width": 760.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.56, 0.59, 0.61), "tint": Color(0.96, 1.01, 1.01),
		"floor": Color(0.235, 0.24, 0.24), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
		"particles": "wisps",
		"props": [
			["Candelabra", "candelabra", Vector2(-420, -260), Vector2(30, 18), 90.0, true],
			["Candelabra2", "candelabra", Vector2(420, -260), Vector2(30, 18), 90.0, true],
			["Candelabra3", "candelabra", Vector2(-420, 300), Vector2(30, 18), 90.0, true],
			["Candelabra4", "candelabra", Vector2(420, 300), Vector2(30, 18), 90.0, true],
			["Grave", "gravestone", Vector2(-695, -330), Vector2(40, 14), 52.0, false],
			["Grave2", "gravestone", Vector2(-695, 80), Vector2(40, 14), 48.0, false],
			["Grave3", "gravestone", Vector2(695, -330), Vector2(40, 14), 56.0, false],
			["Grave4", "gravestone", Vector2(695, 80), Vector2(40, 14), 44.0, false],
			["Statue", "statue", Vector2(-230, -370), Vector2(50, 26), 130.0, true],
		],
	},
	"glacier": {
		"half_width": 880.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.66, 0.69, 0.74), "tint": Color(0.95, 1.0, 1.05),
		"floor": Color(0.31, 0.32, 0.33), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.74, 0.79, 0.85),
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
		"ambient": Color(0.65, 0.64, 0.64), "tint": Color(1.03, 1.0, 0.95),
		"floor": Color(0.255, 0.246, 0.235), "stone": Color(0.33, 0.325, 0.325), "accent": Color(0.95, 0.62, 0.36),
		"particles": "dust",
		"props": [
			["Pillar", "pillar", Vector2(-620, -245), Vector2(60, 24), 170.0, false],
			["Pillar2", "pillar", Vector2(620, -245), Vector2(60, 24), 170.0, false],
			["Pillar3", "broken_column", Vector2(-620, 270), Vector2(60, 24), 80.0, false],
			["Pillar4", "broken_column", Vector2(620, 270), Vector2(60, 24), 100.0, false],
			["Brazier", "brazier", Vector2(-380, 330), Vector2(44, 22), 66.0, true],
			["Brazier2", "brazier", Vector2(380, -330), Vector2(44, 22), 66.0, true],
		],
	}
}

var cfg: Dictionary
var flash: float = 0.0          # storm lightning, 0..1
var _flash_timer: float = 4.0
var storm: float = 1.0          # how often it strikes (levels/arena_turn.gd)
var ambient_now: Color         # the darkness as it is now
var _turn: Node
var _modulate: CanvasModulate
var _sky: ShaderMaterial
var outline: PackedVector2Array    # the floor's shape
var pits: Array = []               # [style, points] each
var walls: Array = []              # back walls: {mid, half, slope, height, flat}
var _map := AStarGrid2D.new()


func _ready() -> void:
	Pieces.enter(theme)
	cfg = THEMES[theme]
	ambient_now = cfg.ambient
	y_sort_enabled = true
	var w: float = cfg.half_width
	var top: float = cfg.top
	var bottom: float = cfg.bottom
	# Darkness: everything is dimmed, and LIGHTS bring the color back.
	_modulate = CanvasModulate.new()
	_modulate.color = cfg.ambient
	add_child(_modulate)
	add_to_group("arena_decor")
	outline = Layouts.outline_of(theme, w, top, bottom)
	pits = Layouts.pits_of(theme)
	walls = _find_walls()
	# The floor.
	var ground := FloorArt.new()
	ground.decor = self
	if DisplayServer.get_name() != "headless":
		add_child(preload("res://levels/light_map.gd").new(self, Rect2(-w - 320, top - 460, w * 2 + 640, bottom - top + 760)))
	bake(ground, Rect2(-w - 120, top - 120, w * 2 + 240, bottom - top + 240), -10)
	# Walls: solid all around, following the outline.
	_solid_edge()
	_add_sky()
	if edge() == "water":
		var lake := PackedVector2Array([Vector2(-w - 1100, top - 60), Vector2(w + 1100, top - 60), Vector2(w + 1100, bottom + 900), Vector2(-w - 1100, bottom + 900)])
		for piece in outside_pieces():
			for part in Geometry2D.intersect_polygons(piece, lake):
				_liquid(part, Layouts.LAYOUTS[theme].water, -12)
	for k in walls.size():
		var back := WallArt.new()
		back.name = "BackWall%d" % k
		back.decor = self
		back.wall = walls[k]
		back.index = k
		back.transform = Transform2D(Vector2(1, walls[k].slope), Vector2(0, 1), walls[k].mid)   # leans along slanted walls
		back.z_index = -5
		add_child(back)
	_dress_edges()
	for pit in pits:
		_add_pit(pit[0], pit[1])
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
	# Small fires at the foot of the walls.
	for wall in walls:
		if not wall.flat or wall.height < WALL_HEIGHT or theme not in TORCH_THEMES:
			continue
		for x in torch_spots(wall.half):
			var at: Vector2 = wall.mid + Vector2(x, 8)
			var torch := FlickerLight.make(Color(0.92, 0.7, 0.52), 290.0, 0.8)
			torch.position = at + Vector2(0, -66)
			add_child(torch)
			if theme in ["crypt", "cathedral"]:
				_wall_piece("CandleHeap", at, Vector2.ONE)
				for c in Prop.HEAP_FLAMES:
					_wall_flame(at + c, Vector2(9, 15))
			else:
				_wall_piece("Brazier", at, Vector2(0.8, 0.9))
				_wall_flame(at + Vector2(0, -64), Vector2(34, 46))
	# The last daylight: one wide, cold pool of it where the fight is.
	var pool := FlickerLight.make(Color(0.86, 0.9, 0.97), 640.0, 0.42, false)
	pool.name = "Daylight"
	pool.position = Vector2(0, 40)
	pool.set_meta("no_shadow", true)
	add_child(pool)
	if theme in ["cathedral", "ruins", "henge", "glacier", "peak", "eclipse", "forest"]:   # and what the dead sun still gives
		var moon := FlickerLight.make(Color(0.78, 0.84, 0.95), 820.0, 0.5, false)
		moon.position = Vector2(SKIES[theme][0] * 0.6, top + 10)
		add_child(moon)
	for light in get_children():   # torches, lanterns and daylight throw shadows
		if light is PointLight2D and not light.has_meta("no_shadow"):
			GameFeel.soft_shadows(light)
	_add_particles()
	_add_fog(9 if theme in ["forest", "henge", "glacier", "crypt"] else 5, 0.075)
	_add_atmosphere()
	_add_post_fx()
	GameFeel.set_ink_rim(Color(0.86, 0.85, 0.82).lerp(cfg.accent, 0.25))   # fighters catch the arena's light
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("play_ambience"):
		var amb: Array = AMBIENCE.get(theme, ["amb_wind", -16.0])
		sfx.play_ambience(amb[0], amb[1])
	var run: Node = get_node_or_null("/root/Run")
	if run != null and run.hazards_enabled and not run.is_tutorial():
		_add_dangers()
	_map_floor()
	set_process(theme == "henge")


# ============================ THE SHAPE OF THE PLACE ============================
## The black sun of each arena: [x, y, radius, brightness of the haze]
const SKIES := {
	"keep": [420.0, -735.0, 58.0, 0.24], "ruins": [-150.0, -600.0, 118.0, 0.36], "cathedral": [0.0, -686.0, 92.0, 0.42],
	"henge": [160.0, -625.0, 105.0, 0.33], "peak": [0.0, -650.0, 190.0, 0.38], "eclipse": [0.0, -665.0, 265.0, 0.36], "quarry": [330.0, -725.0, 62.0, 0.3],
	"forest": [70.0, -620.0, 118.0, 0.38], "oubliette": [0.0, -900.0, 40.0, 0.14], "yard": [200.0, -640.0, 90.0, 0.32],
	"shrine": [0.0, -650.0, 150.0, 0.34], "crypt": [0.0, -900.0, 40.0, 0.15], "glacier": [-260.0, -735.0, 74.0, 0.42],
	"belfry": [120.0, -625.0, 96.0, 0.35],
}


func _add_sky() -> void:
	var s: Array = SKIES[theme]
	var haze := Color(s[3], s[3] * 0.995, s[3] * 1.02)
	var w: float = cfg.half_width + 1100.0
	var area := Rect2(-w, cfg.top - 900.0, w * 2.0, cfg.bottom - cfg.top + 1800.0)
	var sky := ColorRect.new()
	sky.name = "DeadSky"
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.position = area.position
	sky.size = area.size
	sky.z_index = -16
	_sky = PaintNoise.material("res://effects/dead_sky.gdshader", {
		"origin": area.position, "area": area.size, "horizon": cfg.top + 10.0, "haze": haze,
		"sun": Vector3(s[0], s[1], s[2]), "open": 1.0 if edge() == "void" else 0.0,
	})
	sky.material = _sky
	add_child(sky)
	for kind in (["spires", "flank", "mist"] if edge() == "water" else ["spires", "flank"]) if edge() != "solid" else ["spires"]:
		var far := OutsideArt.new()
		far.name = kind.capitalize()
		far.decor = self
		far.kind = kind
		far.haze = haze
		far.material = GameFeel.unshaded()
		far.z_index = {"spires": -14, "flank": -11, "mist": -11}[kind]
		add_child(far)


## Low walls below the front edges, heaps and mourners along the back ones:
## only pictures, at spots nobody walks through.
func _dress_edges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme) + 9
	var front: Array = {"forest": ["Roots0", "Rubble0", "Roots1"], "henge": ["Rubble0", "MenhirBroken", "Rubble2"], "glacier": ["Shards", "Rubble0"], "quarry": ["Rubble1", "TombHeapB", "Rubble2"]}.get(theme, ["Parapet0", "Parapet1"])
	var foot: Array = {
		"keep": ["Rubble0", "Mourner", "Rubble1"], "ruins": ["Rubble0", "Mourners", "Fallen", "SwordGrave", "Rubble2"],
		"cathedral": ["Mourners", "CandleHeapS", "Rubble2", "Mourner"], "henge": ["Mourner", "Rubble1"], "peak": [], "eclipse": [],
		"quarry": ["Grave", "Rubble1", "GraveCross", "Rubble2"], "forest": ["Roots0", "Grave", "Roots1", "Mourner"],
		"oubliette": ["Rubble1", "MournerB", "Rubble0"], "crypt": ["CandleHeapS", "Mourner", "Rubble1"],
		"glacier": ["Shards", "MournerB", "Rubble2"], "belfry": ["Rubble0", "Fallen", "Mourner", "Rubble2"],
		"yard": ["Rubble0"], "shrine": ["CandleHeapS", "MournerB"],
	}[theme]
	var n: int = outline.size()
	for k in n:
		var a: Vector2 = outline[k]
		var b: Vector2 = outline[(k + 1) % n]
		var long: float = a.distance_to(b)
		if b.x - a.x > 40.0 and not foot.is_empty():
			var x: float = rng.randf_range(30, 90)
			while x < long - 40.0:
				var at: Vector2 = a.lerp(b, x / long) + Vector2(0, rng.randf_range(3, 11))
				var spare: bool = true
				for wall in walls:   # (not on top of the fires)
					if wall.flat and theme in TORCH_THEMES and wall.height >= WALL_HEIGHT:
						for t in torch_spots(wall.half):
							if at.distance_to(wall.mid + Vector2(t, 8)) < 75.0:
								spare = false
				if spare and not (theme in ["keep", "shrine"] and absf(at.x) < 130.0):
					var s: float = rng.randf_range(0.8, 1.05)
					_wall_piece(foot[rng.randi() % foot.size()], at, Vector2(s, s))
				x += rng.randf_range(100, 230)
		elif a.x - b.x > 60.0 and edge() == "solid":
			var many: int = maxi(1, roundi((a.x - b.x) / 140.0))
			for i in many:
				var at: Vector2 = a.lerp(b, (i + 0.5) / many) + Vector2(0, 58 if front[0] == "Parapet0" else 44)
				_wall_piece(front[(i + k) % front.size()], at, Vector2((a.x - b.x) / many / 146.0, 1.0), Color(0.55, 0.55, 0.57))


func _wall_piece(called: String, at: Vector2, size: Vector2, shade: Color = Color.WHITE) -> void:
	var piece: Polygon2D = Pieces.make(called, at, size, shade)
	piece.z_index = -4
	add_child(piece)


func _wall_flame(at: Vector2, size: Vector2) -> void:
	var fire: Node2D = Flame.make(at, size, cfg.accent, 5 if size.y > 30.0 else 0)
	fire.z_index = -4
	add_child(fire)


const TORCH_THEMES := ["keep", "ruins", "oubliette", "yard", "quarry", "crypt", "belfry"]


## Where the torches hang on a wall this wide.
static func torch_spots(half: float) -> Array:
	if half > 380.0:
		return [-half * 0.6, -half * 0.2, half * 0.2, half * 0.6]
	return [-half * 0.72, half * 0.72] if half > 200.0 else [0.0]


## What lies past the floor: "solid", "void" or "water".
func edge() -> String:
	return Layouts.LAYOUTS.get(theme, {}).get("edge", "solid")


## The outline's upper edges: these get a tall wall facing us. A wall never
## grows over a piece of floor behind it.
func _find_walls() -> Array:
	var found: Array = []
	for k in outline.size():
		var a: Vector2 = outline[k]
		var b: Vector2 = outline[(k + 1) % outline.size()]
		if b.x - a.x < 40.0:
			continue   # a side or a front edge
		var slope: float = (b.y - a.y) / (b.x - a.x)
		var height: float = WALL_HEIGHT
		for part in [0.15, 0.5, 0.85]:
			var from: Vector2 = a.lerp(b, part) - Vector2(0, 2)
			for i in outline.size():
				var hit = Geometry2D.segment_intersects_segment(from, from - Vector2(0, WALL_HEIGHT + 20.0), outline[i], outline[(i + 1) % outline.size()])
				if hit != null:
					height = minf(height, from.y - hit.y - 8.0)
		if height < 50.0:
			continue
		found.append({"mid": (a + b) * 0.5, "half": (b.x - a.x) * 0.5, "slope": slope, "height": height, "flat": absf(slope) < 0.05})
	return found


## Everything past the outline, as simple shapes (`grow` limits it to a band
## that wide around the floor).
func outside_pieces(grow: float = 0.0) -> Array:
	var far: float = cfg.half_width + 1100.0
	var pieces: Array = []
	for side in [Rect2(-far, cfg.top - 900.0, far, cfg.bottom - cfg.top + 1800.0), Rect2(0, cfg.top - 900.0, far, cfg.bottom - cfg.top + 1800.0)]:
		var areas: Array = [PackedVector2Array([side.position, Vector2(side.end.x, side.position.y), side.end, Vector2(side.position.x, side.end.y)])]
		if grow > 0.0:
			var ring: Array = Geometry2D.offset_polygon(outline, grow)
			areas = Geometry2D.intersect_polygons(areas[0], ring[0])
		for area in areas:
			pieces.append_array(Geometry2D.clip_polygons(area, outline))
	return pieces


func _solid_edge() -> void:
	var body := StaticBody2D.new()
	body.name = "Walls"
	for k in outline.size():
		var a: Vector2 = outline[k]
		var b: Vector2 = outline[(k + 1) % outline.size()]
		var along: Vector2 = (b - a).normalized()
		var out: Vector2 = Vector2(along.y, -along.x) * WALL_THICK
		var inset: Vector2 = along * minf(WALL_THICK, a.distance_to(b) * 0.4)
		var shape := CollisionShape2D.new()
		var poly := ConvexPolygonShape2D.new()
		poly.points = PackedVector2Array([a, b, b + out - inset, a + out + inset])
		shape.shape = poly
		body.add_child(shape)
	add_child(body)


func _add_pit(style: String, pts: PackedVector2Array) -> void:
	var look: Array = Layouts.PITS[style]
	var body := StaticBody2D.new()
	body.name = "Pit"
	body.collision_layer = PIT_LAYER
	body.collision_mask = 0
	for part in Geometry2D.decompose_polygon_in_convex(pts):
		var shape := CollisionShape2D.new()
		var poly := ConvexPolygonShape2D.new()
		poly.points = part
		shape.shape = poly
		body.add_child(shape)
	add_child(body)
	var art := PitArt.new()
	art.points = pts
	art.depth = look[1]
	art.rock = Color(0.32, 0.33, 0.345) if style == "icewater" else Color(0.27, 0.262, 0.258)
	art.z_index = -9
	add_child(art)
	if look[2] != "":
		for piece in Geometry2D.intersect_polygons(pts, _moved(pts, look[1])):
			_liquid(piece, style)
	if look[2] == "lava":   # what is left of its glow
		var box := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			box = box.expand(p)
		var glow := FlickerLight.make(Color(0.95, 0.5, 0.26), maxf(box.size.x, box.size.y) + 130.0, 0.6)
		glow.flicker = 0.08
		glow.flicker_speed = 2.0
		glow.position = box.get_center()
		glow.set_meta("no_shadow", true)
		add_child(glow)


static func _moved(pts: PackedVector2Array, down: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2(0, down)) * pts


## The world is dead, and so is what runs in it: [dark, light]
const LIQUIDS := {
	"lava": [Color(0.085, 0.075, 0.075), Color(0.95, 0.4, 0.12)],
	"water": [Color(0.022, 0.024, 0.028), Color(0.3, 0.32, 0.35)],
	"swamp": [Color(0.022, 0.024, 0.02), Color(0.24, 0.25, 0.22)],
	"sewage": [Color(0.026, 0.028, 0.02), Color(0.25, 0.26, 0.2)],
	"blood": [Color(0.05, 0.016, 0.014), Color(0.26, 0.13, 0.115)],
	"icewater": [Color(0.016, 0.02, 0.026), Color(0.34, 0.37, 0.4)],
}

func _liquid(piece: PackedVector2Array, style: String, z: int = -8) -> void:
	var pool := Polygon2D.new()
	pool.name = "Liquid"
	pool.polygon = piece
	pool.z_index = z
	pool.material = PaintNoise.material("res://effects/liquid.gdshader", {
		"deep": LIQUIDS[style][0], "bright": LIQUIDS[style][1], "lava": style == "lava",
	})
	add_child(pool)


# ============================ FINDING THE WAY (bosses) ============================
## Is this a spot you can stand on, at least `margin` from walls and pits?
func is_floor(at: Vector2, margin: float = 0.0) -> bool:
	if not Geometry2D.is_point_in_polygon(at, outline) or (margin > 0.0 and _near(at, outline, margin)):
		return false
	for pit in pits:
		if Geometry2D.is_point_in_polygon(at, pit[1]) or (margin > 0.0 and _near(at, pit[1], margin)):
			return false
	return true


static func _near(at: Vector2, shape: PackedVector2Array, margin: float) -> bool:
	for k in shape.size():
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, shape[k], shape[(k + 1) % shape.size()])) < margin:
			return true
	return false


var _walkable: Array = []   # squares clear of walls and pits (pillars and barrels come and go)

func _map_floor() -> void:
	var w: float = cfg.half_width
	_map.region = Rect2i(Vector2i((Vector2(-w, cfg.top) / NAV_CELL).floor()), Vector2i((Vector2(w * 2, cfg.bottom - cfg.top) / NAV_CELL).ceil()) + Vector2i.ONE)
	_map.cell_size = Vector2(NAV_CELL, NAV_CELL)
	_map.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_map.update()
	for x in range(_map.region.position.x, _map.region.end.x):
		for y in range(_map.region.position.y, _map.region.end.y):
			if is_floor(Vector2(x, y) * NAV_CELL, NAV_MARGIN):
				_walkable.append(Vector2i(x, y))
	map_things()


## Put the pillars and barrels on the map (again, when one is destroyed).
func map_things() -> void:
	var things: Array = []
	for child in get_children():
		if child is StaticBody2D and child.get_script() == BarrelScript and child.collision_layer != 0:
			things.append([child.position, Vector2(58, 48)])
		elif child is Prop and child.collision_layer != 0:
			things.append([child.position - Vector2(0, 0.0 if child._round else child.footprint.y * 0.5), child.footprint * 0.5 + Vector2(NAV_MARGIN, NAV_MARGIN)])
	var open: Dictionary = {}
	for cell in _walkable:
		var at := Vector2(cell) * NAV_CELL
		var free: bool = true
		for thing in things:
			if ((at - thing[0]) / thing[1]).length() < 1.0:
				free = false
				break
		if free:
			open[cell] = true
	# Only what can be reached from the middle counts (no lonely corners).
	_map.fill_solid_region(_map.region, true)
	var start := Vector2i.ZERO
	for cell in open:
		if start == Vector2i.ZERO or cell.distance_squared_to(Vector2i(0, 7)) < start.distance_squared_to(Vector2i(0, 7)):
			start = cell
	var todo: Array = [start]
	open.erase(start)
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		_map.set_point_solid(cell, false)
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if open.has(cell + step):
				open.erase(cell + step)
				todo.append(cell + step)


func _open_cell(at: Vector2) -> bool:
	var cell := Vector2i((at / NAV_CELL).round())
	return _map.is_in_boundsv(cell) and not _map.is_point_solid(cell)


## The nearest open square (the spot itself if it's fine).
func _nearest_cell(at: Vector2) -> Vector2i:
	var cell := Vector2i((at / NAV_CELL).round())
	var best := cell
	var best_d: float = INF
	for ring in 8:
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var c := cell + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and _map.is_in_boundsv(c) and not _map.is_point_solid(c):
					var d: float = at.distance_to(Vector2(c) * NAV_CELL)
					if d < best_d:
						best_d = d
						best = c
		if best_d < INF:
			break
	return best


## Can you walk straight from here to there?
func clear_walk(from: Vector2, to: Vector2) -> bool:
	var steps: int = ceili(from.distance_to(to) / 24.0)
	for k in range(1, steps):
		var at: Vector2 = from.lerp(to, float(k) / steps)
		# (Right at either end a fighter may be hugging a wall: that's fine.)
		if not _open_cell(at) and at.distance_to(from) > 44.0 and at.distance_to(to) > 44.0:
			return false
	return true


## Which way to walk from here to get there: straight if nothing is in
## between, else toward the furthest corner of the way around that we can see.
## (`careful`: only to the next square, for someone caught on a corner.)
func way(from: Vector2, to: Vector2, careful: bool = false) -> Vector2:
	if careful:
		var here: Vector2 = Vector2(_nearest_cell(from)) * NAV_CELL
		if here.distance_to(from) > 8.0:
			return (here - from).normalized()
	if not careful and clear_walk(from, to):
		return (to - from).normalized()
	var path: PackedVector2Array = _map.get_point_path(_nearest_cell(from), _nearest_cell(to), true)
	for k in range(path.size() - 1, -1, -1):
		if path[k].distance_to(from) > 12.0 and (k <= 1 or not careful and clear_walk(from, path[k])):
			return (path[k] - from).normalized()
	return (to - from).normalized()


## A spot for someone to appear on: `at` if it's good floor, else the nearest.
func safe_spot(at: Vector2) -> Vector2:
	return at if is_floor(at, 30.0) else Vector2(_nearest_cell(at)) * NAV_CELL


## The boss rises again: the whole place breaks with him.
func turn(at: Vector2) -> void:
	if _turn == null:
		_turn = preload("res://levels/arena_turn.gd").new()
		_turn.name = "Turn"
		_turn.decor = self
		add_child(_turn)
	_turn.turn(at)


func set_ambient(c: Color) -> void:
	ambient_now = Color(c, 1.0)
	_modulate.color = ambient_now


## Storm: now and then the sky flashes white (thunder follows).
func _process(delta: float) -> void:
	_flash_timer -= delta * storm
	if _flash_timer <= 0.0:
		_flash_timer = randf_range(3.0, 7.0)
		flash = 1.0
		if is_inside_tree() and not DisplayServer.get_name() == "headless":
			Sfx.play("thunder", -14.0)
	flash = maxf(flash - delta * 3.0, 0.0)
	var f: float = flash * (0.6 + 0.4 * sin(flash * 40.0))
	_modulate.color = ambient_now.lerp(Color(0.95, 0.97, 1.0), f * 0.7)
	_sky.set_shader_parameter("flash", f)


## PAINT ONCE: `art` is drawn a single time into a hidden canvas, a second one
## lays the years over it (effects/floor_paint.gdshader), two more soften it
## and work out its slopes (effects/floor_soft.gdshader), and TILES show the
## result under the arena's lights (effects/floor_detail.gdshader): each tile
## only has to look at the lights that reach it.
## (Without a screen, as in the tests, the art is simply added as it is.)
func bake(art: Node2D, area: Rect2, z: int) -> void:
	if DisplayServer.get_name() == "headless":
		art.z_index = z
		add_child(art)
		return
	var look: Dictionary = {"ash": 0.5, "cracks": 0.7, "stains": 0.4}
	look.merge(FLOOR_DETAIL.get(theme, {}), true)
	var shown: Dictionary = {"area": area.size, "rain": look.get("rain", 0.0)}
	var relief: float = look.get("relief", 4.0)
	look.erase("relief")
	look.erase("rain")
	look.merge({"origin": area.position, "area": area.size, "half_size": Vector2(cfg.half_width, 465.0), "seed": Vector2(hash(theme) % 1000, hash(theme) % 777)})
	var size := Vector2i((area.size * BAKE_SCALE).ceil())
	var paint := _canvas(size)
	paint.add_child(art)
	var canvas := _canvas(size)
	canvas.name = "BakedFloor"
	canvas.add_child(paint)
	var years := Sprite2D.new()
	years.texture = paint.get_texture()
	years.centered = false
	years.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	years.material = PaintNoise.material("res://effects/floor_paint.gdshader", look)
	canvas.add_child(years)
	# (Each canvas sits inside the next one, so they are painted in order.)
	var soft := _softened(canvas, false, relief)
	var slopes := _softened(soft, true, relief, canvas)
	add_child(slopes)
	paint.canvas_transform = Transform2D(0.0, Vector2(BAKE_SCALE, BAKE_SCALE), 0.0, -area.position * BAKE_SCALE)
	var picture := Node2D.new()
	picture.name = "FloorPicture"
	picture.position = area.position
	picture.scale = Vector2.ONE / BAKE_SCALE
	picture.z_index = z
	picture.material = LightMap.wear(PaintNoise.material("res://effects/floor_detail.gdshader", shown))
	picture.material.set_shader_parameter("slope_tex", slopes.get_texture())
	for x in range(0, size.x, FloorTile.SIZE):
		for y in range(0, size.y, FloorTile.SIZE):
			var tile := FloorTile.new()
			tile.texture = soft.get_texture()
			tile.part = Rect2(x, y, mini(FloorTile.SIZE, size.x - x), mini(FloorTile.SIZE, size.y - y))
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			tile.use_parent_material = true
			tile.light_mask = 0      # (lit by the light map)
			picture.add_child(tile)
	add_child(picture)
	# Keep the finished picture, throw the canvases away (they hold a lot of video memory).
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var kept: Texture2D = ImageTexture.create_from_image(soft.get_texture().get_image())
	for tile in picture.get_children():
		tile.texture = kept
		tile.queue_redraw()
	var lean: Image = slopes.get_texture().get_image()
	lean.convert(Image.FORMAT_RG8)
	picture.material.set_shader_parameter("slope_tex", ImageTexture.create_from_image(lean))
	slopes.queue_free()


## One square of the floor. (All in whole pixels: no seams between them.)
class FloorTile extends Node2D:
	const SIZE: int = 512
	var texture: Texture2D
	var part: Rect2

	func _draw() -> void:
		draw_texture_rect_region(texture, part, part)


## A canvas that paints what floor_soft.gdshader makes of `of`; `inside` is
## kept in it (and painted before it).
func _softened(inside: SubViewport, slopes: bool, relief: float, of: SubViewport = null) -> SubViewport:
	var canvas := _canvas(inside.size)
	canvas.add_child(inside)
	var s := Sprite2D.new()
	s.texture = (of if of != null else inside).get_texture()
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effects/floor_soft.gdshader")
	mat.set_shader_parameter("slopes", slopes)
	mat.set_shader_parameter("relief", relief)
	s.material = mat
	canvas.add_child(s)
	return canvas


func _canvas(size: Vector2i) -> SubViewport:
	var canvas := SubViewport.new()
	canvas.size = size
	canvas.transparent_bg = true
	canvas.disable_3d = true
	canvas.gui_disable_input = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE   # paint once, then never again
	return canvas


func _prop(prop_name: String, kind: String, pos: Vector2, footprint: Vector2, height: float, glow: bool) -> void:
	var p := Prop.new()
	p.name = prop_name
	p.kind = kind
	p.theme = theme
	p.position = pos
	p.footprint = footprint
	p.height = height
	p.stone = cfg.stone
	p.accent = Color(0.95, 0.62, 0.36)   # (every fire in this world is the same dying ember)
	p.glow = glow
	p.modulate = Color(0.68, 0.68, 0.7)   # (a step back: the fighters come first)
	add_child(p)


# ============================ AIR: particles and fog ============================
## Ash falls everywhere, on everything. Some places add their own.
func _add_particles() -> void:
	var windy: bool = cfg.particles == "ash_wind"
	var ash := _flakes(60, 7.0, Vector2(1, 0.45) if windy else Vector2(0.35, 1), 18.0, Vector2(50, 120) if windy else Vector2(14, 38), Vector2(1.0, 2.2), Color(0.55, 0.55, 0.55, 0.4))
	ash.tangential_accel_min = -9.0
	ash.tangential_accel_max = 9.0
	match cfg.particles:
		"embers":
			_flakes(26, 4.5, Vector2(0.15, -1), 25.0, Vector2(12, 38), Vector2(1.2, 2.2), Color(0.95, 0.5, 0.22, 0.9))
		"rain":
			var rain := _flakes(120, 0.7, Vector2(-0.25, 1), 2.0, Vector2(750, 900), Vector2(1, 1), Color(0.6, 0.63, 0.68, 0.26))
			rain.color_ramp = null
			rain.color = Color(0.6, 0.63, 0.68, 0.26)
			rain.texture = _streak_texture()
			rain.particle_flag_align_y = true
		"snow":
			_flakes(80, 6.0, Vector2(-0.3, 1), 20.0, Vector2(25, 60), Vector2(1.3, 3.2), Color(0.72, 0.73, 0.75, 0.5))
		"petals":   # scraps of burnt prayers
			var scraps := _flakes(22, 8.0, Vector2(0.6, 1), 25.0, Vector2(18, 42), Vector2(2.4, 4.6), Color(0.42, 0.38, 0.32, 0.85))
			scraps.angular_velocity_min = -120.0
			scraps.angular_velocity_max = 120.0
		"dust", "wisps", "spores":
			_flakes(34, 8.0, Vector2(0.2, -0.3), 180.0, Vector2(3, 11), Vector2(0.9, 1.7), Color(0.78, 0.76, 0.7, 0.5))


func _flakes(amount: int, life: float, way_: Vector2, spread: float, speed: Vector2, size: Vector2, color: Color) -> CPUParticles2D:
	var parts := CPUParticles2D.new()
	parts.position = Vector2(0, (cfg.top + cfg.bottom) * 0.5 - 60.0)
	parts.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	parts.emission_rect_extents = Vector2(cfg.half_width + 100.0, (cfg.bottom - cfg.top) * 0.5 + 160.0)
	parts.z_index = 20
	parts.local_coords = false
	parts.gravity = Vector2.ZERO
	parts.material = GameFeel.unshaded()
	parts.amount = amount
	parts.lifetime = life
	parts.preprocess = life
	parts.direction = way_
	parts.spread = spread
	parts.initial_velocity_min = speed.x
	parts.initial_velocity_max = speed.y
	parts.scale_amount_min = size.x
	parts.scale_amount_max = size.y
	parts.color_ramp = _ramp(Color(color, 0.0), color, Color(color, 0.0))
	add_child(parts)
	return parts


func _ramp(a: Color, b: Color, c: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([a, b, c])
	return g


func _streak_texture() -> Texture2D:
	var img := Image.create(2, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	return ImageTexture.create_from_image(img)


## Slow-drifting banks of fog.
func _add_fog(count: int, alpha: float) -> void:
	for i in count:
		var fog := Fog.new()
		fog.texture = FlickerLight.soft_texture()
		fog.scale = Vector2(randf_range(3.0, 5.0), randf_range(1.2, 1.8))
		fog.position = Vector2(randf_range(-cfg.half_width, cfg.half_width), randf_range(cfg.top, cfg.bottom))
		# (so faint that only the daylight mattered on it: put into its colour)
		fog.modulate = Color(0.72, 0.735, 0.77, alpha * CALM)
		fog.light_mask = 0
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
## Rolling fog and pale light shafts (effects/atmosphere.gdshader):
## theme -> [fog, shafts, slant]
const ATMOS := {
	"keep": [0.3, 0.3, 0.3], "ruins": [0.34, 0.45, 0.45], "cathedral": [0.32, 0.8, 0.3], "henge": [0.42, 0.0, 0.4],
	"quarry": [0.32, 0.4, 0.5], "forest": [0.44, 0.5, 0.25], "oubliette": [0.32, 0.6, 0.05], "yard": [0.3, 0.0, 0.4],
	"shrine": [0.34, 0.25, 0.4], "crypt": [0.36, 0.45, 0.2], "glacier": [0.38, 0.4, 0.5], "belfry": [0.32, 0.6, 0.3],
	"peak": [0.4, 0.3, 0.1], "eclipse": [0.36, 0.5, 0.0],
}

## What the years did to each floor (effects/floor_paint.gdshader).
const FLOOR_DETAIL := {
	"keep": {"ash": 0.5, "stains": 0.5, "stain_color": Color(0.1, 0.085, 0.08)},
	"ruins": {"ash": 0.62, "cracks": 1.0},
	"cathedral": {"ash": 0.42, "cracks": 0.6, "wet": 0.33},
	"henge": {"ash": 0.4, "ground": 1.0, "cracks": 0.3, "wet": 0.4, "rain": 1.0},
	"quarry": {"ash": 0.66, "ground": 1.0, "cracks": 0.6},
	"forest": {"ash": 0.52, "ground": 1.0, "cracks": 0.25, "wet": 0.3},
	"oubliette": {"ash": 0.36, "wet": 0.38, "stains": 0.7, "stain_color": Color(0.09, 0.075, 0.065)},
	"yard": {"ash": 0.5},
	"shrine": {"ash": 0.42, "cracks": 0.0, "stains": 0.95, "stain_color": Color(0.12, 0.064, 0.055), "relief": 3.0},
	"crypt": {"ash": 0.46, "wet": 0.28, "stains": 0.5},
	"glacier": {"ash": 0.5, "ash_color": Color(0.52, 0.525, 0.535), "ice": 1.0, "cracks": 0.0, "crack_size": 620.0, "relief": 2.6},
	"belfry": {"ash": 0.56, "cracks": 0.9},
	"peak": {"ash": 0.66, "ground": 0.7, "cracks": 1.0, "stains": 0.6},
	"eclipse": {"ash": 0.5, "cracks": 0.7, "stains": 0.5},
}

## What the arena sounds like under the fight (effects/sfx.gd, play_ambience).
const AMBIENCE := {
	"keep": ["amb_fire", -13.0], "ruins": ["amb_wind", -15.0], "cathedral": ["amb_cave", -15.0],
	"henge": ["amb_rain", -19.0], "quarry": ["amb_wind", -16.0], "forest": ["amb_forest", -13.0],
	"oubliette": ["amb_cave", -13.0], "yard": ["amb_wind", -16.0], "shrine": ["amb_forest", -16.0],
	"crypt": ["amb_cave", -13.0], "glacier": ["amb_wind", -12.0], "belfry": ["amb_wind", -14.0],
	"peak": ["amb_wind", -11.0], "eclipse": ["amb_cave", -11.0],
}


func _exit_tree() -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("stop_ambience"):
		sfx.stop_ambience(0.4)


## How much of the fog and the light shafts is left: they must not hide the fight.
const CALM: float = 0.55

func _add_atmosphere() -> void:
	var a: Array = ATMOS.get(theme, [0.1, 0.0, Color.WHITE, 0.4])
	var w: float = cfg.half_width
	var rect := ColorRect.new()
	rect.name = "Atmosphere"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2(-w - 700, cfg.top - 700)
	rect.size = Vector2(w * 2 + 1400, cfg.bottom - cfg.top + 1200)
	rect.z_index = 60
	rect.material = PaintNoise.material("res://effects/atmosphere.gdshader", {
		"fog_color": Color(0.43, 0.43, 0.44), "fog_amount": a[0] * CALM, "ray_amount": a[1] * CALM, "ray_angle": a[2],
		"origin": rect.position, "world_size": rect.size, "half_size": Vector2(w, 465.0), "top": cfg.top,
	})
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
	mat.set_shader_parameter("tint", (cfg.tint as Color).lerp(Color.WHITE, 0.5))
	GameFeel.screen_material = mat   # big blows make the screen pulse (GameFeel.screen_pulse)
	rect.material = mat
	layer.add_child(rect)
	add_child(layer)
	GameFeel.add_glow(self)
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null:
		settings.graphics_changed.connect(_fit_graphics)
		_fit_graphics.call_deferred(settings.level)


## Lower graphics levels (effects/settings.gd) leave out what is only air.
func _fit_graphics(level: int) -> void:
	if not is_inside_tree():
		return
	get_node("Atmosphere").visible = level > 1
	for light in get_tree().get_nodes_in_group("shadow_lights"):
		light.shadow_enabled = level > 0
		light.shadow_filter = Light2D.SHADOW_FILTER_PCF13 if level > 1 else Light2D.SHADOW_FILTER_PCF5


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
		if not is_floor(at, 75.0) or not is_floor(at + Vector2(46, 22), 40.0):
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
