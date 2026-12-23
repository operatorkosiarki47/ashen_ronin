extends Control
## A WEAPON'S MASTERY TREE in the Armory: a dead tree with three branches. What
## you learned glows like embers in the wood. (Rules: player/skill_tree.gd.)
## Walk over a knot to read it, press it to learn it. Forgetting is free.

signal changed

const Tree_ = preload("res://player/skill_tree.gd")
const Weapons = preload("res://player/weapons.gd")
const Kit = preload("res://ui/menu_kit.gd")
const Gothic = preload("res://ui/gothic.gd")

const COLUMNS: Array = [200.0, 600.0, 1000.0]
const PLACES: Array = [Vector2(0, 446), Vector2(-96, 304), Vector2(96, 304), Vector2(0, 158)]
const FOOT := Vector2(600, 584)
const SIZE: Array = [38.0, 34.0, 34.0, 48.0]
const EMBER := Color(0.95, 0.5, 0.2)

var weapon: String = "katana"
var _knots: Array = []           # [button, branch, place]
var _head: Label
var _points: Label
var _names: Array = []
var _title: Label
var _text: Label
var _forget: Button
var _t: float = 0.0


func _ready() -> void:
	name = "SkillTree"
	size = Vector2(1200, 780)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head = Kit.label("", 44, Kit.PAPER)
	_head.add_theme_font_override("font", Gothic.font(2))
	_head.position = Vector2(0, -8)
	add_child(_head)
	_points = Kit.label("", 25, Kit.GOLD)
	_points.name = "Points"
	_points.position = Vector2(600, 6)
	_points.size = Vector2(600, 34)
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_points)
	for b in 3:
		var n := Kit.label("", 26, Kit.GOLD)
		n.add_theme_font_override("font", Gothic.font(3))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.position = Vector2(COLUMNS[b] - 180, 62)
		n.size = Vector2(360, 34)
		add_child(n)
		_names.append(n)
		for k in 4:
			_add_knot(b, k)
	_title = Kit.label("", 30, Kit.PAPER)
	_title.name = "SkillName"
	_title.position = Vector2(0, 604)
	add_child(_title)
	_text = Kit.label("", 24, Color(0.82, 0.795, 0.75), true)
	_text.name = "SkillText"
	_text.position = Vector2(0, 644)
	_text.size = Vector2(1180, 64)
	_text.custom_minimum_size = Vector2(1180, 0)
	add_child(_text)
	_forget = Button.new()
	_forget.name = "ForgetButton"
	_forget.text = "Take all points back"
	_forget.position = Vector2(880, 716)
	_forget.custom_minimum_size = Vector2(300, 60)
	_forget.pressed.connect(func():
		_progress().forget_skills(weapon)
		Kit.play(self, "crumble" if _has_sound("crumble") else "ui_back", -6.0)
		refresh()
		changed.emit())
	_forget.focus_entered.connect(func():
		_title.text = "Take all points back"
		_text.text = "Free, as often as you like. Then grow the tree another way.")
	add_child(_forget)
	Kit.dress(_forget, 23)


func _has_sound(called: String) -> bool:
	var sfx: Node = get_node_or_null("/root/Sfx")
	return sfx != null and sfx.sounds.has(called)


func _progress() -> Node:
	return get_tree().root.get_node("Progress")


func _add_knot(b: int, k: int) -> void:
	var r: float = SIZE[k]
	var knot := Button.new()
	knot.name = "Knot_%d_%d" % [b, k]
	knot.position = Vector2(COLUMNS[b], 0) + PLACES[k] - Vector2(r, r)
	knot.size = Vector2(r, r) * 2.0
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		knot.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	knot.draw.connect(_draw_knot.bind(knot, b, k))
	knot.mouse_entered.connect(knot.grab_focus)
	knot.focus_entered.connect(func():
		Kit.play(knot, "ui_move", -12.0)
		_describe(b, k)
		_redraw())
	knot.focus_exited.connect(_redraw)
	knot.pressed.connect(_press.bind(b, k))
	add_child(knot)
	_knots.append([knot, b, k])
	var l := Kit.label("", 20, Kit.ASH, true)
	l.name = "Label_%d_%d" % [b, k]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(COLUMNS[b] + PLACES[k].x - 92, PLACES[k].y + r + 5)
	l.size = Vector2(184, 26)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.034))
	add_child(l)


func open(id: String) -> void:
	weapon = id
	refresh()
	_title.text = ""
	_text.text = "Every level of mastery gives one point. The great knots at the top cost two, and need one of the two below them."


## Put the cursor on something you can learn now (or the first knot).
func take_focus() -> void:
	for x in _knots:
		if _progress().can_learn(weapon, x[1], x[2]):
			x[0].grab_focus()
			return
	_knots[0][0].grab_focus()


func refresh() -> void:
	var progress: Node = _progress()
	var xp: int = int(progress.mastery.get(weapon, 0))
	var level: int = Weapons.mastery_level(xp)
	var free: int = progress.free_points(weapon)
	_head.text = Weapons.get_weapon(weapon).name
	_points.text = "Mastery %d / %d   ·   %s" % [level, Weapons.MASTERY_MAX, "no points to spend" if free <= 0 else "%d point%s to spend" % [free, "" if free == 1 else "s"]]
	_points.add_theme_color_override("font_color", Kit.GOLD if free > 0 else Kit.ASH)
	var known: Array = progress.known_skills(weapon)
	_forget.disabled = known.is_empty()
	for b in 3:
		_names[b].text = str(Tree_.branches(weapon)[b][0]).to_upper()
		for k in 4:
			var l: Label = get_node("Label_%d_%d" % [b, k])
			l.text = Tree_.branches(weapon)[b][1][k][1]
			var c: Color = Kit.ASH.darkened(0.25)
			if Tree_.key(weapon, b, k) in known:
				c = Color(1.0, 0.86, 0.66)
			elif progress.can_learn(weapon, b, k):
				c = Kit.PAPER
			l.add_theme_color_override("font_color", c)
	_redraw()


func _redraw() -> void:
	queue_redraw()
	for x in _knots:
		x[0].queue_redraw()


func _describe(b: int, k: int) -> void:
	var s: Array = Tree_.branches(weapon)[b][1][k]
	var progress: Node = _progress()
	var state: String = ""
	var price: int = Tree_.cost(k)
	if Tree_.key(weapon, b, k) in progress.known_skills(weapon):
		state = "learned"
	elif not Tree_.reachable(weapon, progress.known_skills(weapon), b, k):
		state = "learn one of the two below it first" if k == 3 else "learn %s first" % Tree_.branches(weapon)[b][1][0][1]
	elif progress.free_points(weapon) < price:
		state = "needs %d point%s: fight with this weapon to earn more" % [price, "" if price == 1 else "s"]
	else:
		state = "press to learn  (%d point%s)" % [price, "" if price == 1 else "s"]
	_title.text = "%s   ·   %s" % [s[1], state]
	_text.text = s[2]


func _press(b: int, k: int) -> void:
	if _progress().learn(weapon, b, k):
		Kit.play(self, "ui_select", -2.0)
		if k == 3:
			Kit.play(self, "glint", -2.0)
		refresh()
		changed.emit()
	else:
		Kit.play(self, "ui_back", -8.0)
	_describe(b, k)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		_redraw()     # (the embers breathe)


# ============================ DRAWING ============================
func _spot(b: int, k: int) -> Vector2:
	return Vector2(COLUMNS[b], 0) + PLACES[k]


func _draw() -> void:
	var known: Array = _progress().known_skills(weapon)
	draw_texture_rect(FlickerLight.soft_texture(), Rect2(-40, 60, 1280, 620), false, Color(0.0, 0.0, 0.0, 0.5))
	for b in 3:
		var got: Array = []
		for k in 4:
			got.append(Tree_.key(weapon, b, k) in known)
		_branch(FOOT + Vector2((b - 1) * 26.0, 0), _spot(b, 0), 17.0, 10.0, got[0], b * 3.1)
		for k in [1, 2]:
			_branch(_spot(b, 0), _spot(b, k), 9.0, 6.0, got[k], b * 5.3 + k)
			_branch(_spot(b, k), _spot(b, 3), 6.0, 3.6, got[3] and got[k], b * 7.7 + k)
		# dry twigs that lead nowhere
		for side in [-1.0, 1.0]:
			var from: Vector2 = _spot(b, 0).lerp(_spot(b, 1 if side < 0.0 else 2), 0.55)
			_branch(from, from + Vector2(side * 62.0, -26.0 - 14.0 * Gothic._h(b + side)), 3.6, 0.6, false, b + side)
	for k in 7:      # its roots
		var a: float = lerpf(0.12, PI - 0.12, k / 6.0)
		_branch(FOOT, FOOT + Vector2(cos(a) * (150.0 + 60.0 * Gothic._h(k * 2.3)), sin(a) * 16.0 + 4.0), 9.0, 0.6, false, k * 1.9)


## A crooked bough from a to b; a vein of fire runs in it once it is learned.
func _branch(a: Vector2, b: Vector2, wide: float, thin: float, lit: bool, seed_: float) -> void:
	var n: int = 9
	var across: Vector2 = (b - a).normalized().orthogonal()
	var bow: float = (Gothic._h(seed_) - 0.5) * 46.0
	var mid := PackedVector2Array()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n + 1:
		var t: float = float(i) / n
		var p: Vector2 = a.lerp(b, t) + across * (sin(t * PI) * bow + (Gothic._h(seed_ * 3.7 + i * 1.3) - 0.5) * 9.0 * sin(t * PI))
		var w: float = lerpf(wide, thin, t) * (0.85 + 0.3 * Gothic._h(seed_ + i * 2.1)) * 0.5
		mid.append(p)
		left.append(p + across * w)
		right.append(p - across * w)
	for i in n:
		draw_colored_polygon(PackedVector2Array([left[i], left[i + 1], right[i + 1], right[i]]), Color(0.17, 0.16, 0.158))
	draw_polyline(left, Color(0.36, 0.345, 0.33), 1.6, true)
	draw_polyline(right, Color(0.03, 0.03, 0.034), 2.2, true)
	if lit:
		var beat: float = 0.8 + 0.2 * sin(_t * 2.1 + seed_)
		draw_polyline(mid, Color(EMBER, 0.22 * beat), 13.0, true)
		draw_polyline(mid, Color(EMBER, 0.9 * beat), 3.4, true)
		draw_polyline(mid, Color(1.0, 0.86, 0.6, 0.9 * beat), 1.3, true)


func _draw_knot(knot: Button, b: int, k: int) -> void:
	var r: float = SIZE[k]
	var c := Vector2(r, r)
	var progress: Node = _progress()
	var known: bool = Tree_.key(weapon, b, k) in progress.known_skills(weapon)
	var open_: bool = progress.can_learn(weapon, b, k)
	var hot: bool = knot.has_focus()
	var beat: float = 0.5 + 0.5 * sin(_t * 2.6 + b * 2.0 + k)
	if known or hot:
		Kit.ember_glow(knot, c, Vector2(r, r) * 2.3, 0.5 if known else 0.3)
	var shape := PackedVector2Array()
	var corners: int = 8 if k == 3 else (4 if k == 0 else 6)
	for i in corners:
		shape.append(c + Vector2.from_angle(TAU * i / corners - PI * 0.5) * (r - 3.0))
	if k == 3:      # the great knots wear thorns
		for i in 8:
			var d := Vector2.from_angle(TAU * (i + 0.5) / 8.0 - PI * 0.5)
			var o: Vector2 = d.orthogonal() * 4.0
			knot.draw_colored_polygon(PackedVector2Array([c + d * (r - 8.0) + o, c + d * (r + 9.0), c + d * (r - 8.0) - o]), Color(0.42, 0.4, 0.38) if not known else Color(0.72, 0.42, 0.24))
	knot.draw_colored_polygon(shape, Color(0.24, 0.095, 0.05) if known else Color(0.055, 0.053, 0.058))
	var ring: PackedVector2Array = shape.duplicate()
	ring.append(shape[0])
	knot.draw_polyline(ring, Color(0.02, 0.02, 0.024), 7.0, true)
	var edge: Color = Color(0.31, 0.3, 0.295)
	if known:
		edge = Color(1.0, 0.68, 0.36)
	elif open_:
		edge = Color(0.8, 0.77, 0.7).lerp(Color(1.0, 0.82, 0.5), beat)
	knot.draw_polyline(ring, Color(1.0, 0.95, 0.86) if hot else edge, 3.4 if hot else 2.4, true)
	_sign(knot, c, r * 0.5, _kind(b, k), Color(1.0, 0.88, 0.68) if known else (Color(0.86, 0.84, 0.79) if open_ else Color(0.4, 0.39, 0.385)))


## What a skill is about, for its sign.
func _kind(b: int, k: int) -> String:
	var s: Array = Tree_.branches(weapon)[b][1][k]
	var about: String = " ".join(s[5].map(func(x): return str(x)) + s[3].map(func(m): return m[0]) + s[4].map(func(m): return m[0]))
	for pair in [["undying", "skull"], ["execute", "skull"], ["headsman", "skull"], ["last_stand", "blood"], ["bleed", "blood"], ["rupture", "blood"], ["sip", "blood"], ["max_health", "blood"],
			["ghost_cuts", "step"], ["wildfire", "fire"], ["hot_bolts", "fire"], ["ember", "fire"], ["fireball", "fire"], ["bolt", "fire"],
			["qte", "eye"], ["reckon", "eye"], ["art", "time"], ["cry", "time"], ["bind", "chain"], ["bound", "chain"], ["hangman", "chain"], ["momentum", "fist"], ["stubborn", "fist"], ["barrage", "fist"], ["palm", "fist"],
			["armor", "guard"], ["deflect", "guard"], ["guard", "guard"], ["thorns", "guard"], ["riposte", "guard"], ["speed", "step"], ["dodge", "step"], ["storm", "fire"], ["rain", "arrow"], ["twin", "arrow"], ["charge", "time"], ["counter", "eye"]]:
		if pair[0] in about:
			return pair[1]
	return "blade"


func _sign(ci: Control, c: Vector2, s: float, kind: String, col: Color) -> void:
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	match kind:
		"blade":
			ci.draw_colored_polygon(PackedVector2Array([at.call(0.95, -1.0), at.call(0.55, -0.35), at.call(-0.35, 0.5), at.call(-0.52, 0.32), at.call(0.3, -0.62)]), col)
			ci.draw_line(at.call(-0.75, 0.1), at.call(-0.1, 0.75), col, 3.0, true)
			ci.draw_line(at.call(-0.45, 0.42), at.call(-0.9, 0.9), col, 3.4, true)
		"guard":
			ci.draw_colored_polygon(PackedVector2Array([at.call(-0.75, -0.8), at.call(0, -1.0), at.call(0.75, -0.8), at.call(0.65, 0.2), at.call(0, 1.0), at.call(-0.65, 0.2)]), col)
			ci.draw_line(at.call(0, -0.75), at.call(0, 0.65), Color(0.06, 0.055, 0.06), 2.4, true)
		"blood":
			ci.draw_colored_polygon(PackedVector2Array([at.call(0, -1.0), at.call(0.5, -0.1), at.call(0.62, 0.4), at.call(0.35, 0.85), at.call(0, 0.98), at.call(-0.35, 0.85), at.call(-0.62, 0.4), at.call(-0.5, -0.1)]), col)
		"fire":
			ci.draw_colored_polygon(PackedVector2Array([at.call(0.1, -1.05), at.call(0.3, -0.35), at.call(0.65, -0.5), at.call(0.7, 0.35), at.call(0.35, 0.9), at.call(-0.35, 0.9), at.call(-0.7, 0.35), at.call(-0.55, -0.25), at.call(-0.25, -0.05)]), col)
			ci.draw_colored_polygon(PackedVector2Array([at.call(0.05, 0.0), at.call(0.3, 0.5), at.call(0, 0.85), at.call(-0.28, 0.5)]), Color(0.1, 0.06, 0.05))
		"time":
			ci.draw_colored_polygon(PackedVector2Array([at.call(-0.65, -0.9), at.call(0.65, -0.9), at.call(0, 0.02)]), col)
			ci.draw_colored_polygon(PackedVector2Array([at.call(-0.65, 0.9), at.call(0, -0.02), at.call(0.65, 0.9)]), col)
			for y in [-0.98, 0.98]:
				ci.draw_line(at.call(-0.8, y), at.call(0.8, y), col, 3.0, true)
		"eye":
			ci.draw_colored_polygon(PackedVector2Array([at.call(-1.05, 0), at.call(-0.4, -0.52), at.call(0.4, -0.52), at.call(1.05, 0), at.call(0.4, 0.52), at.call(-0.4, 0.52)]), col)
			ci.draw_circle(c, s * 0.32, Color(0.06, 0.055, 0.06))
		"step":
			for x in [-0.7, 0.05]:
				ci.draw_polyline(PackedVector2Array([at.call(x, -0.75), at.call(x + 0.65, 0), at.call(x, 0.75)]), col, 4.0, true)
		"chain":
			for y in [-0.55, 0.55]:
				ci.draw_arc(at.call(0, y), s * 0.45, 0, TAU, 20, col, 3.4, true)
			ci.draw_line(at.call(0, -0.35), at.call(0, 0.35), col, 4.0, true)
		"fist":
			for x in 4:
				ci.draw_rect(Rect2(at.call(-0.86 + x * 0.44, -0.65), Vector2(0.38, 0.62) * s), col)
			ci.draw_rect(Rect2(at.call(-0.86, 0.08), Vector2(1.7, 0.62) * s), col)
		"arrow":
			for y in [-0.42, 0.42]:
				ci.draw_line(at.call(-0.95, y), at.call(0.7, y), col, 2.6, true)
				ci.draw_colored_polygon(PackedVector2Array([at.call(1.0, y), at.call(0.45, y - 0.28), at.call(0.45, y + 0.28)]), col)
		"skull":
			ci.draw_circle(at.call(0, -0.2), s * 0.72, col)
			ci.draw_rect(Rect2(at.call(-0.4, 0.3), Vector2(0.8, 0.55) * s), col)
			for x in [-0.3, 0.3]:
				ci.draw_circle(at.call(x, -0.12), s * 0.2, Color(0.06, 0.05, 0.055))
			for x in [-0.13, 0.13]:
				ci.draw_line(at.call(x, 0.5), at.call(x, 0.85), Color(0.06, 0.05, 0.055), 2.0, true)
