extends TextureRect
## A FOE'S LIKENESS, for his niche and his page: his real figure from the
## fight, painted once into a picture shared by both. Only the drawing is taken
## from his scene (enemies/<boss>.tscn): the body ("Visual") and what he carries
## ("AimPivot"), dressed in his painted skin (effects/figure_skin.gd,
## art/<boss>.res) if he has one. None of his scripts or hitboxes run.

const Kit = preload("res://ui/menu_kit.gd")
const Gallery = preload("res://ui/menu_gallery.gd")

## arena key -> [scene, how his weapon is held (radians), nudged by]
const LOOKS: Dictionary = {
	"warden": ["iron_warden", -0.5, Vector2(-8, 0)],
	"jailer": ["jailer", 0.6, Vector2(0, 0)],
	"rhino": ["rhino", 0.0, Vector2(-6, 0)],
	"archer": ["archer", -0.12, Vector2(-6, 0)],
	"duelist": ["duelist", 0.6, Vector2(-8, 0)],
	"monk": ["blood_monk", 0.3, Vector2(-2, 0)],
	"widow": ["frost_widow", -1.15, Vector2(-4, 0)],
	"shaman": ["shaman", -1.2, Vector2(-6, 0)],
	"reaper": ["grave_reaper", -1.15, Vector2(-4, 0)],
	"fox": ["fox", 0.6, Vector2(0, 0)],
	"toller": ["bell_toller", 0.5, Vector2(0, 0)],
	"ronin": ["ronin", 0.7, Vector2(-4, 0)],
	"black_sun": ["black_sun", -1.05, Vector2(-4, 0)],
}
const PIC := Vector2(560, 760)
const TALL: float = 560.0      # how high a figure stands in the picture

var key: String = ""
var _t: float = randf() * 6.0
var _in: float = 1.0


static func key_of(arena: String) -> String:
	return arena.get_file().get_basename().trim_suffix("_arena")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = Kit.figure_material({"rim_color": Color(0.74, 0.7, 0.63), "light_dir": Vector2(-0.5, -0.86), "rim": 1.2, "rim_width": 6.0, "back_rim": 0.25, "shade": 0.55, "grain": 0.4, "mute": 0.45, "gain": 1.35, "ragged": 1.0})


## `gallery`: the node that keeps the pictures (each foe is painted once).
func show_boss(arena: String, gallery: Node) -> void:
	key = key_of(arena)
	_in = 0.0
	var ready_made: Texture2D = Gallery.find("foe_" + key)
	if ready_made != null:
		texture = ready_made
		return
	if DisplayServer.get_name() == "headless":
		return
	var pictures: Dictionary = gallery.get_meta("pictures", {})
	if not pictures.has(key):
		var p: Dictionary = Kit.picture(gallery, PIC, func(_ci): pass)
		p.art.add_child(_build(LOOKS.get(key, LOOKS["warden"])))
		pictures[key] = p.texture
		Gallery.painted["foe_" + key] = p.canvas
		gallery.set_meta("pictures", pictures)
	texture = pictures[key]


func look(option: String, value: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(option, value)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_in = minf(_in + delta * 2.2, 1.0)
	self_modulate.a = 1.0 - pow(1.0 - _in, 2.0)
	pivot_offset = Vector2(size.x * 0.5, size.y)
	scale = Vector2(1.0, 1.0 + sin(_t * 1.3) * 0.006)   # he breathes, barely


## Take the drawing out of his scene and leave the rest.
func _build(his: Array) -> Node2D:
	var out := Node2D.new()
	var scene: PackedScene = load("res://enemies/%s.tscn" % his[0])
	if scene == null:
		return out
	var boss: Node = scene.instantiate()
	(load("res://effects/figure_skin.gd") as GDScript).wear(boss, his[0])
	var visual: Node2D = boss.get_node_or_null("Visual")
	var arm: Node2D = boss.get_node_or_null("AimPivot")
	var body := Node2D.new()
	out.add_child(body)
	if visual != null:
		body.transform = visual.transform
		for c in visual.get_children():
			if c.name != "IceShell":   # (her armour of ice: only in the fight)
				_take(c, body)
	if arm != null:
		arm.rotation = his[1]
		_take(arm, out)
	boss.free()
	var box: Rect2 = _bounds(body)
	if box.size.y < 1.0:
		box = Rect2(-30, -90, 60, 90)
	var k: float = minf(TALL / box.size.y, PIC.x * 0.8 / box.size.x)
	out.scale = Vector2(k, k)
	out.position = Vector2(PIC.x * 0.5, PIC.y - 26.0) + (Vector2(-box.get_center().x, -box.end.y) + his[2]) * k
	return out


func _take(node: Node, into: Node) -> void:
	node.get_parent().remove_child(node)
	_strip(node)
	into.add_child(node)


func _strip(node: Node) -> void:
	node.owner = null
	node.set_script(null)
	for g in node.get_groups():
		node.remove_from_group(g)
	for c in node.get_children():
		if not c is CanvasItem or c is CollisionObject2D or c is CollisionShape2D or c is CPUParticles2D or c is Light2D:
			node.remove_child(c)
			c.free()
		else:
			_strip(c)


func _bounds(node: Node) -> Rect2:
	var box := Rect2()
	var first := true
	for c in node.get_children():
		var r := Rect2()
		if c is Polygon2D and c.visible and not c.polygon.is_empty():
			r = Rect2(c.transform * (c.polygon[0] as Vector2), Vector2.ZERO)
			for p in c.polygon:
				r = r.expand(c.transform * (p as Vector2))
		elif c is Node2D and c.visible and c.get_child_count() > 0:
			r = c.transform * _bounds(c)
		if r.size == Vector2.ZERO:
			continue
		box = r if first else box.merge(r)
		first = false
	return box
