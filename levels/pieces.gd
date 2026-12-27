extends RefCounted
## THE SCULPTED SET PIECES (piers, saints, cages, dead trees, wall bays...):
## painted by tools/figures/props_*.gd, kept in art/props_*.res, each a colour
## picture and a normal map, so torches model them. (0, 0) = the middle of the foot.

## Which file holds what (only what an arena needs is loaded).
const HOMES := {
	"props_walls": ["Bay", "Parapet"],
	"props_walls2": ["Gate", "Rose", "ShrineGate", "Rock", "Ice"],
	"props_saints": ["Saint", "Mourner", "Frozen", "Shards"],
	"props_iron": ["Brazier", "Candle", "Cage", "Bell", "Chain", "Barrel"],
	"props_wood": ["Tree", "Post", "Crow", "Roots", "Papers"],
	"props_stone": [""],
}

static var _all: Dictionary = {}      # name -> [part, texture]
static var _read: Dictionary = {}     # files already opened
static var _place: String = ""
static var _lit: ShaderMaterial = null


## A new arena: let go of the last one's pictures.
static func enter(theme: String) -> void:
	if theme != _place:
		_place = theme
		_all.clear()
		_read.clear()


static func has(called: String) -> bool:
	if _all.has(called):
		return true
	for file in HOMES:
		for start in HOMES[file]:
			if called.begins_with(start):
				if not _read.has(file):
					_read[file] = true
					var path: String = "res://art/%s.res" % file
					if ResourceLoader.exists(path):
						for p in (load(path) as Resource).parts:
							_all[p.name] = [p, null]
				return _all.has(called)
	return false


## A picture of the piece (an empty node in tests, where nobody looks).
static func make(called: String, at: Vector2 = Vector2.ZERO, scale: Vector2 = Vector2.ONE, shade: Color = Color.WHITE) -> Polygon2D:
	var node := Polygon2D.new()
	node.name = called
	node.position = at
	node.scale = scale
	node.color = shade
	if DisplayServer.get_name() == "headless" or not has(called):
		return node
	if _lit == null:
		_lit = ShaderMaterial.new()
		_lit.shader = load("res://effects/figure_lit.gdshader")
		_lit.set_shader_parameter("lift", 1.2)
		LightMap.wear(_lit)
	var got: Array = _all[called]
	if got[1] == null:
		var both := CanvasTexture.new()
		both.diffuse_texture = got[0].color
		both.normal_texture = got[0].normal
		both.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		got[1] = both
	node.polygon = got[0].polygon
	node.uv = got[0].uv
	node.texture = got[1]
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.material = _lit
	node.light_mask = 0      # (lit by the light map)
	return node
