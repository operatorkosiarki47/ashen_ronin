extends VBoxContainer
## THE CHARACTER MENU: choose the weapon the Ashen Ronin carries.
## Left: every weapon. Right: the chosen one drawn, its playstyle, its
## numbers as bars, and its special rules. "Equip" saves it to this game file
## (Progress.weapon). Weapons live in player/weapons.gd.

signal closed

const Weapons = preload("res://player/weapons.gd")
const WeaponArt = preload("res://player/weapon_art.gd")
const GOLD := Color(0.95, 0.8, 0.5)
const DIM := Color(0.72, 0.68, 0.64)
const BARS := [["damage", "Damage"], ["speed", "Speed"], ["reach", "Reach"], ["posture", "Stance break"], ["defence", "Deflect"], ["mobility", "Mobility"]]

var shown: String = Weapons.DEFAULT
var _list: VBoxContainer
var _buttons: Dictionary = {}
var _name: Label
var _kind: Label
var _blurb: Label
var _bars: Control
var _rules: VBoxContainer
var _equip: Button
var _art: Node2D
var _back: Button


func _ready() -> void:
	name = "CharacterPanel"
	custom_minimum_size = Vector2(980, 0)
	add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "CHARACTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	add_child(title)
	var sub := Label.new()
	sub.text = "Choose your weapon. Each one is a different way to fight."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = DIM
	add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	add_child(row)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(260, 0)
	_list.add_theme_constant_override("separation", 6)
	row.add_child(_list)
	for id in Weapons.ORDER:
		var w: Dictionary = Weapons.get_weapon(id)
		var b := Button.new()
		b.name = "Weapon_" + id
		b.custom_minimum_size = Vector2(0, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "  %s\n  %s" % [w.name, w.kind]
		b.pressed.connect(func(): _show(id))
		b.focus_entered.connect(func(): _show(id))
		b.mouse_entered.connect(func(): _show(id))
		_list.add_child(b)
		_buttons[id] = b
	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(680, 0)
	detail.add_theme_constant_override("separation", 8)
	row.add_child(detail)
	var top := HBoxContainer.new()
	detail.add_child(top)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 34)
	_name.add_theme_color_override("font_color", GOLD)
	names.add_child(_name)
	_kind = Label.new()
	_kind.modulate = DIM
	names.add_child(_kind)
	# The weapon itself, drawn big.
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(300, 70)
	top.add_child(stage)
	_art = WeaponArt.new()
	_art.position = Vector2(20, 50)
	_art.rotation = -0.12
	_art.scale = Vector2(1.25, 1.25)
	stage.add_child(_art)
	_blurb = Label.new()
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.custom_minimum_size = Vector2(660, 0)
	detail.add_child(_blurb)
	_bars = Control.new()
	_bars.custom_minimum_size = Vector2(660, 78)
	_bars.draw.connect(_draw_bars)
	detail.add_child(_bars)
	_rules = VBoxContainer.new()
	_rules.add_theme_constant_override("separation", 4)
	detail.add_child(_rules)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	add_child(buttons)
	_equip = Button.new()
	_equip.name = "EquipButton"
	_equip.custom_minimum_size = Vector2(0, 44)
	_equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip.pressed.connect(func(): equip(shown))
	buttons.add_child(_equip)
	_back = Button.new()
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(180, 44)
	_back.pressed.connect(close)
	buttons.add_child(_back)
	visible = false


func open() -> void:
	visible = true
	shown = _progress().weapon
	_show(shown)
	_buttons.get(shown, _buttons[Weapons.DEFAULT]).grab_focus()


func close() -> void:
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
	shown = id
	var w: Dictionary = Weapons.get_weapon(id)
	var equipped: String = _progress().weapon
	_name.text = w.name
	_kind.text = w.kind + ("   ·   EQUIPPED" if id == equipped else "")
	_blurb.text = w.blurb
	for child in _rules.get_children():
		child.queue_free()
	for rule in w.rules:
		var l := Label.new()
		l.text = "•  " + rule
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(660, 0)
		l.add_theme_font_size_override("font_size", 15)
		_rules.add_child(l)
	_art.kind = w.look.kind
	_art.reach = minf(float(w.reach), 200.0)
	_art.queue_redraw()
	_bars.queue_redraw()
	_equip.text = "Equipped" if id == equipped else "Equip %s" % w.name
	_equip.disabled = id == equipped
	for key in _buttons:
		var b: Button = _buttons[key]
		b.modulate = Color(1.0, 0.9, 0.65) if key == equipped else Color.WHITE


func _draw_bars() -> void:
	var w: Dictionary = Weapons.get_weapon(shown)
	var font: Font = _bars.get_theme_font("font")
	for i in BARS.size():
		var col: int = i % 2
		var line: int = i / 2
		var at := Vector2(col * 335.0, line * 26.0)
		_bars.draw_string(font, at + Vector2(0, 16), BARS[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
		var value: int = int(w.bars.get(BARS[i][0], 0))
		for k in 5:
			var r := Rect2(at + Vector2(130 + k * 36, 5), Vector2(30, 12))
			_bars.draw_rect(r, GOLD if k < value else Color(0.25, 0.22, 0.2))
