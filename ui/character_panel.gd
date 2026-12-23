extends VBoxContainer
## THE ARMORY: choose the weapon the Ashen Ronin carries.
## Left: every weapon, and the charms. Middle: the chosen one laid over a dark
## altar. Right: how it fights, its numbers, its rules. "Equip" saves it to
## this game file (Progress.weapon). Weapons live in player/weapons.gd.
## The charms: a wall of relics, one for every boss slain.
## (Laid out for the 1920 x 1080 menu: 1700 x 770.)

signal closed

const Weapons = preload("res://player/weapons.gd")
const WeaponArt = preload("res://player/weapon_art.gd")
const Charms = preload("res://player/charms.gd")
const Kit = preload("res://ui/menu_kit.gd")
const Gallery = preload("res://ui/menu_gallery.gd")
const Gothic = preload("res://ui/gothic.gd")
const GOLD := Kit.GOLD
const DIM := Kit.ASH
const RIGHT_W: float = 560.0
const BARS := [["damage", "Damage"], ["speed", "Speed"], ["reach", "Reach"], ["posture", "Stance break"], ["defence", "Deflect"], ["mobility", "Mobility"]]

var shown: String = Weapons.DEFAULT
var _list: VBoxContainer
var _buttons: Dictionary = {}
var _name: Label
var _kind: Label
var _mastery: Label
var _mastery_bar: Control
var _mastered: float = 0.0          # how far to the next level, 0..1
var _tree: Control                  # the mastery tree (ui/skill_tree_view.gd)
var _tree_button: Button
var _row_of_buttons: Control
var _blurb: Label
var _bars: Control
var _rules: VBoxContainer
var _equip: Button
var _art: Node2D
var _stage: Control
var _swap: float = 1.0              # the weapon settling onto the altar
var _back: Button
var _train: Button
var _detail: VBoxContainer
var _charm_view: VBoxContainer
var _charm_buttons: Dictionary = {}
var _charm_text: Label
var _charm_worn: Label
var _charms_button: Button


func _ready() -> void:
	name = "CharacterPanel"
	custom_minimum_size = Vector2(1700, 0)
	add_theme_constant_override("separation", 0)
	var title := Label.new()
	title.text = "ARMORY"
	title.add_theme_font_size_override("font_size", 28)
	add_child(title)
	var body := Control.new()
	body.custom_minimum_size = Vector2(1700, 780)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	body.add_child(Gothic.soot(Rect2(-60, -30, 520, 830), 0.6, Vector2(90, 70)))
	body.add_child(Gothic.soot(Rect2(1070, -30, 700, 830), 0.66, Vector2(90, 70)))
	# ---- the list ----
	_list = VBoxContainer.new()
	_list.position = Vector2(20, 0)
	_list.custom_minimum_size = Vector2(410, 0)
	_list.add_theme_constant_override("separation", 5)
	body.add_child(_list)
	for id in Weapons.ORDER:
		var w: Dictionary = Weapons.get_weapon(id)
		var b := _row("Weapon_" + id, w.name, w.kind)
		b.pressed.connect(func():
			if shown == id and _detail.visible and _progress().weapon != id:
				equip(id)      # a second press takes it
			else:
				_show(id))
		b.focus_entered.connect(func(): _show(id))
		b.draw.connect(func(): _draw_worn(b, id))
		_list.add_child(b)
		_buttons[id] = b
		_add_icon(b, w)
	_list.add_child(_gap(6))
	_charms_button = _row("CharmsButton", "Charms", "")
	_charms_button.pressed.connect(_show_charms)
	_charms_button.focus_entered.connect(_show_charms)
	_charms_button.draw.connect(func(): Kit.draw_prop(_charms_button, "Charm_ghost_lantern", Vector2(336, 36), 1.35))
	_list.add_child(_charms_button)
	# ---- the altar ----
	_stage = Control.new()
	_stage.position = Vector2(470, 0)
	_stage.size = Vector2(600, 780)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	body.add_child(_stage)
	_art = WeaponArt.new()
	_stage.add_child(_art)
	var front := Control.new()     # the flames, before everything
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.draw.connect(func():
		var t: float = Time.get_ticks_msec() / 1000.0
		for c in [[-79.5, 15.0], [-70.5, 10.0], [79.2, 13.0]]:
			_flame(front, ALTAR + Vector2(c[0], -48.4 - c[1]) * ALTAR_SIZE, t, c[1])
		if not front.get_tree().process_frame.is_connected(front.queue_redraw):
			front.get_tree().process_frame.connect(front.queue_redraw, CONNECT_ONE_SHOT))
	_stage.add_child(front)
	# ---- what it is ----
	var detail := VBoxContainer.new()
	_detail = detail
	detail.position = Vector2(1130, 0)
	detail.custom_minimum_size = Vector2(RIGHT_W, 0)
	detail.add_theme_constant_override("separation", 9)
	body.add_child(detail)
	_name = Kit.label("", 48, Kit.PAPER)
	_name.add_theme_font_override("font", Gothic.font(2))
	detail.add_child(_name)
	_kind = Kit.label("", 24, GOLD)
	detail.add_child(_kind)
	# MASTERY: a plate of its own. The level in a seal, how far to the next,
	# and the way into the tree.
	_mastery_bar = Control.new()
	_mastery_bar.custom_minimum_size = Vector2(RIGHT_W, 168)
	_mastery_bar.draw.connect(_draw_mastery)
	detail.add_child(_mastery_bar)
	_mastery = Kit.label("", 28, Color(1.0, 0.97, 0.9))
	_mastery.name = "Mastery"
	_mastery.position = Vector2(116, 12)
	_mastery_bar.add_child(_mastery)
	_tree_button = Button.new()
	_tree_button.name = "TreeButton"
	_tree_button.position = Vector2(14, 108)
	_tree_button.custom_minimum_size = Vector2(RIGHT_W - 28, 52)
	_tree_button.size = _tree_button.custom_minimum_size
	_tree_button.pressed.connect(open_tree)
	_mastery_bar.add_child(_tree_button)
	Kit.dress(_tree_button, 26)
	_blurb = Kit.label("", 24, Kit.PAPER, true)
	_blurb.custom_minimum_size = Vector2(RIGHT_W, 0)
	detail.add_child(_blurb)
	_bars = Control.new()
	_bars.custom_minimum_size = Vector2(RIGHT_W, 130)
	_bars.draw.connect(_draw_bars)
	detail.add_child(_bars)
	_rules = VBoxContainer.new()
	_rules.add_theme_constant_override("separation", 6)
	detail.add_child(_rules)
	_build_charm_view(body)
	_tree = (load("res://ui/skill_tree_view.gd") as GDScript).new()
	_tree.position = Vector2(500, 0)
	_tree.visible = false
	body.add_child(_tree)
	_tree.changed.connect(_refresh_points)
	# ---- what to do with it ----
	var buttons := HBoxContainer.new()
	_row_of_buttons = buttons
	buttons.position = Vector2(470, 716)
	buttons.custom_minimum_size = Vector2(600, 0)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	body.add_child(buttons)
	_equip = Button.new()
	_equip.name = "EquipButton"
	_equip.custom_minimum_size = Vector2(300, 60)
	_equip.pressed.connect(func(): equip(shown))
	buttons.add_child(_equip)
	_train = Button.new()
	_train.name = "TrainButton"
	_train.text = "Train with it"
	_train.custom_minimum_size = Vector2(230, 60)
	_train.pressed.connect(train)
	buttons.add_child(_train)
	_back = Button.new()
	_back.name = "BackButton"
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(110, 60)
	_back.pressed.connect(close)
	buttons.add_child(_back)
	for b in [_equip, _train, _back]:
		Kit.dress(b, 25)
	visible = false


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


## One line of the list: a name, and what it is in smaller letters below.
func _row(node_name: String, title: String, below: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.custom_minimum_size = Vector2(410, 74)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 12
		e.content_margin_bottom = 26
		b.add_theme_stylebox_override(s, e)
	b.add_theme_font_override("font", Gothic.font(1))
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", Color(0.8, 0.775, 0.73))
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color(1.0, 0.97, 0.91))
	b.text = title
	var l := Kit.label(below, 19, Kit.ASH)
	l.name = "Below"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(13, 41)
	b.add_child(l)
	b.draw.connect(func(): Kit.row_mark(b, b.has_focus()))
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func(): Kit.play(b, "ui_move", -12.0))
	return b


## Its thumbnail: drawn once, trimmed to what is there, and fitted inside the row.
func _add_icon(b: Button, w: Dictionary) -> void:
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.position = Vector2(254, 6)
	icon.size = Vector2(128, 62)
	b.add_child(icon)
	var ready_made: Texture2D = Gallery.find("arm_" + str(w.look.kind))
	if ready_made != null:
		icon.texture = ready_made
		return
	var p: Dictionary = Kit.picture(b, Vector2(520, 520), func(_ci): pass)
	if p.canvas == null:
		return
	var art := WeaponArt.new()
	art.kind = w.look.kind
	art.reach = minf(float(w.reach), 170.0)
	var bow: bool = w.look.kind == "bow"      # (tall: it lies down)
	art.position = Vector2(150, 300) if not bow else Vector2(240, 330)
	art.rotation = -0.22 if not bow else -1.3
	art.scale = Vector2(1.6, 1.6) if not bow else Vector2(1.3, 1.3)
	p.art.add_child(art)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(icon) or not is_instance_valid(p.canvas):
		return
	var img: Image = p.canvas.get_texture().get_image()
	p.canvas.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	var map := BitMap.new()
	map.create_from_image_alpha(img, 0.25)
	var used := Rect2i()
	for part in map.opaque_to_polygons(Rect2i(Vector2i.ZERO, img.get_size()), 4.0):
		for v in part:
			var at := Rect2i(Vector2i(v), Vector2i.ONE)
			used = at if used.size == Vector2i.ZERO else used.merge(at)
	if used.size.x < 4 or used.size.y < 4:
		return
	img = img.get_region(used)
	img.generate_mipmaps()
	icon.texture = ImageTexture.create_from_image(img)
	Gallery.painted["arm_" + str(w.look.kind)] = icon.texture


## A small lit candle beside the weapon he carries.
func _draw_worn(b: Button, id: String) -> void:
	if _progress().weapon == id:
		Kit.candle(b, Vector2(402, 60), 28.0, true, 0.0, 0.4)


const ALTAR := Vector2(300, 690)       # where it stands on the stage
const ALTAR_SIZE: float = 3.3

func _draw_stage() -> void:
	for i in 2:
		Kit.ember_glow(_stage, Vector2(300, 400), Vector2(330 - i * 120, 300 - i * 110), 0.16)
	_stage.draw_texture_rect(FlickerLight.soft_texture(), Rect2(20, 90, 560, 520), false, Color(0.5, 0.49, 0.47, 0.2))
	Kit.draw_prop(_stage, "Altar", ALTAR, ALTAR_SIZE)


static func _flame(ci: CanvasItem, at: Vector2, t: float, seed: float) -> void:
	var f: float = 0.88 + 0.08 * sin(t * 7.1 + seed * 9.0) + 0.06 * sin(t * 16.3 + seed)
	var sway: float = sin(t * 2.7 + seed) * 1.6
	Kit.ember_glow(ci, at + Vector2(0, -8), Vector2(74, 64) * f, 0.42)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 1), at + Vector2(-4.4, -6), at + Vector2(sway, -26 * f), at + Vector2(4.4, -6), at + Vector2(4, 1), at + Vector2(0, 3)]), Color(0.88, 0.48, 0.19))
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-2, 0), at + Vector2(sway * 0.5, -15 * f), at + Vector2(2, 0)]), Color(1.0, 0.86, 0.6))


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _art == null or not _stage.visible:
		return
	_swap = minf(_swap + delta * 3.5, 1.0)
	var e: float = 1.0 - pow(1.0 - _swap, 3.0)
	var k: float = 590.0 / (_art.reach + 45.0)
	k = minf(k, 4.4)
	_art.scale = Vector2(k, k)
	_art.rotation = -0.62
	var long: float = _art.reach * k
	_art.position = Vector2(300, 330 + sin(Time.get_ticks_msec() * 0.0011) * 5.0 - 40.0 * (1.0 - e)) - Vector2.from_angle(_art.rotation) * long * 0.45
	_art.modulate.a = e
	_art.queue_redraw()



func open() -> void:
	visible = true
	_tree.visible = false
	shown = _progress().weapon
	_show(shown)
	_refresh_charms()
	_buttons.get(shown, _buttons[Weapons.DEFAULT]).grab_focus()


## THE MASTERY TREE of the weapon shown.
func open_tree() -> void:
	_detail.visible = false
	_stage.visible = false
	_charm_view.visible = false
	_equip.visible = false
	_train.visible = false
	_tree.visible = true
	_row_of_buttons.position.y = 808     # (under the tree's words)
	_tree.open(shown)
	_tree.take_focus()


## How many points wait, in the list.
func _refresh_points() -> void:
	for id in _buttons:
		var free: int = _progress().free_points(id)
		var l: Label = _buttons[id].get_node("Below")
		l.add_theme_font_size_override("font_size", 19 if free <= 0 else 21)
		l.text = str(Weapons.get_weapon(id).kind) if free <= 0 else "%d mastery point%s" % [free, "" if free == 1 else "s"]
		l.add_theme_color_override("font_color", Kit.ASH if free <= 0 else GOLD)


func close() -> void:
	if _tree.visible:      # first back to the weapon
		_tree.visible = false
		_show(shown)
		_tree_button.grab_focus()
		return
	visible = false
	closed.emit()


func equip(id: String) -> void:
	var progress: Node = _progress()
	progress.weapon = id
	progress.save_progress()
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play("sheathe", -4.0, 0.0, 1.0)
	_show(id)


func _progress() -> Node:
	return get_tree().root.get_node("Progress")


func _show(id: String) -> void:
	if _tree.visible:      # looking at trees: the next weapon's tree
		shown = id
		_tree.open(id)
		return
	if shown != id or not _detail.visible:
		_swap = 0.0
	shown = id
	_detail.visible = true
	_stage.visible = true
	_charm_view.visible = false
	_equip.visible = true
	_train.visible = true
	_row_of_buttons.position.y = 716
	var w: Dictionary = Weapons.get_weapon(id)
	var equipped: String = _progress().weapon
	_name.text = w.name
	_kind.text = w.kind + ("   ·   EQUIPPED" if id == equipped else "")
	var W = load("res://player/weapons.gd")
	var xp: int = int(_progress().mastery.get(id, 0))
	var lvl: int = W.mastery_level(xp)
	_mastery.text = "MASTERY   ·   %s" % W.MASTERY_NAMES[lvl]
	_level = lvl
	_to_next = "Nothing left to learn" if lvl >= W.MASTERY_MAX else "%d xp to level %d" % [W.MASTERY_XP[lvl + 1] - xp, lvl + 1]
	_mastered = 1.0 if lvl >= W.MASTERY_MAX else clampf(float(xp - W.MASTERY_XP[lvl]) / maxf(W.MASTERY_XP[lvl + 1] - W.MASTERY_XP[lvl], 1.0), 0.0, 1.0)
	_mastery_bar.queue_redraw()
	var free: int = _progress().free_points(id)
	_tree_button.text = "OPEN MASTERY TREE" if free <= 0 else "SPEND %d POINT%s" % [free, "" if free == 1 else "S"]
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		_tree_button.add_theme_color_override(c, Color(1.0, 0.8, 0.45) if free > 0 else Color(0.93, 0.9, 0.84))
	_refresh_points()
	_blurb.text = w.blurb
	for child in _rules.get_children():
		child.queue_free()
	for rule in w.rules:
		_rules.add_child(_line("\u2020  " + rule, Color(0.82, 0.795, 0.75)))
	if w.has("art"):
		var settings: Node = get_node_or_null("/root/Settings")
		var key: String = settings.key_short("skill") if settings != null and settings.has_method("key_short") else "Q"
		_rules.add_child(_line("[%s]  %s:  %s  (every %ds)" % [key, w.art.name.to_upper(), w.art.text, int(w.art.cooldown)], GOLD))
	_art.kind = w.look.kind
	_art.reach = minf(float(w.reach), 200.0)
	_art.queue_redraw()
	_bars.queue_redraw()
	_equip.text = "Equipped" if id == equipped else "Equip"
	_equip.disabled = id == equipped
	for key in _buttons:
		_buttons[key].queue_redraw()


func _line(text: String, color: Color) -> Label:
	var l := Kit.label(text, 22, color, true)
	l.custom_minimum_size = Vector2(RIGHT_W, 0)
	return l


var _level: int = 0
var _to_next: String = ""

## Mastery: the plate, the seal with the level, a bar filling with ember.
func _draw_mastery() -> void:
	var ci: Control = _mastery_bar
	ci.draw_rect(Rect2(0, 0, RIGHT_W, 168), Color(0.04, 0.037, 0.04, 0.94))
	ci.draw_rect(Rect2(0, 0, RIGHT_W, 168), Color(0.6, 0.51, 0.37, 0.9), false, 1.8)
	var c := Vector2(58, 56)
	Kit.ember_glow(ci, c, Vector2(80, 80), 0.4)
	var seal := PackedVector2Array()
	for i in 9:
		seal.append(c + Vector2.from_angle(TAU * i / 8.0) * 42.0)
	ci.draw_colored_polygon(seal.slice(0, 8), Color(0.3, 0.11, 0.05))
	ci.draw_polyline(seal, Color(1.0, 0.74, 0.42), 3.0, true)
	Gothic.text(ci, c + Vector2(0, 16), str(_level), 46, Color(1.0, 0.95, 0.85), 0.5)
	var x0: float = 118.0
	var x1: float = RIGHT_W - 20.0
	ci.draw_line(Vector2(x0, 62), Vector2(x1, 62), Color(0.0, 0.0, 0.0), 16.0)
	ci.draw_line(Vector2(x0 + 2, 62), Vector2(x1 - 2, 62), Color(0.24, 0.23, 0.225), 11.0)
	if _mastered > 0.0:
		ci.draw_line(Vector2(x0 + 2, 62), Vector2(lerpf(x0 + 2, x1 - 2, _mastered), 62), Color(0.95, 0.55, 0.22), 11.0)
	ci.draw_string(Kit.title_font(), Vector2(x0, 96), _to_next, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.87, 0.85, 0.8))


## Its numbers, as rows of nails driven in: iron where it is strong.
func _draw_bars() -> void:
	var w: Dictionary = Weapons.get_weapon(shown)
	for i in BARS.size():
		var at := Vector2((i % 2) * 290.0, (i / 2) * 41.0 + 6.0)
		_bars.draw_string(Kit.title_font(), at + Vector2(0, 22), BARS[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Kit.ASH)
		var value: int = int(w.bars.get(BARS[i][0], 0))
		for k in 5:
			var c: Vector2 = at + Vector2(140 + k * 25, 15)
			var nail := PackedVector2Array([c + Vector2(-4, -11), c + Vector2(6, -9), c + Vector2(4, 11), c + Vector2(-6, 9)])
			if k < value:
				_bars.draw_colored_polygon(nail, Color(0.79, 0.74, 0.65).darkened(0.05 * (4 - k)))
				_bars.draw_line(nail[0], nail[3], Color(0.95, 0.92, 0.85), 1.4, true)
				_bars.draw_line(nail[1], nail[2], Color(0.33, 0.3, 0.26), 2.0, true)
			else:
				_bars.draw_colored_polygon(nail, Color(0.09, 0.088, 0.092))
				nail.append(nail[0])
				_bars.draw_polyline(nail, Color(0.29, 0.28, 0.27), 1.0, true)


# ============================ CHARMS ============================
func _build_charm_view(body: Control) -> void:
	_charm_view = VBoxContainer.new()
	_charm_view.name = "CharmView"
	_charm_view.position = Vector2(500, 0)
	_charm_view.custom_minimum_size = Vector2(1200, 0)
	_charm_view.add_theme_constant_override("separation", 10)
	_charm_view.visible = false
	body.add_child(_charm_view)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 30)
	_charm_view.add_child(top)
	var head := Kit.label("Charms", 48, Kit.PAPER)
	head.add_theme_font_override("font", Gothic.font(2))
	top.add_child(head)
	_charm_worn = Kit.label("", 23, GOLD)
	_charm_worn.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(_charm_worn)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	_charm_view.add_child(grid)
	for id in Charms.ORDER:
		var b := Button.new()
		b.name = "Charm_" + id
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(184, 244)
		b.clip_text = true
		for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			var e := StyleBoxEmpty.new()
			e.content_margin_top = 190
			b.add_theme_stylebox_override(s, e)
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_color_override("font_color", Color(0.82, 0.795, 0.75))
		b.add_theme_color_override("font_disabled_color", Color(0.52, 0.505, 0.485))
		for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, Color(1.0, 0.96, 0.9))
		var hole := Control.new()     # its niche
		hole.position = Vector2(20, 0)
		hole.size = Vector2(144, 194)
		hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hole.show_behind_parent = true
		b.add_child(hole)
		var frame: Node2D = Kit.frame(hole, {"shape": 1, "wall": 11.0, "sharp": 0.95, "seed": float(absi(hash(id)) % 89) / 89.0, "fill": Color(0.045, 0.045, 0.05, 0.96)})
		b.draw.connect(func():
			var hot: float = 1.0 if b.has_focus() else (0.55 if b.button_pressed else 0.0)
			Kit.frame_hot(frame, hot)
			var dim: float = 0.09 if b.disabled else (1.05 if hot > 0.0 else 0.8)
			Kit.draw_prop(b, "Charm_" + id, Vector2(92, 112), 2.3, Color(dim, dim, dim))
			if b.disabled:
				Kit.padlock(b, Vector2(92, 118), 12.0, Color(0.56, 0.53, 0.48))
			if b.button_pressed:
				Kit.candle(b, Vector2(152, 192), 32.0, true, 0.0, 0.3)
			if b.has_focus():
				Gothic.hairline(b, Vector2(4, 238), Vector2(180, 238), Color(0.86, 0.5, 0.26), 2.0))
		b.toggled.connect(func(on: bool): _toggle_charm(id, on))
		b.mouse_entered.connect(func():
			b.grab_focus()
			_describe_charm(id))
		b.focus_entered.connect(func():
			Kit.play(b, "ui_move", -12.0)
			_describe_charm(id))
		grid.add_child(b)
		_charm_buttons[id] = b
	_charm_text = Kit.label("", 25, Kit.PAPER, true)
	_charm_text.custom_minimum_size = Vector2(1180, 90)
	_charm_view.add_child(_charm_text)


func _show_charms() -> void:
	_row_of_buttons.position.y = 716
	_tree.visible = false
	_detail.visible = false
	_stage.visible = false
	_charm_view.visible = true
	_equip.visible = false
	_train.visible = false
	_refresh_charms()
	_charm_text.text = "Wear up to %d charms with any weapon.  Slay a boss to earn his charm." % Charms.SLOTS


func _refresh_charms() -> void:
	var progress: Node = _progress()
	var worn: Array = progress.charms
	for id in _charm_buttons:
		var b: Button = _charm_buttons[id]
		var c: Dictionary = Charms.get_charm(id)
		var open: bool = Charms.is_unlocked(id, progress)
		b.disabled = not open
		b.text = c.name if open else "?  ?  ?"
		b.set_pressed_no_signal(id in worn)
		b.queue_redraw()
	var names: Array = []
	for id in worn:
		names.append(Charms.get_charm(str(id)).get("name", id))
	_charm_worn.text = "Worn (%d/%d):  %s" % [worn.size(), Charms.SLOTS, ", ".join(names) if not names.is_empty() else "none"]
	(_charms_button.get_node("Below") as Label).text = "%d / %d worn" % [worn.size(), Charms.SLOTS]


func _describe_charm(id: String) -> void:
	var c: Dictionary = Charms.get_charm(id)
	if Charms.is_unlocked(id, _progress()):
		_charm_text.text = "%s:  %s" % [c.name, c.text]
	else:
		var boss_name: String = c.boss.get_file().get_basename().replace("_arena", "").capitalize()
		_charm_text.text = "Locked.  Slay the %s to earn this charm." % boss_name



func _toggle_charm(id: String, on: bool) -> void:
	var progress: Node = _progress()
	var worn: Array = progress.charms.duplicate()
	var sfx: Node = get_node_or_null("/root/Sfx")
	if on and not id in worn:
		if worn.size() >= Charms.SLOTS:
			_charm_text.text = "You can only wear %d charms. Take one off first." % Charms.SLOTS
			if sfx != null:
				sfx.play("swing", -8.0, 0.0, 0.6)
		else:
			worn.append(id)
			if sfx != null:
				sfx.play("glint", -6.0, 0.0, 1.1)
	elif not on:
		worn.erase(id)
	progress.charms = worn
	progress.save_progress()
	_refresh_charms()
	_describe_charm(id)


## TRAIN: equip the weapon shown and go practise on a dummy (levels/training.gd).
const TRAINING_ARENA: String = "res://levels/warden_arena.tscn"

func train() -> void:
	equip(shown)
	var run: Node = get_node_or_null("/root/Run")
	if run != null:
		run.pick_training()
	get_tree().change_scene_to_file(TRAINING_ARENA)
