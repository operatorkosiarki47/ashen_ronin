extends Control
## The MAIN MENU: the first thing you see. Choose a fight, change settings, quit.
## (Project Settings > Application > Run > Main Scene points here.)

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const WARDEN_ARENA: String = "res://levels/warden_arena.tscn"
const ARCHER_ARENA: String = "res://levels/archer_arena.tscn"
const TRAINING: String = "res://levels/training_arena.tscn"

@onready var buttons: VBoxContainer = $Center/Box/Buttons
@onready var warden_button: Button = $Center/Box/Buttons/WardenButton
@onready var archer_button: Button = $Center/Box/Buttons/ArcherButton
@onready var training_button: Button = $Center/Box/Buttons/TrainingButton
@onready var settings_button: Button = $Center/Box/Buttons/SettingsButton
@onready var quit_button: Button = $Center/Box/Buttons/QuitButton
@onready var settings_panel: VBoxContainer = $Center/Box/SettingsPanel


func _ready() -> void:
	# Coming back from a fight: make sure nothing is still frozen.
	get_tree().paused = false
	Engine.time_scale = 1.0
	warden_button.pressed.connect(func(): start(WARDEN_ARENA))
	archer_button.pressed.connect(func(): start(ARCHER_ARENA))
	training_button.pressed.connect(func(): start(TRAINING))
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
