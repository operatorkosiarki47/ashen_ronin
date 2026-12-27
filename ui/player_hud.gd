extends CanvasLayer
## The player's on-screen info, small and quiet:
##   Top-left: the black sun with your kanji, and your HEALTH: old blood in an
##             iron reliquary.
##   Bottom-left: three niches: the TONIC, the KNIVES, the WEAPON. Under each,
##             its key. Over them the weapon's name and whatever it runs on
##             (embers, momentum, second dodge, a charging blow).
##   An empty tonic refills with deflects and critical hits: the drops over
##   its niche count them.

const Gothic = preload("res://ui/gothic.gd")
const WeaponArt = preload("res://player/weapon_art.gd")

const PIP_ON := Color(0.85, 0.68, 0.36)
const PIP_OFF := Color(0.2, 0.2, 0.2, 0.9)
const LIQUID_FULL := Color(0.8, 0.1, 0.12)   # a vial of blood-red tonic
const LIQUID_EMPTY := Color(0.3, 0.3, 0.3, 0.6)

# The niches (inside $Root, which is 110 tall and ends at the screen's bottom).
const FLASK_AT := Rect2(26, 28, 42, 56)
const KNIVES_AT := Rect2(84, 28, 54, 56)
const WEAPON_AT := Rect2(154, 28, 62, 56)

@onready var liquid: Polygon2D = $Root/Flask/Liquid
@onready var count_label: Label = $Root/Count
@onready var key_label: Label = $Root/Key
@onready var pips_box: HBoxContainer = $Root/Pips
@onready var health_bar: Bar = $Health/Bar
@onready var health_text: Label = $Health/Text

var player: Node
var pips: Array[ColorRect] = []
var knife_panel: Still   # the throwing knives left (next to the flask)
var _throw_key: String = "Ctrl"
var _heal_key: String = "R"
var _skill_key: String = "Q"
var weapon_panel: Control  # the weapon: its name, embers, dodges, the charge
var _flask_panel: Control
var _flask_niche: Still    # (what stands still is painted once: ui/still.gd)
var _weapon_niche: Still
var _picture: Node2D       # the weapon itself, small
var _sun: ColorRect
var _t: float = 0.0
var _level: float = 1.0    # how full the vial looks (it drains and fills smoothly)


func _ready() -> void:
	health_bar.dress("hero", Gothic.BLOOD_DEEP, Color(0.6, 0.13, 0.12), 0.3)
	Gothic.letter(health_text, 13, Gothic.BONE, 1)
	$Health.add_child(Gothic.soot(Rect2(-60, -22, 400, 84), 0.62, Vector2(70, 26)))
	$Health.get_child(-1).show_behind_parent = true
	_sun = Gothic.eclipse(Vector2(20, 20), 18.0, Gothic.TARNISH, 0.9)
	$Health.add_child(_sun)
	var seal := Still.new(Rect2(-4, 0, 210, 60), func(ci: CanvasItem):
		var f: Font = Gothic.brush()
		var w: float = f.get_string_size("灰", HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		ci.draw_string(f, Vector2(20 - w * 0.5, 27), "灰", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Gothic.BONE)
		Gothic.thorns(ci, Vector2(38, 34), Vector2(190, 37), 8.0, Color(0.25, 0.235, 0.22), 2.0))
	$Health.add_child(seal)
	seal.repaint()
	var back := Gothic.soot(Rect2(-60, -36, 350, 190), 0.6, Vector2(80, 44))
	$Root.add_child(back)
	$Root.move_child(back, 0)


func _process(delta: float) -> void:
	_t += delta
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return
		_build_pips(player.parries_to_refill)
		_build_flask_panel()
		_build_knife_panel()
		_build_weapon_panel()
		var settings: Node = get_node_or_null("/root/Settings")
		if settings != null and settings.has_method("key_short"):
			_heal_key = settings.key_short("heal")
			_throw_key = settings.key_short("throw")
			_skill_key = settings.key_short("skill")

	health_bar.set_ratio(player.health / player.max_health)
	health_text.text = "%d / %d" % [ceili(player.health), int(player.max_health)]

	var has_potion: bool = player.potions > 0
	liquid.color = LIQUID_FULL if has_potion else LIQUID_EMPTY
	count_label.text = "x%d" % player.potions
	key_label.text = "[%s]" % _heal_key
	# Deflects refill the last two flasks: the dots show while they can.
	pips_box.visible = player.potion_refills()
	for i in pips.size():
		pips[i].color = PIP_ON if i < player.parry_charge else PIP_OFF
	var want: float = 1.0 if has_potion else 0.75 * float(player.parry_charge) / maxf(player.parries_to_refill, 1.0)
	_level = move_toward(_level, want, delta * 1.6)
	_flask_panel.queue_redraw()
	knife_panel.show_if([player.knives, player.max_knives, player.parry_streak, player.streak_step, _throw_key])
	_flask_niche.show_if([has_potion, player.potions, _heal_key])
	_weapon_niche.show_if([_art_ready(), _skill_key, player.weapon.get("art", {}).is_empty()] if "weapon" in player and not player.weapon.is_empty() else null)
	weapon_panel.queue_redraw()


## One little square per deflect needed (kept for the count; the drops over the
## niche are what you see).
func _build_pips(count: int) -> void:
	for i in count:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(10, 10)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips_box.add_child(pip)
		pips.append(pip)


func _panel(n: String, paint: Callable) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(paint)
	$Root.add_child(c)
	return c


## Like _panel, for what rarely changes (ui/still.gd).
func _still(n: String, box: Rect2, paint: Callable) -> Still:
	var s := Still.new(box, paint)
	s.name = n
	$Root.add_child(s)
	return s


func _key(ci: CanvasItem, r: Rect2, key: String, on: bool) -> void:
	Gothic.text(ci, Vector2(r.get_center().x, r.end.y + 17), key, 12, Gothic.ASH if on else Gothic.DIM, 0.5)


## THE TONIC: a stoppered glass vial with blood in it.
func _build_flask_panel() -> void:
	_flask_niche = _still("TonicNiche", FLASK_AT.grow_individual(14, 12, 14, 24), func(ci: CanvasItem):
		var on: bool = player.potions > 0
		Gothic.niche(ci, FLASK_AT, 0.35 if on else 0.0)
		_key(ci, FLASK_AT, _heal_key, on))
	_flask_panel = _panel("Tonic", func():
		var ci: Control = _flask_panel
		var on: bool = player.potions > 0
		var c := Vector2(FLASK_AT.get_center().x, FLASK_AT.end.y - 19)
		var glass := PackedVector2Array([c + Vector2(-3.4, -19), c + Vector2(3.4, -19), c + Vector2(3.2, -11), c + Vector2(9, -4), c + Vector2(11, 5), c + Vector2(8, 13), c + Vector2(-8, 13), c + Vector2(-11, 5), c + Vector2(-9, -4), c + Vector2(-3.2, -11)])
		ci.draw_colored_polygon(glass, Color(0.1, 0.1, 0.105))
		if _level > 0.02:
			# The liquid: the vial's shape cut off at its level, sloshing.
			var y: float = c.y + 12.0 - 20.0 * _level
			var sway: float = sin(_t * 1.6) * 0.8
			var cut := PackedVector2Array([Vector2(c.x - 20, y + sway), Vector2(c.x + 20, y - sway), Vector2(c.x + 20, c.y + 30), Vector2(c.x - 20, c.y + 30)])
			for part in Geometry2D.intersect_polygons(Transform2D(0.0, Vector2(0.86, 0.94), 0.0, c * Vector2(0.14, 0.06)) * glass, cut):
				ci.draw_colored_polygon(part, Color(0.5, 0.09, 0.085) if on else Color(0.27, 0.075, 0.07))
			ci.draw_line(Vector2(c.x - 7.5, y + sway * 0.5), Vector2(c.x + 7.5, y - sway * 0.5), Color(0.72, 0.24, 0.2) if on else Color(0.4, 0.15, 0.13), 1.2, true)
		glass.append(glass[0])
		ci.draw_polyline(glass, Color(Gothic.ASH if on else Gothic.DIM, 0.85), 1.1, true)
		ci.draw_line(c + Vector2(-6.5, -1), c + Vector2(-7.8, 6), Color(Gothic.PALE, 0.75 if on else 0.3), 1.4, true)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-2.8, -24), c + Vector2(3, -23.4), c + Vector2(3.4, -18.4), c + Vector2(-3.4, -18.4)]), Color(0.3, 0.25, 0.2))
		ci.draw_line(c + Vector2(-3.8, -13.5), c + Vector2(3.8, -14.5), Color(0.42, 0.13, 0.12), 2.0, true)   # a rag tied around its neck
		Gothic.text(ci, Vector2(FLASK_AT.end.x - 1, FLASK_AT.end.y - 4), str(player.potions), 15, Gothic.BONE if on else Gothic.DIM, 0.5)
		if player.potion_refills():
			var n: int = player.parries_to_refill
			for i in n:
				var full: bool = i < player.parry_charge
				var p := Vector2(FLASK_AT.get_center().x + (i - (n - 1) * 0.5) * 12.0, FLASK_AT.position.y - 11.0 - 4.0 * sin(PI * (i + 0.5) / n))
				var drop := PackedVector2Array([p + Vector2(0, -6), p + Vector2(3.4, 1.4), p + Vector2(1.8, 4.4), p + Vector2(-1.8, 4.4), p + Vector2(-3.4, 1.4)])
				ci.draw_colored_polygon(Transform2D(0.0, Vector2(1.5, 1.4), 0.0, p * Vector2(-0.5, -0.4)) * drop, Color(Gothic.SOOT, 0.9))
				ci.draw_colored_polygon(drop, Gothic.BLOOD_WET if full else Color(0.2, 0.19, 0.19)))


## THE KNIVES: hung in their niche, one per throw left.
func _build_knife_panel() -> void:
	knife_panel = _still("Knives", Rect2(14, -76, 260, 180), func(ci: CanvasItem):
		var any: bool = player.knives > 0
		Gothic.niche(ci, KNIVES_AT, 0.35 if any else 0.0)
		var n: int = player.max_knives
		var gap: float = minf(9.0, 44.0 / maxf(n, 1.0))
		for i in n:
			var on: bool = i < player.knives
			var k: float = i - (n - 1) * 0.5
			var x: float = KNIVES_AT.get_center().x + k * gap
			var top: float = KNIVES_AT.position.y + 19.0 + absf(k) * 3.4
			var steel := Gothic.BONE if on else Color(0.2, 0.2, 0.21)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 2.2, top + 8), Vector2(x + 2.2, top + 8), Vector2(x + 1.6, top + 22), Vector2(x, top + 28), Vector2(x - 1.6, top + 22)]), steel)
			if on:
				ci.draw_line(Vector2(x + 0.8, top + 8), Vector2(x + 0.3, top + 25), Gothic.IRON.lightened(0.15), 1.4, true)
			ci.draw_line(Vector2(x, top), Vector2(x, top + 8), Color(0.32, 0.26, 0.22) if on else Color(0.16, 0.155, 0.155), 2.2)
			ci.draw_arc(Vector2(x, top - 1.6), 1.8, 0, TAU, 8, Gothic.TARNISH if on else Color(0.2, 0.2, 0.2), 1.0, true)
		_key(ci, KNIVES_AT, _throw_key, any)
		# The PARRY STREAK: deflects in a row, and the marks toward the next knife.
		if player.parry_streak > 0:
			var step: int = player.streak_step
			var y: float = -66.0
			for i in step:
				var lit: bool = i < player.parry_streak % step
				var p := Vector2(30 + i * 10.0, y - 1)
				ci.draw_line(p + Vector2(-2, 4), p + Vector2(2, -5), Color(Gothic.SOOT, 0.9), 4.0, true)
				ci.draw_line(p + Vector2(-2, 4), p + Vector2(2, -5), Gothic.BONE if lit else Gothic.DIM.darkened(0.35), 1.8, true))


## THE WEAPON: its picture, its art (Q) as a dark hand sweeping off the niche,
## and over the niches its name and whatever it runs on.
func _build_weapon_panel() -> void:
	_weapon_niche = _still("WeaponNiche", WEAPON_AT.grow_individual(14, 12, 14, 24), func(ci: CanvasItem):
		Gothic.niche(ci, WEAPON_AT, 0.5 if _art_ready() else 0.0)
		if not player.weapon.get("art", {}).is_empty():
			_key(ci, WEAPON_AT, _skill_key, _art_ready()))
	weapon_panel = _panel("Weapon", _draw_weapon)
	_picture = WeaponArt.new()
	_picture.name = "Picture"
	weapon_panel.add_child(_picture)
	# The seconds left, over the picture.
	var over := Control.new()
	over.name = "Wait"
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(func():
		if player.art_timer > 0.0 and not player.weapon.get("art", {}).is_empty():
			Gothic.text(over, WEAPON_AT.get_center() + Vector2(0, 16), "%d" % ceili(player.art_timer), 22, Gothic.PALE, 0.5))
	weapon_panel.add_child(over)
	weapon_panel.draw.connect(over.queue_redraw)


func _art_ready() -> bool:
	return player.weapon.get("art", {}).is_empty() or player.art_timer <= 0.0


func _draw_weapon() -> void:
	if not "weapon" in player or player.weapon.is_empty():
		return
	var ci: Control = weapon_panel
	var art: Dictionary = player.weapon.get("art", {})
	var ready: bool = _art_ready()
	# The picture (redrawn only when the weapon changes).
	var id: String = str(player.get("weapon_id"))
	if _picture.kind != id:
		_picture.kind = id
		_picture.reach = float(player.weapon.get("reach", 100.0)) if id != "fists" else 60.0
		_picture.queue_redraw()
	var long: float = _picture.reach + 16.0
	var k: float = minf(62.0 / long, 0.72)
	_picture.scale = Vector2(k, k)
	_picture.rotation = -0.92
	_picture.position = WEAPON_AT.get_center() + Vector2(0, 7) - Vector2.from_angle(-0.92) * (long * 0.5 - 14.0) * k
	_picture.modulate = Color(0.95, 0.92, 0.86) if ready else Color(0.24, 0.235, 0.235)
	if not art.is_empty():
		if not ready:
			var frac: float = 1.0 - player.art_timer / maxf(float(art.get("cooldown", 10.0)), 0.01)
			var y0: float = WEAPON_AT.end.y + 1.0
			ci.draw_line(Vector2(WEAPON_AT.position.x - 3, y0), Vector2(WEAPON_AT.position.x - 3 + (WEAPON_AT.size.x + 6) * frac, y0), Gothic.EMBER_HOT, 2.0, true)
	# What it runs on.
	var y: float = -10.0 if player.potion_refills() else 2.0   # (room for the drops over the vial)
	if player._charging:
		var full: float = float(player.weapon.get("charge_max", 0.6))
		var level: float = clampf(player._charge_hold / full, 0.0, 1.0)
		ci.draw_line(Vector2(26, y - 4), Vector2(176, y - 4), Color(Gothic.SOOT, 0.9), 6.0)
		ci.draw_line(Vector2(27, y - 4), Vector2(175, y - 4), Gothic.IRON, 2.0)
		ci.draw_line(Vector2(27, y - 4), Vector2(27 + 148 * level, y - 4), Gothic.EMBER_HOT if level < 1.0 else Gothic.PALE, 3.0)
		y -= 18.0
	if player.max_embers > 0:
		for i in player.max_embers:
			var fill: float = clampf(player.embers - i, 0.0, 1.0)
			var c := Vector2(34 + i * 19, y - 4)
			ci.draw_circle(c, 7.0, Color(Gothic.SOOT, 0.9))
			ci.draw_arc(c, 6.0, 0, TAU, 16, Gothic.TARNISH.darkened(0.3), 1.0, true)
			if fill > 0.0:
				ci.draw_circle(c, 5.0 * fill, Gothic.EMBER)
				if fill >= 1.0:
					ci.draw_circle(c, 2.6 + 0.4 * sin(_t * 3.0 + i), Gothic.EMBER_HOT)
		y -= 20.0
	if player.has_flag("momentum"):
		_ticks(ci, y, "Momentum", player.momentum_max(), player.momentum, Gothic.EMBER_HOT)
		y -= 18.0
	if player.max_dodges > 1:
		_ticks(ci, y, "Dodges", player.max_dodges, player.dodges_left, Gothic.BONE)


## A row of slanted scratches, the lit ones first.
func _ticks(ci: Control, y: float, label: String, n: int, lit: int, color: Color) -> void:
	Gothic.text(ci, Vector2(26, y), label, 12, Gothic.ASH)
	var x: float = 34.0 + Gothic.font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	for i in n:
		var p := Vector2(x + 4 + i * 11.0, y - 4)
		ci.draw_line(p + Vector2(-2, 5), p + Vector2(2, -5), Color(Gothic.SOOT, 0.9), 5.5, true)
		ci.draw_line(p + Vector2(-2, 5), p + Vector2(2, -5), color if i < lit else Gothic.DIM.darkened(0.4), 2.6, true)
