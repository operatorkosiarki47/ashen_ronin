extends Control
## The MAIN MENU: the first thing you see. Choose a fight, change settings, quit.
## (Project Settings > Application > Run > Main Scene points here.)
##
## The fight buttons are built from the FIGHTS list below. To add a new boss
## to the menu, add one line: [name, short description, its arena scene].

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const WARDEN_ARENA: String = "res://levels/warden_arena.tscn"
const ARCHER_ARENA: String = "res://levels/archer_arena.tscn"
const TRAINING: String = "res://levels/training_arena.tscn"

const FIGHTS: Array = [
	["THE IRON WARDEN", "slow, heavy, relentless", WARDEN_ARENA],
	["THE WIND ARCHER", "agile, keeps his distance", ARCHER_ARENA],
	["THE MIRROR DUELIST", "parries you back", "res://levels/duelist_arena.tscn"],
	["THE STORM SHAMAN", "reflect his magic", "res://levels/shaman_arena.tscn"],
	["THE STONE RHINO", "make it crash", "res://levels/rhino_arena.tscn"],
	["THE VEILED FOX", "strikes from behind", "res://levels/fox_arena.tscn"],
	["THE HOOK JAILER", "drags you in", "res://levels/jailer_arena.tscn"],
	["TRAINING GROUNDS", "practice on the dummy", TRAINING],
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


func _ready() -> void:
	_add_atmosphere()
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
