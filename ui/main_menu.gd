extends Control
## The MAIN MENU: the first thing you see. Choose a fight, change settings, quit.
## (Project Settings > Application > Run > Main Scene points here.)
##
## THE LADDER: the bosses are listed from EASIEST to HARDEST. At the start
## only the first is open; beating a boss unlocks the next one. What you've
## beaten is saved by the Progress autoload (effects/progress.gd).
##
## The boss cards are built from the FIGHTS list below. Each line:
##   [name, where the fight takes place, arena scene, potions, difficulty 1-5]
## No hints about HOW a boss fights: you find out in the fight.

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const WARDEN_ARENA: String = "res://levels/warden_arena.tscn"
const ARCHER_ARENA: String = "res://levels/archer_arena.tscn"

const FIGHTS: Array = [
	["THE IRON WARDEN", "the Molten Keep", WARDEN_ARENA, 3, 1],
	["THE HOOK JAILER", "the Oubliette", "res://levels/jailer_arena.tscn", 3, 1],
	["THE STONE RHINO", "the Quarry", "res://levels/rhino_arena.tscn", 3, 2],
	["THE WIND ARCHER", "the Ruins", ARCHER_ARENA, 3, 2],
	["THE MIRROR DUELIST", "the Cathedral", "res://levels/duelist_arena.tscn", 3, 3],
	["THE BLOOD MONK", "the Crimson Shrine", "res://levels/monk_arena.tscn", 3, 3],
	["THE FROST WIDOW", "the Frozen Lake", "res://levels/widow_arena.tscn", 3, 3],
	["THE STORM SHAMAN", "the Stone Henge", "res://levels/shaman_arena.tscn", 3, 4],
	["THE GRAVE REAPER", "the Crypt", "res://levels/reaper_arena.tscn", 3, 4],
	["THE VEILED FOX", "the Dead Forest", "res://levels/fox_arena.tscn", 3, 5],
	["THE BELL TOLLER", "the Belfry", "res://levels/toller_arena.tscn", 3, 5],
]

## THE SECRET FIGHT: not on the ladder. It opens once every boss has fallen on HARD.
const SECRET_FIGHT: Array = ["THE HOLLOW RONIN", "the Ashen Peak", "res://levels/ronin_arena.tscn", 3, 5]
const AchievementList = preload("res://effects/achievements.gd")

const BossCardScript = preload("res://ui/boss_card.gd")

@onready var buttons: VBoxContainer = $Center/Box/Buttons
@onready var fights: GridContainer = $Center/Box/Buttons/Fights
@onready var settings_button: Button = $Center/Box/Buttons/Row/SettingsButton
@onready var quit_button: Button = $Center/Box/Buttons/Row/QuitButton
@onready var settings_panel: VBoxContainer = $Center/Box/SettingsPanel

var fight_buttons: Dictionary = {}   # arena scene -> its card
var warden_button: Button
var archer_button: Button
var scout: Label          # the line under the boss's name (where, how many potions)
var scout_name: Label     # ...and the boss's name above it
var path_strip: Control   # "THE PATH: 3 / 11 SLAIN" with a diamond per boss
var hard_toggle: CheckButton   # HARD MODE: fight the bosses you've beaten, harder
var rush_button: Button        # BOSS RUSH: all eleven in a row (opens once all are slain)
var hard_mode: bool = false


func _ready() -> void:
	_add_atmosphere()
	_add_skyline()
	_add_scout_note()
	_add_divider()
	_add_path_strip()
	var sfx_node: Node = get_node_or_null("/root/Sfx")
	if sfx_node != null and sfx_node.has_method("stop_ambience"):
		sfx_node.stop_ambience(0.3)
	# Coming back from a fight: make sure nothing is still frozen.
	get_tree().paused = false
	Engine.time_scale = 1.0
	var music: Node = get_node_or_null("/root/Music")
	if music != null and music.current != "menu":
		music.play_theme("menu")
	for i in FIGHTS.size():
		var fight: Array = FIGHTS[i]
		var card = BossCardScript.new()
		card.rank = i + 1
		card.fight_name = fight[0]
		card.description = fight[1].capitalize()   # where the fight takes place
		card.difficulty = fight[4]
		card.custom_minimum_size = Vector2(0, 66)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(func(): _on_card_pressed(i))
		card.focus_entered.connect(func(): _show_scout(i))
		card.mouse_entered.connect(func(): _show_scout(i))
		fights.add_child(card)
		fight_buttons[fight[2]] = card
	_add_mode_buttons()
	_add_modifier_panel()
	_add_achievement_panel()
	_add_character_panel()
	_style_bottom_row()
	_add_secret_card()
	warden_button = fight_buttons[WARDEN_ARENA]
	archer_button = fight_buttons[ARCHER_ARENA]
	refresh()
	_progress().changed.connect(refresh)
	settings_button.pressed.connect(func():
		buttons.visible = false
		path_strip.visible = false
		settings_panel.open())
	settings_panel.closed.connect(func():
		buttons.visible = true
		path_strip.visible = true
		settings_button.grab_focus())
	settings_panel.visible = false
	quit_button.pressed.connect(func(): get_tree().quit())
	_add_file_button()
	var hint_label: Node = get_node_or_null("Controls")
	var settings: Node = get_node_or_null("/root/Settings")
	if hint_label != null and settings != null and settings.has_method("controls_hint"):
		hint_label.text = settings.controls_hint()
	if hint_label is Label:
		# under the buttons (it hides with them when a panel opens), never over them
		hint_label.reparent(buttons, false)
		hint_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		hint_label.size_flags_horizontal = Control.SIZE_FILL
		hint_label.add_theme_font_size_override("font_size", 15)
	settings_panel.closed.connect(func():
		if hint_label != null and settings != null and settings.has_method("controls_hint"):
			hint_label.text = settings.controls_hint())
	next_card().grab_focus()


## The Progress autoload (looked up by path, so this script also works when
## a test loads it before the autoloads exist).
static func _progress() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Progress")


## Is fight number `index` open? Always: every boss can be fought, in any
## order. (The CHALLENGES are what you unlock: a boss's hard mode once you
## beat him, modifiers once you beat him, the rush once all eleven fall.)
static func is_unlocked(_index: int) -> bool:
	return true


## The fight that comes after `arena` on the ladder ([] if it's the last).
static func next_fight_after(arena: String) -> Array:
	for i in FIGHTS.size() - 1:
		if FIGHTS[i][2] == arena:
			return FIGHTS[i + 1]
	return []


static func boss_count() -> int:
	return FIGHTS.size()


static func slain_count() -> int:
	var n := 0
	for i in boss_count():
		if _progress().is_defeated(FIGHTS[i][2]):
			n += 1
	return n


## Give every card the right state (locked / next / open / slain).
## HARD MODE view: only the bosses you've beaten are open; slain = beaten on hard.
func refresh() -> void:
	var next_marked := false
	if hard_toggle != null:
		hard_toggle.visible = slain_count() > 0
		if not hard_toggle.visible:
			hard_mode = false
			hard_toggle.set_pressed_no_signal(false)
	if modifier_button != null:
		_refresh_mods()
	if rush_button != null:
		rush_button.disabled = slain_count() < boss_count()
		rush_button.text = "Boss Rush" if not rush_button.disabled else "Boss Rush  (locked)"
	fights.modulate = Color(1.0, 0.78, 0.74) if hard_mode else Color.WHITE
	for i in FIGHTS.size():
		var fight: Array = FIGHTS[i]
		var card = fight_buttons[fight[2]]
		card.description = _card_line(fight)
		card.reveal = false
		if hard_mode:
			if not _progress().is_defeated(fight[2]):
				card.reveal = is_unlocked(i)
				card.locked_hint = "Beat it on normal first"
				card.set_state(BossCardScript.State.LOCKED)
			elif _progress().is_defeated_hard(fight[2]):
				card.set_state(BossCardScript.State.SLAIN)
			else:
				card.set_state(BossCardScript.State.OPEN)
			continue
		if _progress().is_defeated(fight[2]):
			card.set_state(BossCardScript.State.SLAIN)
		elif not next_marked:
			next_marked = true
			card.set_state(BossCardScript.State.NEXT)
		else:
			card.set_state(BossCardScript.State.OPEN)
	if path_strip != null:
		path_strip.queue_redraw()


## The card to start on: the next boss to beat (or the first, if all are slain).
func next_card() -> Button:
	for fight in FIGHTS:
		if fight_buttons[fight[2]].state == BossCardScript.State.NEXT:
			return fight_buttons[fight[2]]
	return warden_button


func _on_card_pressed(index: int) -> void:
	var card = fight_buttons[FIGHTS[index][2]]
	if card.is_locked():
		card.refuse()
		get_node("/root/Sfx").play("chain", -8.0, 0.05, 0.7)   # a dull clank: locked
		_show_scout(index)
		return
	get_node("/root/Run").pick_fight(hard_mode)
	start(FIGHTS[index][2])


## The panel under the cards: the boss's name, where you fight him, and how many potions you get.
func _show_scout(index: int) -> void:
	var fight: Array = FIGHTS[index]
	if hard_mode and is_unlocked(index) and not _progress().is_defeated(fight[2]):
		scout_name.text = fight[0] + "   —   HARD"
		scout_name.add_theme_color_override("font_color", Color(0.8, 0.45, 0.4))
		scout.text = "Beat it on normal first: then its hard version opens."
		return
	if not is_unlocked(index):
		scout_name.text = "LOCKED"
		scout_name.add_theme_color_override("font_color", Color(0.5, 0.47, 0.45))
		scout.text = "Defeat %s to face what waits here." % FIGHTS[index - 1][0]
		return
	if hard_mode:
		scout_name.text = fight[0] + "   —   HARD" + ("  ·  SLAIN" if _progress().is_defeated_hard(fight[2]) else "")
		scout_name.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	else:
		scout_name.text = fight[0] + ("   —   SLAIN" if _progress().is_defeated(fight[2]) else "")
		scout_name.add_theme_color_override("font_color", Color(0.95, 0.8, 0.52))
	scout.text = _scout_text(fight)


## Under the name: where the fight takes place, and how many potions you get.
func _scout_text(fight: Array) -> String:
	var potions: int = fight[3]
	var text: String = "Fought in %s.   %d %s for this fight." % [fight[1], potions, "potion" if potions == 1 else "potions"]
	var best: Dictionary = _progress().record(fight[2], hard_mode)
	if not best.is_empty():
		text += "   Best: %s, rank %s." % [_progress().format_time(float(best.time)), best.rank]
	var trial: Array = (load("res://player/weapons.gd") as GDScript).trial_for(fight[2])
	if not trial.is_empty():
		var wname: String = (load("res://player/weapons.gd") as GDScript).get_weapon(trial[0]).name
		if fight[2] in _progress().totals.get("trials", []):
			text += "\nWeapon trial done:  \u201C%s\u201D" % trial[1]
		else:
			text += "\nWeapon trial:  beat him with the %s to earn \u201C%s\u201D." % [wname, trial[1]]
	if hard_mode:
		text += "\nHard: faster attacks, a tougher foe that hits harder."
	return text


## The card's second line: where, and your best result.
func _card_line(fight: Array) -> String:
	var line: String = fight[1].capitalize()
	var best: Dictionary = _progress().record(fight[2], hard_mode)
	if not best.is_empty():
		line += "   ·   %s  %s" % [_progress().format_time(float(best.time)), best.rank]
	if fight[2] in _progress().totals.get("trials", []):
		line += "   ⚔"
	return line


## The panel under the cards: a framed box with the boss's name
## and where you fight him.
func _add_scout_note() -> void:
	var panel := PanelContainer.new()
	panel.name = "ScoutPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.035, 0.035, 0.85)
	style.border_color = Color(0.42, 0.3, 0.18)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.border_color = Color(0.55, 0.12, 0.08)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(0, 58)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	panel.add_child(col)
	scout_name = Label.new()
	scout_name.name = "ScoutName"
	scout_name.add_theme_font_size_override("font_size", 18)
	col.add_child(scout_name)
	scout = Label.new()
	scout.name = "Scout"
	scout.add_theme_color_override("font_color", Color(0.85, 0.6, 0.45))
	scout.add_theme_font_size_override("font_size", 16)
	col.add_child(scout)
	buttons.add_child(panel)
	buttons.move_child(panel, fights.get_index() + 1)


## Under the title: one diamond per boss, filled red for each one slain,
## and the count. Your journey at a glance.
func _add_path_strip() -> void:
	path_strip = Control.new()
	path_strip.name = "PathStrip"
	path_strip.custom_minimum_size = Vector2(0, 30)
	path_strip.draw.connect(func():
		var font: Font = path_strip.get_theme_font("font")
		var n: int = boss_count()
		var slain: int = slain_count()
		var w: float = path_strip.size.x
		var gap: float = 30.0
		var x0: float = w * 0.5 - gap * (n - 1) * 0.5
		var y: float = 11.0
		path_strip.draw_line(Vector2(x0, y), Vector2(x0 + gap * (n - 1), y), Color(0.35, 0.27, 0.18), 1.0)
		for i in n:
			var c := Vector2(x0 + gap * i, y)
			var r: float = 6.0
			var d := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
			if _progress().is_defeated(FIGHTS[i][2]):
				path_strip.draw_colored_polygon(d, Color(0.8, 0.14, 0.1))
				path_strip.draw_polyline(d + PackedVector2Array([d[0]]), Color(0.95, 0.75, 0.45), 1.0)
			elif is_unlocked(i):
				path_strip.draw_colored_polygon(d, Color(0.08, 0.06, 0.05))
				path_strip.draw_polyline(d + PackedVector2Array([d[0]]), Color(0.95, 0.78, 0.5), 1.5)
			else:
				path_strip.draw_colored_polygon(d, Color(0.06, 0.055, 0.055))
				path_strip.draw_polyline(d + PackedVector2Array([d[0]]), Color(0.3, 0.27, 0.25), 1.0)
		var label: String = "ALL ELEVEN HAVE FALLEN" if slain == n else "%d / %d SLAIN" % [slain, n]
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		path_strip.draw_string(font, Vector2(w * 0.5 - tw * 0.5, 30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.62, 0.45) if slain < n else Color(1.0, 0.82, 0.4)))
	var box: VBoxContainer = buttons.get_parent()
	box.add_child(path_strip)
	box.move_child(path_strip, $Center/Box/Subtitle.get_index() + 1)


## A silhouette of ruins along the bottom: towers, a bell tower, a gate,
## dead trees. Drawn once, in two layers (the far one paler, in the mist).
func _add_skyline() -> void:
	var size: Vector2 = get_viewport_rect().size
	var sky := Control.new()
	sky.name = "Skyline"
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.draw.connect(func():
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		# A red glow on the horizon, so the black ruins stand out against it.
		sky.draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.4), Vector2(size.x, size.y * 0.4), Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([Color(0.3, 0.06, 0.04, 0.0), Color(0.3, 0.06, 0.04, 0.0), Color(0.34, 0.08, 0.05, 0.75), Color(0.34, 0.08, 0.05, 0.75)]))
		for layer in 2:
			var base_y: float = size.y - (90.0 if layer == 0 else 40.0)
			var color := Color(0.1, 0.05, 0.05) if layer == 0 else Color(0.03, 0.02, 0.025)
			var pts := PackedVector2Array([Vector2(0, size.y)])
			var x: float = 0.0
			while x < size.x:
				var w: float = rng.randf_range(40, 120)
				var h: float = rng.randf_range(10, 60)
				if rng.randf() < 0.22:
					h = rng.randf_range(120, 230)   # a tower
					pts.append(Vector2(x, base_y - h * 0.4))
					pts.append(Vector2(x + w * 0.2, base_y - h))
					pts.append(Vector2(x + w * 0.5, base_y - h - 40))   # its spire
					pts.append(Vector2(x + w * 0.8, base_y - h))
				else:
					pts.append(Vector2(x, base_y - h))
					pts.append(Vector2(x + w * 0.5, base_y - h - rng.randf_range(-8, 14)))
				x += w
				pts.append(Vector2(x, base_y - rng.randf_range(0, 30)))
			pts.append(Vector2(size.x, size.y))
			sky.draw_colored_polygon(pts, color)
		# The bell tower.
		var bx: float = size.x * 0.93
		var by: float = size.y - 60.0
		sky.draw_rect(Rect2(bx - 40, by - 300, 80, 300), Color(0.035, 0.03, 0.035))
		sky.draw_colored_polygon(PackedVector2Array([Vector2(bx - 52, by - 300), Vector2(bx, by - 380), Vector2(bx + 52, by - 300)]), Color(0.035, 0.03, 0.035))
		# A dead tree on the left.
		var tx: float = size.x * 0.05
		var ty: float = size.y - 60.0
		sky.draw_line(Vector2(tx, ty), Vector2(tx + 6, ty - 170), Color(0.035, 0.03, 0.035), 9.0)
		for b in [[-150, -0.9, 70.0], [-120, 0.7, 60.0], [-90, -0.5, 50.0], [-160, 0.3, 40.0]]:
			var from := Vector2(tx + 4, ty + b[0])
			sky.draw_line(from, from + Vector2(sin(b[1]) * b[2], -cos(b[1]) * b[2] * 0.6), Color(0.035, 0.03, 0.035), 4.0))
	add_child(sky)
	move_child(sky, 4)   # in front of the floor strip, behind the buttons


## A thin gold line with a small diamond under the title.
func _add_divider() -> void:
	var line := Control.new()
	line.custom_minimum_size = Vector2(0, 14)
	line.draw.connect(func():
		var w: float = line.size.x
		var y: float = 7.0
		var gold := Color(0.7, 0.55, 0.32, 0.8)
		line.draw_line(Vector2(w * 0.2, y), Vector2(w * 0.46, y), gold, 1.5)
		line.draw_line(Vector2(w * 0.54, y), Vector2(w * 0.8, y), gold, 1.5)
		line.draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5, y - 6), Vector2(w * 0.5 + 6, y), Vector2(w * 0.5, y + 6), Vector2(w * 0.5 - 6, y)]), Color(0.75, 0.15, 0.1)))
	var box: VBoxContainer = buttons.get_parent()
	box.add_child(line)
	box.move_child(line, 1)


## Load a level, replacing this menu.
func start(level_path: String) -> void:
	get_node("/root/Sfx").play("deflect", -4.0, 0.0, 0.8)   # a ringing blade as you set out
	get_tree().change_scene_to_file(level_path)


## Any menu can send you back here with: MainMenu.go_to_menu(get_tree())
static func go_to_menu(tree: SceneTree) -> void:
	tree.paused = false
	Engine.time_scale = 1.0
	tree.change_scene_to_file(MAIN_MENU)


## The menu's gloom: a pale moon, embers rising from below, and the same
## vignette and grain as the arenas.
func _add_atmosphere() -> void:
	var size: Vector2 = get_viewport_rect().size
	var moon := TextureRect.new()
	moon.texture = FlickerLight.soft_texture()
	moon.modulate = Color(0.75, 0.78, 0.9, 0.35)
	moon.position = Vector2(size.x * 0.72, size.y * 0.04)
	moon.size = Vector2(260, 260)
	moon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moon)
	move_child(moon, 1)
	var embers := CPUParticles2D.new()
	embers.position = Vector2(size.x * 0.5, size.y + 10)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(size.x * 0.6, 10)
	embers.amount = 60
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.direction = Vector2(0.1, -1)
	embers.spread = 20.0
	embers.gravity = Vector2.ZERO
	embers.initial_velocity_min = 40.0
	embers.initial_velocity_max = 90.0
	embers.scale_amount_min = 1.5
	embers.scale_amount_max = 3.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(1, 0.5, 0.15, 0), Color(1, 0.45, 0.12, 0.9), Color(0.7, 0.15, 0.05, 0)])
	embers.color_ramp = ramp
	add_child(embers)
	move_child(embers, 2)
	var layer := CanvasLayer.new()
	layer.layer = 4
	var fx := ColorRect.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effects/post_fx.gdshader")
	mat.set_shader_parameter("vignette", 0.35)   # lighter than the arenas: the menu must read clearly
	fx.material = mat
	layer.add_child(fx)
	add_child(layer)
	GameFeel.add_glow(self)


## Next to Settings and Quit: the HARD MODE switch and the BOSS RUSH.
func _add_mode_buttons() -> void:
	var row: HBoxContainer = settings_button.get_parent()
	hard_toggle = CheckButton.new()
	hard_toggle.name = "HardToggle"
	hard_toggle.text = "Hard mode"
	hard_toggle.custom_minimum_size = Vector2(0, 40)
	hard_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hard_toggle.toggled.connect(func(on: bool):
		hard_mode = on
		get_node("/root/Sfx").play("chain" if on else "swing", -8.0, 0.05, 0.8 if on else 1.2)
		refresh())
	hard_toggle.mouse_entered.connect(func():
		scout_name.text = "HARD MODE"
		scout_name.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
		scout.text = "Fight the bosses you've beaten again: faster attacks, more health, harder hits.")
	row.add_child(hard_toggle)
	row.move_child(hard_toggle, 0)
	rush_button = Button.new()
	rush_button.name = "RushButton"
	rush_button.custom_minimum_size = Vector2(0, 40)
	rush_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rush_button.pressed.connect(func():
		get_node("/root/Sfx").play("deflect", -4.0, 0.0, 0.6)
		get_tree().change_scene_to_file(get_node("/root/Run").start_rush()))
	rush_button.mouse_entered.connect(_show_rush_scout)
	rush_button.focus_entered.connect(_show_rush_scout)
	row.add_child(rush_button)
	row.move_child(rush_button, 1)


func _show_rush_scout() -> void:
	scout_name.text = "BOSS RUSH"
	scout_name.add_theme_color_override("font_color", Color(0.95, 0.8, 0.52))
	if slain_count() < boss_count():
		scout.text = "All eleven, one after another. Slay every boss on the ladder to open it."
		return
	var run: Node = get_node("/root/Run")
	scout.text = "All eleven, one after another, 3 potions for each fight. One death ends it."
	var best: Dictionary = _progress().record("rush")
	if not best.is_empty():
		scout.text += "\nBest: %d / %d bosses, %s." % [int(best.bosses), boss_count(), _progress().format_time(float(best.time))]


# ============================ MODIFIERS ============================
var modifier_button: Button
var modifier_panel: VBoxContainer
var _mod_boxes: Dictionary = {}
var _ultimate_box: CheckBox
var _mod_total: Label

## A button in the row, and a panel of switches (effects/run.gd, MODIFIERS).
func _add_modifier_panel() -> void:
	var run: Node = get_node("/root/Run")
	var row: HBoxContainer = settings_button.get_parent()
	modifier_button = Button.new()
	modifier_button.name = "ModifierButton"
	modifier_button.custom_minimum_size = Vector2(0, 40)
	modifier_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(modifier_button)
	row.move_child(modifier_button, 2)
	modifier_panel = VBoxContainer.new()
	modifier_panel.name = "ModifierPanel"
	modifier_panel.custom_minimum_size = Vector2(560, 0)
	modifier_panel.add_theme_constant_override("separation", 8)
	modifier_panel.visible = false
	settings_panel.get_parent().add_child(modifier_panel)
	var title := Label.new()
	title.text = "MODIFIERS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	modifier_panel.add_child(title)
	var sub := Label.new()
	sub.text = "Twists for your next fights. Each one raises your rank."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(0.8, 0.75, 0.7)
	modifier_panel.add_child(sub)
	for key in run.MODIFIERS:
		var m: Array = run.MODIFIERS[key]
		var box := CheckBox.new()
		box.text = "%s   (+%d)   -   %s" % [m[0], m[2], m[1]]
		box.button_pressed = run.has_mod(key)
		box.toggled.connect(func(on: bool):
			run.toggle_mod(key, on)
			_refresh_mods())
		modifier_panel.add_child(box)
		_mod_boxes[key] = box
	_ultimate_box = CheckBox.new()
	_ultimate_box.text = "%s   -   all of them at once   (+%d more)" % [run.ULTIMATE_NAME, run.ULTIMATE_BONUS]
	_ultimate_box.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_ultimate_box.toggled.connect(func(on: bool):
		if on != run.is_ultimate():
			run.set_ultimate(on)
			get_node("/root/Sfx").play("gong" if on else "swing", -8.0, 0.0, 1.0)
		_refresh_mods())
	modifier_panel.add_child(_ultimate_box)
	_mod_total = Label.new()
	_mod_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modifier_panel.add_child(_mod_total)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 40)
	back.pressed.connect(func():
		modifier_panel.visible = false
		buttons.visible = true
		path_strip.visible = true
		modifier_button.grab_focus())
	modifier_panel.add_child(back)
	modifier_button.pressed.connect(func():
		buttons.visible = false
		path_strip.visible = false
		modifier_panel.visible = true
		back.grab_focus())
	modifier_button.mouse_entered.connect(func():
		scout_name.text = "MODIFIERS"
		scout_name.add_theme_color_override("font_color", Color(1.0, 0.6, 0.4))
		scout.text = "No potions, one-hit death, frenzy... pick your poison. Each twist adds to your rank. All at once: %s.\nModifiers only twist the bosses you have already slain." % run.ULTIMATE_NAME)
	_refresh_mods()


func _refresh_mods() -> void:
	var run: Node = get_node("/root/Run")
	for key in _mod_boxes:
		_mod_boxes[key].set_pressed_no_signal(run.has_mod(key))
	_ultimate_box.set_pressed_no_signal(run.is_ultimate())
	var n: int = run.modifiers.size()
	_mod_total.text = "No modifiers." if n == 0 else "%s   ·   +%d rank" % [run.mod_names(), run.mod_bonus()]
	modifier_button.text = "Modifiers" if n == 0 else ("%s" % run.ULTIMATE_NAME if run.is_ultimate() else "Modifiers (%d)" % n)
	modifier_button.modulate = Color(1.0, 0.55, 0.5) if run.is_ultimate() else (Color(1.0, 0.85, 0.7) if n > 0 else Color.WHITE)
	# A challenge: opens once you have slain a boss (and only twists the bosses you've slain).
	modifier_button.disabled = slain_count() == 0
	if modifier_button.disabled:
		modifier_button.text = "Modifiers  (locked)"


# ============================ CHARACTER ============================
var character_button: Button
var character_panel: VBoxContainer

## The Character button (first in the row) and its panel: choose your weapon.
func _add_character_panel() -> void:
	var row: HBoxContainer = settings_button.get_parent()
	character_button = Button.new()
	character_button.name = "CharacterButton"
	character_button.custom_minimum_size = Vector2(0, 40)
	character_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(character_button)
	row.move_child(character_button, 0)
	character_panel = (load("res://ui/character_panel.gd") as GDScript).new()
	settings_panel.get_parent().add_child(character_panel)
	_refresh_character()
	character_button.pressed.connect(func():
		buttons.visible = false
		path_strip.visible = false
		character_panel.open())
	character_panel.closed.connect(func():
		buttons.visible = true
		path_strip.visible = true
		_refresh_character()
		character_button.grab_focus())
	character_button.mouse_entered.connect(func():
		scout_name.text = "CHARACTER"
		scout_name.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
		scout.text = "Choose your weapon: the katana, the great Ōdachi, twin daggers, the yari, or ash sorcery. Each one fights in its own way.")


func _refresh_character() -> void:
	var w: Dictionary = (load("res://player/weapons.gd") as GDScript).get_weapon(_progress().weapon)
	var n: int = _progress().charms.size()
	character_button.text = "Character:  %s%s" % [w.name, ("  +%d" % n) if n > 0 else ""]


# ============================ ACHIEVEMENTS ============================
var achievement_button: Button
var achievement_panel: VBoxContainer
var _achievement_list: VBoxContainer

func _add_achievement_panel() -> void:
	var row: HBoxContainer = settings_button.get_parent()
	achievement_button = Button.new()
	achievement_button.name = "AchievementButton"
	achievement_button.custom_minimum_size = Vector2(0, 40)
	achievement_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(achievement_button)
	row.move_child(achievement_button, 3)
	achievement_panel = VBoxContainer.new()
	achievement_panel.name = "AchievementPanel"
	achievement_panel.custom_minimum_size = Vector2(620, 0)
	achievement_panel.add_theme_constant_override("separation", 8)
	achievement_panel.visible = false
	settings_panel.get_parent().add_child(achievement_panel)
	var title := Label.new()
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	achievement_panel.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	achievement_panel.add_child(scroll)
	_achievement_list = VBoxContainer.new()
	_achievement_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_achievement_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_achievement_list)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 40)
	back.pressed.connect(func():
		achievement_panel.visible = false
		buttons.visible = true
		path_strip.visible = true
		achievement_button.grab_focus())
	achievement_panel.add_child(back)
	achievement_button.pressed.connect(func():
		_fill_achievements()
		buttons.visible = false
		path_strip.visible = false
		achievement_panel.visible = true
		back.grab_focus())
	_update_achievement_button()
	_progress().achievement_unlocked.connect(func(_id): _update_achievement_button())


func _update_achievement_button() -> void:
	var p: Node = _progress()
	achievement_button.text = "Trophies %d/%d" % [p.unlocked.size(), AchievementList.LIST.size()]


func _fill_achievements() -> void:
	var p: Node = _progress()
	achievement_panel.get_node("Title").text = "ACHIEVEMENTS   %d / %d" % [p.unlocked.size(), AchievementList.LIST.size()]
	for c in _achievement_list.get_children():
		c.queue_free()
	for a in AchievementList.LIST:
		var got: bool = p.has_achievement(a[0])
		var line := Label.new()
		line.text = ("◆  %s   -   %s" if got else "◇  %s   -   %s") % [a[1], a[2]]
		line.add_theme_color_override("font_color", Color(1.0, 0.84, 0.45) if got else Color(0.55, 0.52, 0.5))
		_achievement_list.add_child(line)


# ============================ THE SECRET FIGHT ============================
var secret_card: Button

## Every boss beaten on HARD: a black card appears under the ladder.
func _add_secret_card() -> void:
	secret_card = Button.new()
	secret_card.name = "SecretCard"
	secret_card.custom_minimum_size = Vector2(0, 52)
	secret_card.add_theme_color_override("font_color", Color(1.0, 0.4, 0.35))
	secret_card.add_theme_font_size_override("font_size", 20)
	buttons.add_child(secret_card)
	buttons.move_child(secret_card, fights.get_index() + 1)
	secret_card.pressed.connect(func():
		var run: Node = get_node("/root/Run")
		run.mode = "normal"
		run.intro_pending = true
		start(SECRET_FIGHT[2]))
	secret_card.mouse_entered.connect(func():
		scout_name.text = SECRET_FIGHT[0]
		scout_name.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
		scout.text = "On the Ashen Peak, something waits that fights the way you do.")
	_update_secret_card()
	_progress().changed.connect(_update_secret_card)


## (Kept for the "every boss beaten on hard" check.)
static func secret_unlocked() -> bool:
	var p: Node = _progress()
	if p == null:
		return false
	for f in FIGHTS:
		if not p.is_defeated_hard(f[2]):
			return false
	return true


func _update_secret_card() -> void:
	if secret_card == null:
		return
	secret_card.visible = true   # (every boss is open, the secret one too)
	var best: Dictionary = _progress().record(SECRET_FIGHT[2], false)
	secret_card.text = "✦   %s   ✦" % SECRET_FIGHT[0] + ("" if best.is_empty() else "      best %s %s" % [_progress().format_time(float(best.time)), best.rank])


# ============================ GAME FILE ============================
## "File 2": back to the game-file screen (ui/save_select.gd).
func _add_file_button() -> void:
	var slot: int = _progress().slot
	if slot <= 0:
		return
	var b := Button.new()
	b.name = "FileButton"
	b.text = "File %d" % slot
	b.tooltip_text = "Change game file"
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row: Node = quit_button.get_parent()
	row.add_child(b)
	row.move_child(b, quit_button.get_index())
	b.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/save_select.tscn"))


## The row under the fights: taller, bigger text, the Character button in gold.
func _style_bottom_row() -> void:
	var row: HBoxContainer = settings_button.get_parent()
	for b in row.get_children():
		if b is Control:
			b.custom_minimum_size.y = 54
			b.add_theme_font_size_override("font_size", 19)
	var gold := StyleBoxFlat.new()
	gold.bg_color = Color(0.2, 0.13, 0.06, 0.95)
	gold.set_border_width_all(2)
	gold.border_color = Color(0.95, 0.75, 0.38)
	gold.set_content_margin_all(10)
	gold.shadow_color = Color(0.9, 0.6, 0.2, 0.25)
	gold.shadow_size = 6
	character_button.add_theme_stylebox_override("normal", gold)
	character_button.add_theme_color_override("font_color", Color(1.0, 0.88, 0.6))
