class_name WeaponLook
## Makes weapons and projectiles READABLE in the dark arenas:
##   - they ignore the darkness (drawn "unshaded": always full brightness)
##   - every part gets a thin pale outline, so its shape stands off the floor
## Bosses also use outline_cue() to flash the outline at the exact moment
## to deflect (see BossBase._update_weapon_cue).

## Calm: a quiet grey thread around the shape. (The cue makes it wide and bright.)
const OUTLINE_COLOR := Color(0.74, 0.73, 0.71, 0.35)
const OUTLINE_WIDTH: float = 1.2


## Outline and un-darken every drawn part under `root` (hit areas excluded).
## Returns the outlines, so their color can be changed later.
static func make_vivid(root: CanvasItem, width: float = OUTLINE_WIDTH, color: Color = OUTLINE_COLOR) -> Array[Line2D]:
	root.material = GameFeel.unshaded()
	var outlines: Array[Line2D] = []
	if width <= 0.0:
		_walk(root, 0.0, color, outlines)
		return outlines
	_walk(root, width, color, outlines)
	return outlines


static func _walk(node: Node, width: float, color: Color, outlines: Array[Line2D]) -> void:
	for child in node.get_children():
		if child is Area2D or child is CollisionShape2D:
			continue   # hit areas draw their own trails
		if child is CanvasItem:
			child.use_parent_material = true
		if width > 0.0 and child is Polygon2D and child.polygon.size() >= 3 and child.name != "Outline":
			outlines.append(outline(child, width, color))
		_walk(child, width, color, outlines)


## A closed pale line around a polygon.
static func outline(poly: Polygon2D, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.name = "Outline"
	var pts := PackedVector2Array()
	for p in poly.polygon:
		pts.append(p + poly.offset)
	line.points = pts
	line.closed = true
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.use_parent_material = true
	poly.add_child(line)
	return line
