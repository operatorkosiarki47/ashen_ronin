extends Resource
## THE PAINTED BODY of a fighter: baked pictures (colour + normal map) for every
## part, made by tools/bake_figures.sh from tools/figures/<who>.gd and kept in
## art/<who>.res. `wear()` dresses the plain nodes of his .tscn in them:
##   - a node with the same name keeps its place in the code (only its picture changes)
##   - missing parts are added, old drawings that are not in the skin are removed
## Mechanics (hit areas, pivots, timing) stay in the .tscn.

const DIR := "res://art/"

## Each: {parent, name, polygon, uv, color: Texture2D, normal: Texture2D, at: Vector2, order}
@export var parts: Array = []
## Old drawings the code still needs, as "Visual/Name": left as they are.
@export var keep: PackedStringArray = []


static func wear(body: Node, who: String) -> bool:
	var path: String = DIR + who + ".res"
	if not ResourceLoader.exists(path):
		return false
	(load(path) as Resource)._dress(body)
	return true


func _dress(body: Node) -> void:
	var places: Dictionary = {}   # parent path -> [names, in drawing order]
	for p in parts:
		if not places.has(p.parent):
			places[p.parent] = []
		places[p.parent].append(p.name)
	for where in places:
		var parent: Node = body.get_node_or_null(where)
		if parent == null:
			continue
		for child in parent.get_children():
			if (child is Polygon2D or child is Line2D) and not child.name in places[where] and not (where + "/" + child.name) in keep:
				parent.remove_child(child)
				child.free()
	for p in parts:
		var parent: Node = body.get_node_or_null(p.parent)
		if parent == null:
			continue
		var node: Node = parent.get_node_or_null(NodePath(p.name))
		if node is Line2D and not (p.parent + "/" + p.name) in keep:   # the old drawing of the same thing
			parent.remove_child(node)
			node.free()
			node = null
		if node != null and not node is Polygon2D:   # a group (Hat, Bell...): the picture goes inside
			node = null
		if node == null:
			node = Polygon2D.new()
			node.name = p.name
			parent.add_child(node)
		parent.move_child(node, -1)
		if (p.parent as String).begins_with("Visual/"):   # the whole group comes forward too
			parent.get_parent().move_child(parent, -1)
		for old in node.get_children():
			if (old is Polygon2D or old is Line2D) and not (p.parent + "/" + p.name + "/" + old.name) in keep and not places.has(p.parent + "/" + p.name):
				node.remove_child(old)
				old.free()
		node.position = p.at
		if (p.parent as String).begins_with("Visual/") and parent is Node2D:   # (a group: given in the figure's own units)
			parent.rotation = 0.0
			node.position -= parent.position
		node.rotation = 0.0
		node.scale = Vector2.ONE
		node.offset = Vector2.ZERO
		node.color = Color.WHITE
		node.polygon = p.polygon
		node.uv = p.uv
		node.texture = _picture(p)
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.material = _lit()
		node.light_mask = 0      # (lit by the light map)



static var _light_mat: ShaderMaterial = null

static func _lit() -> ShaderMaterial:
	if _light_mat == null:
		_light_mat = ShaderMaterial.new()
		_light_mat.shader = load("res://effects/figure_lit.gdshader")
		LightMap.wear(_light_mat)
	return _light_mat


func _picture(p: Dictionary) -> Texture2D:
	if p.normal == null:
		return p.color
	if not p.has("both"):
		var both := CanvasTexture.new()
		both.diffuse_texture = p.color
		both.normal_texture = p.normal
		both.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		p["both"] = both
	return p.both
