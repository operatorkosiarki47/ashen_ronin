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

const Layouts = preload("res://levels/arena_layouts.gd")   # the shape of each arena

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
		"ambient": Color(0.62, 0.52, 0.48), "tint": Color(1.0, 0.86, 0.74),
		"floor": Color(0.2, 0.17, 0.16), "stone": Color(0.3, 0.27, 0.26), "accent": Color(1.0, 0.45, 0.12),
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
		"half_width": 760.0, "top": -450.0, "bottom": 480.0,
		"ambient": Color(0.5, 0.48, 0.62), "tint": Color(0.92, 0.88, 1.0),
		"floor": Color(0.12, 0.11, 0.13), "stone": Color(0.36, 0.34, 0.38), "accent": Color(1.0, 0.75, 0.4),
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
			["Grave", "statue", Vector2(-430, -335), Vector2(60, 26), 150.0, false],
			["Grave2", "statue", Vector2(430, -335), Vector2(60, 26), 150.0, false],
			["Rock", "boulder", Vector2(-560, 260), Vector2(130, 44), 80.0, false],
			["Rock2", "boulder", Vector2(580, 220), Vector2(120, 40), 70.0, false],
			["Brazier", "candelabra", Vector2(-230, -400), Vector2(30, 14), 90.0, true],
			["Brazier2", "candelabra", Vector2(230, -400), Vector2(30, 14), 90.0, true],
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
			["Pillar", "pillar", Vector2(-350, -300), Vector2(46, 20), 150.0, false],
			["Pillar2", "pillar", Vector2(350, -300), Vector2(46, 20), 150.0, false],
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
			["Grave", "gravestone", Vector2(-695, -330), Vector2(40, 14), 52.0, false],
			["Grave2", "gravestone", Vector2(-695, 80), Vector2(40, 14), 48.0, false],
			["Grave3", "gravestone", Vector2(695, -330), Vector2(40, 14), 56.0, false],
			["Grave4", "gravestone", Vector2(695, 80), Vector2(40, 14), 44.0, false],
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
var _modulate: CanvasModulate
var outline: PackedVector2Array    # the floor's shape
var pits: Array = []               # [style, points] each
var walls: Array = []              # back walls: {mid, half, slope, height, flat}
var _map := AStarGrid2D.new()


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
	add_to_group("arena_decor")
	outline = Layouts.outline_of(theme, w, top, bottom)
	pits = Layouts.pits_of(theme)
	walls = _find_walls()
	# The floor.
	var ground := FloorArt.new()
	ground.decor = self
	bake(ground, Rect2(-w - 60, top - 60, w * 2 + 120, bottom - top + 120), -10)
	# Walls: solid all around, following the outline.
	_solid_edge()
	var outside := OutsideArt.new()
	outside.decor = self
	outside.z_index = -9
	add_child(outside)
	if edge() == "water":
		for piece in outside_pieces():
			_liquid(piece, Layouts.PITS[Layouts.LAYOUTS[theme].water])
	for k in walls.size():
		if edge() == "void" or (edge() == "water" and not walls[k].flat):
			continue
		var back := BackWallArt.new()
		back.decor = self
		back.wall = walls[k]
		back.index = k
		back.transform = Transform2D(Vector2(1, walls[k].slope), Vector2(0, 1), walls[k].mid)   # leans along slanted walls
		back.z_index = -5
		add_child(back)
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
	# Lights on the back walls.
	for wall in walls:
		if not wall.flat or wall.height < WALL_HEIGHT:
			continue
		if theme in TORCH_THEMES:
			for x in torch_spots(wall.half):
				var torch := FlickerLight.make(cfg.accent, 300.0, 1.0)
				torch.position = wall.mid + Vector2(x, -70)
				add_child(torch)
		elif theme == "cathedral":   # moonlight through the windows
			var moon := FlickerLight.make(Color(0.65, 0.7, 1.0), 420.0, 0.9, false)
			moon.position = wall.mid + Vector2(0, 120)
			add_child(moon)
		elif theme == "shrine":   # red paper lanterns
			for x in [-wall.half * 0.75, wall.half * 0.75]:
				var lamp := FlickerLight.make(Color(1.0, 0.35, 0.25), 320.0, 1.0)
				lamp.position = wall.mid + Vector2(x, -130)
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
		if light is PointLight2D and not light.has_meta("no_shadow"):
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
	_map_floor()
	set_process(theme == "henge")


# ============================ THE SHAPE OF THE PLACE ============================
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
	art.decor = self
	art.style = style
	art.points = pts
	art.z_index = -9
	add_child(art)
	if look[2] != "":
		for piece in Geometry2D.intersect_polygons(pts, _moved(pts, look[1])):
			_liquid(piece, look)
	if look[2] == "lava":   # it lights the place
		var box := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			box = box.expand(p)
		var glow := FlickerLight.make(look[4], maxf(box.size.x, box.size.y) + 190.0, 0.95)
		glow.position = box.get_center()
		glow.set_meta("no_shadow", true)
		add_child(glow)


static func _moved(pts: PackedVector2Array, down: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2(0, down)) * pts


func _liquid(piece: PackedVector2Array, look: Array) -> void:
	var pool := Polygon2D.new()
	pool.name = "Liquid"
	pool.polygon = piece
	pool.z_index = -8
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effects/liquid.gdshader")
	mat.set_shader_parameter("deep", look[3])
	mat.set_shader_parameter("bright", look[4])
	mat.set_shader_parameter("lava", look[2] == "lava")
	pool.material = mat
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
	rect.position = Vector2(-w - 700, cfg.top - 700)
	rect.size = Vector2(w * 2 + 1400, cfg.bottom - cfg.top + 1200)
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
		var dais: Array = Layouts.LAYOUTS.get(decor.theme, {}).get("dais", [])
		if not dais.is_empty():
			_dais(dais[0], dais[1], c.stone)
		# A darker band along the edges: the arena fades into gloom.
		for i in 6:
			for ring in Geometry2D.offset_polygon(decor.outline, -6.0 - i * 12.0):
				ring.append(ring[0])
				draw_polyline(ring, Color(0, 0, 0, 0.34 * (1.0 - i / 6.0)), 12.5)

	## Two low steps up to a worn round platform (you walk right over it).
	func _dais(at: Vector2, r: Vector2, stone: Color) -> void:
		for step in 2:
			var size: Vector2 = r - Vector2(26, 15) * step
			var y: float = -7.0 * step
			draw_colored_polygon(Prop._ellipse(at + Vector2(0, y + 9), size, 48), stone.darkened(0.72))
			draw_colored_polygon(Prop._ellipse(at + Vector2(0, y), size, 48), stone.darkened(0.34 - 0.1 * step))
			var rim := Prop._ellipse(at + Vector2(0, y), size, 48)
			rim.append(rim[0])
			draw_polyline(rim, Color(stone.lightened(0.1), 0.45), 2.0)
		var inner: Vector2 = r - Vector2(26, 15)
		var middle := at + Vector2(0, -7)
		for k in 16:   # its stones fan out from the middle
			var way := Vector2(cos(TAU * k / 16.0), sin(TAU * k / 16.0))
			draw_line(middle + way * inner * 0.45, middle + way * inner * 0.98, stone.darkened(0.62), 2.0)
		for part in [0.45, 0.72]:
			var ring := Prop._ellipse(middle, inner * part, 48)
			ring.append(ring[0])
			draw_polyline(ring, stone.darkened(0.62), 2.0)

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
## One stretch of wall along the outline (the middle one is the grand one).
class BackWallArt extends Node2D:
	var decor: ArenaDecor
	var wall: Dictionary
	var index: int = 0
	var rng := RandomNumberGenerator.new()

	func _draw() -> void:
		var c: Dictionary = decor.cfg
		var w: float = wall.half
		var stone: Color = c.stone
		rng.seed = hash(decor.theme) + 7 + index
		var h: float = wall.height
		match decor.theme:
			"henge", "quarry", "glacier":
				_cliff(w, h, stone)
			"forest":
				_tree_line(w, h)
			_:
				_masonry(w, h, stone)
		if h < WALL_HEIGHT or not wall.flat:
			return
		if absf(wall.mid.x) > 120.0 or w < 160.0:   # a side wall: something small
			_side_wall(w, h)
			_torches(w)
			return
		match decor.theme:
			"keep":
				_portcullis(Vector2(0, 0), 130.0, 150.0)
				for x in [-w * 0.4, w * 0.4]:
					_banner(Vector2(x, -h + 30), Color(0.42, 0.06, 0.06))
				for x in [-w * 0.88, w * 0.88]:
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
				for x in [-w * 0.8, -w * 0.4, 0.0, w * 0.4, w * 0.8]:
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
		_torches(w)

	func _side_wall(w: float, h: float) -> void:
		match decor.theme:
			"keep":
				if w > 100.0:
					_banner(Vector2(-w * 0.55, -h + 30), Color(0.42, 0.06, 0.06))
					_banner(Vector2(w * 0.55, -h + 30), Color(0.42, 0.06, 0.06))
			"oubliette":
				_cell(Vector2(-w * 0.55, 0), 100.0, 125.0)
				_cell(Vector2(w * 0.55, 0), 100.0, 125.0)
			"cathedral":
				for x in [-w * 0.5, w * 0.5]:
					_window(Vector2(x, -h * 0.55), 70.0, 120.0)
			"crypt":
				if w > 70.0:
					_ossuary(Vector2(-w * 0.55, -20), 70.0, 110.0)
					_ossuary(Vector2(w * 0.55, -20), 70.0, 110.0)
			"ruins":
				_breach(Vector2(w * 0.4, -h + 20), rng.randf_range(80, 140))

	## The torches themselves (their lights are added by the arena).
	func _torches(w: float) -> void:
		if decor.theme in TORCH_THEMES:
			for x in ArenaDecor.torch_spots(w):
				draw_rect(Rect2(x - 4, -76, 8, 22), Color(0.2, 0.15, 0.1))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 8, -76), Vector2(x, -100), Vector2(x + 8, -76)]), Color(1.0, 0.7, 0.3))

	func _masonry(w: float, h: float, stone: Color) -> void:
		draw_rect(Rect2(-w, -h, w * 2, h), stone.darkened(0.25))
		var y: float = -h
		var row: int = 0
		while y < 0:
			var x: float = -w - (24.0 if row % 2 else 0.0)
			while x < w:
				var s: float = rng.randf_range(-0.06, 0.08)
				var left: float = maxf(x + 1.5, -w)
				var tall: float = minf(21.0, -y - 1.5)
				if minf(x + 46.5, w) - left < 2.0 or tall < 2.0:
					x += 48.0
					continue
				draw_rect(Rect2(left, y + 1.5, minf(x + 46.5, w) - left, tall), stone.lightened(s) if s > 0 else stone.darkened(-s))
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


# ============================ PAST THE EDGE ============================
## What's around the floor: the tops of thick walls, or a sheer drop.
class OutsideArt extends Node2D:
	var decor: ArenaDecor
	var rng := RandomNumberGenerator.new()

	func _draw() -> void:
		var stone: Color = decor.cfg.stone
		match decor.theme:
			"forest": stone = Color(0.13, 0.15, 0.12)
			"glacier": stone = Color(0.72, 0.8, 0.92)
		rng.seed = hash(decor.theme) + 3
		var kind: String = decor.edge()
		var dark: Color = stone.darkened(0.88) if kind == "solid" else (decor.cfg.accent as Color).darkened(0.9)
		for piece in decor.outside_pieces():
			draw_colored_polygon(piece, dark)
		if kind == "solid":
			# The wall's top: two bands, falling off into the dark.
			for band in [[70.0, 0.76], [34.0, 0.56]]:
				for piece in decor.outside_pieces(band[0]):
					draw_colored_polygon(piece, stone.darkened(band[1]))
			_joints(stone)
		else:
			if kind == "void":
				_far_peaks()
			# The side of the platform, seen below its front edge.
			var deep: float = 240.0 if kind == "void" else 26.0
			for k in range(12, 0, -1):
				var p: float = k / 12.0
				for piece in Geometry2D.clip_polygons(ArenaDecor._moved(decor.outline, deep * p), decor.outline):
					if not Geometry2D.is_polygon_clockwise(piece):
						draw_colored_polygon(piece, stone.darkened(0.35).lerp(dark, p if kind == "void" else p * 0.5))
		# The lip of the floor catches the light.
		var lip: PackedVector2Array = decor.outline.duplicate()
		lip.append(lip[0])
		draw_polyline(lip, stone.lightened(0.08), 5.0, true)
		if decor.theme == "forest":
			_undergrowth()

	## Brambles along the edge of the clearing: here the wood gets too thick.
	func _undergrowth() -> void:
		var n: int = decor.outline.size()
		for k in n:
			var a: Vector2 = decor.outline[k]
			var b: Vector2 = decor.outline[(k + 1) % n]
			var along: Vector2 = (b - a).normalized()
			var out := Vector2(along.y, -along.x)
			var t: float = 0.0
			while t < a.distance_to(b):
				var at: Vector2 = a + along * t + out * rng.randf_range(8.0, 34.0)
				var r: float = rng.randf_range(16.0, 30.0)
				var green := Color(0.15, 0.21, 0.13).lightened(rng.randf_range(0.0, 0.12))
				draw_colored_polygon(Prop._ellipse(at, Vector2(r, r * 0.7), 12), green.darkened(0.35))
				draw_colored_polygon(Prop._ellipse(at - Vector2(r * 0.15, r * 0.2), Vector2(r, r * 0.65) * 0.7, 10), green)
				for s in 3:
					draw_line(at, at + Vector2(rng.randf_range(-r, r) * 1.1, -r * rng.randf_range(0.8, 1.5)), green.lightened(0.1), 2.0)
				t += rng.randf_range(14.0, 26.0)

	## Lines between the big blocks along the wall's top.
	func _joints(stone: Color) -> void:
		var n: int = decor.outline.size()
		for k in n:
			var a: Vector2 = decor.outline[k]
			var b: Vector2 = decor.outline[(k + 1) % n]
			var along: Vector2 = (b - a).normalized()
			var out := Vector2(along.y, -along.x)
			var t: float = rng.randf_range(24.0, 50.0)
			while t < a.distance_to(b) - 16.0:
				draw_line(a + along * t + out * 3.0, a + along * t + out * 33.0, stone.darkened(0.75), 2.0)
				t += rng.randf_range(42.0, 74.0)

	## Black mountains far below the summit, behind each other in the haze.
	func _far_peaks() -> void:
		var w: float = decor.cfg.half_width + 1100.0
		var haze: Color = decor.cfg.accent
		for layer in 3:
			var base: float = decor.cfg.top - 60.0 + layer * 90.0
			var x: float = -w
			while x < w:
				var half: float = rng.randf_range(120.0, 260.0)
				var tall: float = rng.randf_range(110.0, 260.0)
				var peak := PackedVector2Array([Vector2(x - half, base + 140.0), Vector2(x - half * 0.2, base - tall * 0.7), Vector2(x, base - tall), Vector2(x + half * 0.3, base - tall * 0.6), Vector2(x + half, base + 140.0)])
				for piece in Geometry2D.clip_polygons(peak, decor.outline):   # (never over the floor)
					draw_colored_polygon(piece, haze.darkened(0.6 + layer * 0.1))
				x += half * 1.1


## A hole in the floor: we see its far side going down, and what's in it.
class PitArt extends Node2D:
	var decor: ArenaDecor
	var style: String = "chasm"
	var points: PackedVector2Array

	func _draw() -> void:
		var look: Array = Layouts.PITS[style]
		var side: Color = look[0]
		for piece in Geometry2D.offset_polygon(points, 9.0):   # the broken rim
			draw_colored_polygon(piece, side.darkened(0.15))
		draw_colored_polygon(points, side.lightened(0.12))
		for k in range(1, 9):
			for piece in Geometry2D.intersect_polygons(points, ArenaDecor._moved(points, look[1] * k / 8.0)):
				draw_colored_polygon(piece, side.lerp(look[3], k / 8.0))
		var rim: PackedVector2Array = points.duplicate()
		rim.append(rim[0])
		draw_polyline(rim, side.lightened(0.28), 3.0, true)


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
