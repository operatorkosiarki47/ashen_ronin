extends Control
## The MAIN MENU: the first thing you see. Choose a fight, change settings, quit.
## (Project Settings > Application > Run > Main Scene points here.)
##
## THE LADDER: the bosses are listed from EASIEST to HARDEST. At the start
## only the first is open; beating a boss unlocks the next one. What you've
## beaten is saved by the Progress autoload (effects/progress.gd).
##
## The boss cards are built from the FIGHTS list below. Each line:
##   [name, short description, arena scene, scouting tip, potions, difficulty 1-5]
## The tip shows in the scouting panel when you hover over (or select) a card.

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const WARDEN_ARENA: String = "res://levels/warden_arena.tscn"
const ARCHER_ARENA: String = "res://levels/archer_arena.tscn"
const TRAINING: String = "res://levels/training_arena.tscn"

const FIGHTS: Array = [
	["THE IRON WARDEN", "slow, heavy, relentless", WARDEN_ARENA, "Deflect the slashes and slams. Dodge the red thrust.", 3, 1],
	["THE HOOK JAILER", "drags you in", "res://levels/jailer_arena.tscn", "Dodge the hook, then punish him while he reels it in.", 3, 1],
	["THE STONE RHINO", "make it crash", "res://levels/rhino_arena.tscn", "Dodge its charge in front of a pillar: let it crash.", 3, 2],
	["THE WIND ARCHER", "agile, keeps his distance", ARCHER_ARENA, "Deflect his arrows. Corner him when his leap is recharging.", 2, 2],
	["THE MIRROR DUELIST", "parries you back", "res://levels/duelist_arena.tscn", "Don't swing into his guard. Strike right after his combos.", 2, 3],
	["THE BLOOD MONK", "fists like rain", "res://levels/monk_arena.tscn", "His palms come in chains. Watch his fists, not the rhythm.", 2, 3],
	["THE FROST WIDOW", "shatter her ice", "res://levels/widow_arena.tscn", "Her ice armor shatters when you deflect. Then strike.", 2, 3],
	["THE STORM SHAMAN", "reflect his magic", "res://levels/shaman_arena.tscn", "Deflect his orbs back at him. Step out of the red circles.", 2, 4],
	["THE GRAVE REAPER", "every swing echoes", "res://levels/reaper_arena.tscn", "Each reap swings twice: once for real, once as a ghost.", 2, 4],
	["THE VEILED FOX", "strikes from behind", "res://levels/fox_arena.tscn", "When he vanishes, he comes from BEHIND. Turn and deflect.", 2, 5],
	["THE BELL TOLLER", "dodge through the toll", "res://levels/toller_arena.tscn", "You can't outrun the toll. Dodge THROUGH the ring.", 3, 5],
	["TRAINING GROUNDS", "practice on the dummy", TRAINING, "No pressure: learn the deflect timing on a dummy that never gives up.", 0, 0],
]

const BossCardScript = preload("res://ui/boss_card.gd")

@onready var buttons: VBoxContainer = $Center/Box/Buttons
@onready var fights: GridContainer = $Center/Box/Buttons/Fights
@onready var settings_button: Button = $Center/Box/Buttons/Row/SettingsButton
@onready var quit_button: Button = $Center/Box/Buttons/Row/QuitButton
@onready var settings_panel: VBoxContainer = $Center/Box/SettingsPanel

var fight_buttons: Dictionary = {}   # arena scene -> its card
var warden_button: Button
var archer_button: Button
var training_button: Button
var scout: Label          # the scouting note under the cards
var scout_name: Label     # ...and the boss's name above it
var path_strip: Control   # "THE PATH: 3 / 11 SLAIN" with a diamond per boss


func _ready() -> void:
	_add_atmosphere()
	_add_skyline()
	_add_scout_note()
	_add_divider()
	_add_path_strip()
	# Coming back from a fight: make sure nothing is still frozen.
	get_tree().paused = false
	Engine.time_scale = 1.0
	for i in FIGHTS.size():
		var fight: Array = FIGHTS[i]
		var card = BossCardScript.new()
		card.rank = i + 1
		card.fight_name = fight[0]
		card.description = fight[1]
		card.difficulty = fight[5]
		card.custom_minimum_size = Vector2(0, 66)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(func(): _on_card_pressed(i))
		card.focus_entered.connect(func(): _show_scout(i))
		card.mouse_entered.connect(func(): _show_scout(i))
		fights.add_child(card)
		fight_buttons[fight[2]] = card
	warden_button = fight_buttons[WARDEN_ARENA]
	archer_button = fight_buttons[ARCHER_ARENA]
	training_button = fight_buttons[TRAINING]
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
	next_card().grab_focus()


## The Progress autoload (looked up by path, so this script also works when
## a test loads it before the autoloads exist).
static func _progress() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Progress")


## Is fight number `index` open? The first boss and training always are;
## every other boss opens once the boss before it has been beaten.
static func is_unlocked(index: int) -> bool:
	if index <= 0 or FIGHTS[index][2] == TRAINING:
		return true
	return _progress().is_defeated(FIGHTS[index - 1][2])


## The fight that comes after `arena` on the ladder ([] if it's the last).
static func next_fight_after(arena: String) -> Array:
	for i in FIGHTS.size() - 1:
		if FIGHTS[i][2] == arena and FIGHTS[i + 1][2] != TRAINING:
			return FIGHTS[i + 1]
	return []


static func boss_count() -> int:
	return FIGHTS.size() - 1   # everything but training


static func slain_count() -> int:
	var n := 0
	for i in boss_count():
		if _progress().is_defeated(FIGHTS[i][2]):
			n += 1
	return n


## Give every card the right state (locked / next / open / slain).
func refresh() -> void:
	var next_marked := false
	for i in FIGHTS.size():
		var fight: Array = FIGHTS[i]
		var card = fight_buttons[fight[2]]
		if fight[2] == TRAINING:
			card.set_state(BossCardScript.State.TRAINING)
		elif not is_unlocked(i):
			card.locked_hint = "Defeat %s" % FIGHTS[i - 1][0].trim_prefix("THE ").capitalize()
			card.set_state(BossCardScript.State.LOCKED)
		elif _progress().is_defeated(fight[2]):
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
	start(FIGHTS[index][2])


## The scouting panel: the boss's name, his trick, and how many potions you get.
func _show_scout(index: int) -> void:
	var fight: Array = FIGHTS[index]
	if not is_unlocked(index):
		scout_name.text = "LOCKED"
		scout_name.add_theme_color_override("font_color", Color(0.5, 0.47, 0.45))
		scout.text = "Defeat %s to face what waits here." % FIGHTS[index - 1][0]
		return
	scout_name.text = fight[0] + ("   —   SLAIN" if _progress().is_defeated(fight[2]) else "")
	scout_name.add_theme_color_override("font_color", Color(0.95, 0.8, 0.52))
	scout.text = _scout_text(fight)


## The scouting note: the boss's trick, and how many potions you get.
func _scout_text(fight: Array) -> String:
	if fight.size() < 5 or fight[4] == 0:
		return fight[3] if fight.size() > 3 else ""
	return "%s\n%d %s for this fight" % [fight[3], fight[4], "potion" if fight[4] == 1 else "potions"]


## The scouting panel under the cards: a framed box with the boss's name
## and his trick.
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
	panel.custom_minimum_size = Vector2(0, 74)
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
	fx.material = mat
	layer.add_child(fx)
	add_child(layer)
