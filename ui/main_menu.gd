extends Control
## The MAIN MENU: the first thing you see. Choose a fight, change settings, quit.
## (Project Settings > Application > Run > Main Scene points here.)
##
## The fight buttons are built from the FIGHTS list below. To add a new boss
## to the menu, add one line: [name, short description, its arena scene, scouting tip].
## The tip shows under the buttons when you hover over (or select) that fight.

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const WARDEN_ARENA: String = "res://levels/warden_arena.tscn"
const ARCHER_ARENA: String = "res://levels/archer_arena.tscn"
const TRAINING: String = "res://levels/training_arena.tscn"

const FIGHTS: Array = [
	["THE IRON WARDEN", "slow, heavy, relentless", WARDEN_ARENA, "Deflect the slashes and slams. Dodge the red thrust.", 3],
	["THE WIND ARCHER", "agile, keeps his distance", ARCHER_ARENA, "Deflect his arrows. Corner him when his leap is recharging.", 2],
	["THE MIRROR DUELIST", "parries you back", "res://levels/duelist_arena.tscn", "Don't swing into his guard. Strike right after his combos.", 2],
	["THE STORM SHAMAN", "reflect his magic", "res://levels/shaman_arena.tscn", "Deflect his orbs back at him. Step out of the red circles.", 2],
	["THE STONE RHINO", "make it crash", "res://levels/rhino_arena.tscn", "Dodge its charge in front of a pillar: let it crash.", 3],
	["THE VEILED FOX", "strikes from behind", "res://levels/fox_arena.tscn", "When he vanishes, he comes from BEHIND. Turn and deflect.", 2],
	["THE HOOK JAILER", "drags you in", "res://levels/jailer_arena.tscn", "Dodge the hook, then punish him while he reels it in.", 3],
	["THE BLOOD MONK", "fists like rain", "res://levels/monk_arena.tscn", "His palms come in chains. Watch his fists, not the rhythm.", 2],
	["THE GRAVE REAPER", "every swing echoes", "res://levels/reaper_arena.tscn", "Each reap swings twice: once for real, once as a ghost.", 2],
	["THE FROST WIDOW", "shatter her ice", "res://levels/widow_arena.tscn", "Her ice armor shatters when you deflect. Then strike.", 2],
	["THE BELL TOLLER", "dodge through the toll", "res://levels/toller_arena.tscn", "You can't outrun the toll. Dodge THROUGH the ring.", 3],
	["TRAINING GROUNDS", "practice on the dummy", TRAINING, "No pressure: learn the deflect timing on a dummy that never gives up.", 0],
]

@onready var buttons: VBoxContainer = $Center/Box/Buttons
@onready var fights: GridContainer = $Center/Box/Buttons/Fights
@onready var settings_button: Button = $Center/Box/Buttons/Row/SettingsButton
@onready var quit_button: Button = $Center/Box/Buttons/Row/QuitButton
@onready var settings_panel: VBoxContainer = $Center/Box/SettingsPanel

var fight_buttons: Dictionary = {}   # arena scene -> its button
var warden_button: Button
var archer_button: Button
var training_button: Button
var scout: Label          # the scouting note under the buttons


func _ready() -> void:
	_add_atmosphere()
	_add_skyline()
	_add_scout_note()
	_add_divider()
	# Coming back from a fight: make sure nothing is still frozen.
	get_tree().paused = false
	Engine.time_scale = 1.0
	for fight in FIGHTS:
		var button := Button.new()
		button.text = "%s\n%s" % [fight[0], fight[1]]
		button.custom_minimum_size = Vector2(0, 54)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var level: String = fight[2]
		button.pressed.connect(func(): start(level))
		var note: String = _scout_text(fight)
		button.focus_entered.connect(func(): scout.text = note)
		button.mouse_entered.connect(func(): scout.text = note)
		fights.add_child(button)
		fight_buttons[level] = button
	warden_button = fight_buttons[WARDEN_ARENA]
	archer_button = fight_buttons[ARCHER_ARENA]
	training_button = fight_buttons[TRAINING]
	settings_button.pressed.connect(func():
		buttons.visible = false
		settings_panel.open())
	settings_panel.closed.connect(func():
		buttons.visible = true
		settings_button.grab_focus())
	settings_panel.visible = false
	quit_button.pressed.connect(func(): get_tree().quit())
	warden_button.grab_focus()


## The scouting note: the boss's trick, and how many potions you get.
func _scout_text(fight: Array) -> String:
	if fight.size() < 5 or fight[4] == 0:
		return fight[3] if fight.size() > 3 else ""
	return "%s\n%d %s for this fight" % [fight[3], fight[4], "potion" if fight[4] == 1 else "potions"]


func _add_scout_note() -> void:
	scout = Label.new()
	scout.name = "Scout"
	scout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scout.custom_minimum_size = Vector2(0, 52)
	scout.add_theme_color_override("font_color", Color(0.85, 0.55, 0.4))
	scout.add_theme_font_size_override("font_size", 18)
	buttons.add_child(scout)
	buttons.move_child(scout, fights.get_index() + 1)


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
