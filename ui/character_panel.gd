extends VBoxContainer
## THE CHARACTER MENU: choose the weapon the Ashen Ronin carries.
## Left: every weapon. Right: the chosen one drawn, its playstyle, its
## numbers as bars, and its special rules. "Equip" saves it to this game file
## (Progress.weapon). Weapons live in player/weapons.gd.

signal closed

const Weapons = preload("res://player/weapons.gd")
const WeaponArt = preload("res://player/weapon_art.gd")
const Charms = preload("res://player/charms.gd")
const GOLD := Color(0.95, 0.8, 0.5)
const DIM := Color(0.72, 0.68, 0.64)
const BARS := [["damage", "Damage"], ["speed", "Speed"], ["reach", "Reach"], ["posture", "Stance break"], ["defence", "Deflect"], ["mobility", "Mobility"]]

var shown: String = Weapons.DEFAULT
var _list: VBoxContainer
var _buttons: Dictionary = {}
var _name: Label
var _kind: Label
var _mastery: Label
var _next_perk: String = ""
var _blurb: Label
var _bars: Control
var _rules: VBoxContainer
var _equip: Button
var _art: Node2D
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
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	_list.add_child(spacer)
	_charms_button = Button.new()
	_charms_button.name = "CharmsButton"
	_charms_button.custom_minimum_size = Vector2(0, 56)
	_charms_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_charms_button.pressed.connect(_show_charms)
	_charms_button.focus_entered.connect(_show_charms)
	_list.add_child(_charms_button)
	var detail := VBoxContainer.new()
	_detail = detail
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
	_mastery = Label.new()
	_mastery.name = "Mastery"
	_mastery.add_theme_font_size_override("font_size", 15)
	_mastery.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))
	names.add_child(_mastery)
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
	_build_charm_view(row)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	add_child(buttons)
	_equip = Button.new()
	_equip.name = "EquipButton"
	_equip.custom_minimum_size = Vector2(0, 44)
	_equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip.pressed.connect(func(): equip(shown))
	buttons.add_child(_equip)
	_train = Button.new()
	_train.name = "TrainButton"
	_train.text = "Train with it"
	_train.custom_minimum_size = Vector2(220, 44)
	_train.pressed.connect(train)
	buttons.add_child(_train)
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
	_refresh_charms()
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
	_detail.visible = true
	_charm_view.visible = false
	_equip.visible = true
	_train.visible = true
	var w: Dictionary = Weapons.get_weapon(id)
	var equipped: String = _progress().weapon
	_name.text = w.name
	_kind.text = w.kind + ("   ·   EQUIPPED" if id == equipped else "")
	var W = load("res://player/weapons.gd")
	var xp: int = int(_progress().mastery.get(id, 0))
	var lvl: int = W.mastery_level(xp)
	_mastery.text = "Mastery %d  ·  %s  ·  %s" % [lvl, W.MASTERY_PERKS[lvl][0], "MASTERED" if lvl >= W.MASTERY_MAX else "%d / %d xp" % [xp, W.MASTERY_XP[lvl + 1]]]
	_next_perk = "" if lvl >= W.MASTERY_MAX else "Next mastery level:  %s" % W.MASTERY_PERKS[lvl + 1][1]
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
	if w.has("art"):
		var q := Label.new()
		var settings: Node = get_node_or_null("/root/Settings")
		var key: String = settings.key_short("skill") if settings != null and settings.has_method("key_short") else "Q"
		q.text = "[%s]  %s:  %s  (every %ds)" % [key, w.art.name.to_upper(), w.art.text, int(w.art.cooldown)]
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.custom_minimum_size = Vector2(660, 0)
		q.add_theme_font_size_override("font_size", 15)
		q.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))
		_rules.add_child(q)
	if _next_perk != "":
		var np := Label.new()
		np.text = _next_perk
		np.add_theme_font_size_override("font_size", 14)
		np.modulate = DIM
		_rules.add_child(np)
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


# ============================ CHARMS ============================
func _build_charm_view(row: HBoxContainer) -> void:
	_charm_view = VBoxContainer.new()
	_charm_view.name = "CharmView"
	_charm_view.custom_minimum_size = Vector2(680, 0)
	_charm_view.add_theme_constant_override("separation", 10)
	_charm_view.visible = false
	row.add_child(_charm_view)
	var head := Label.new()
	head.text = "Charms"
	head.add_theme_font_size_override("font_size", 34)
	head.add_theme_color_override("font_color", GOLD)
	_charm_view.add_child(head)
	_charm_worn = Label.new()
	_charm_worn.modulate = DIM
	_charm_view.add_child(_charm_worn)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_charm_view.add_child(grid)
	for id in Charms.ORDER:
		var b := Button.new()
		b.name = "Charm_" + id
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(220, 46)
		b.toggled.connect(func(on: bool): _toggle_charm(id, on))
		b.mouse_entered.connect(func(): _describe_charm(id))
		b.focus_entered.connect(func(): _describe_charm(id))
		grid.add_child(b)
		_charm_buttons[id] = b
	_charm_text = Label.new()
	_charm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_charm_text.custom_minimum_size = Vector2(660, 60)
	_charm_view.add_child(_charm_text)


func _show_charms() -> void:
	_detail.visible = false
	_charm_view.visible = true
	_equip.visible = false
	_train.visible = false
	_refresh_charms()
	_charm_text.text = "Wear up to %d charms with any weapon. Slay a boss to earn his charm." % Charms.SLOTS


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
		b.modulate = Color(1.0, 0.9, 0.6) if id in worn else Color.WHITE
	var names: Array = []
	for id in worn:
		names.append(Charms.get_charm(str(id)).get("name", id))
	_charm_worn.text = "Worn (%d/%d):  %s" % [worn.size(), Charms.SLOTS, ", ".join(names) if not names.is_empty() else "none"]
	_charms_button.text = "  Charms\n  %d / %d worn" % [worn.size(), Charms.SLOTS]


func _describe_charm(id: String) -> void:
	var c: Dictionary = Charms.get_charm(id)
	if Charms.is_unlocked(id, _progress()):
		_charm_text.text = "%s:  %s" % [c.name, c.text]
	else:
		var boss_name: String = c.boss.get_file().get_basename().replace("_arena", "").capitalize()
		_charm_text.text = "Locked. Slay the %s to earn this charm." % boss_name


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
