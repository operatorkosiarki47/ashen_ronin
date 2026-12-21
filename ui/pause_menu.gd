extends CanvasLayer
## Pause menu. Press P or Esc to pause or resume.
##
## How pausing works in Godot: get_tree().paused = true freezes every node...
## except nodes whose "Process Mode" is set to ALWAYS. This menu is ALWAYS,
## so it keeps listening for P and button clicks while the game is frozen.
##
## A CanvasLayer draws on top of the game and ignores the camera, so the
## menu stays fixed on screen.

@onready var resume_button: Button = $Root/Center/Box/ResumeButton
@onready var restart_button: Button = $Root/Center/Box/RestartButton
@onready var quit_button: Button = $Root/Center/Box/QuitButton
@onready var menu_button: Button = $Root/Center/Box/MenuButton
@onready var settings_button: Button = $Root/Center/Box/SettingsButton
@onready var box: VBoxContainer = $Root/Center/Box
@onready var settings_panel: VBoxContainer = $Root/Center/SettingsPanel


func _ready() -> void:
	visible = false
	resume_button.pressed.connect(resume)
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(func(): get_tree().quit())
	settings_button.pressed.connect(open_settings)
	menu_button.pressed.connect(func():
		settings_panel.close()
		preload("res://ui/main_menu.gd").go_to_menu(get_tree()))
	settings_panel.closed.connect(func():
		box.visible = true
		settings_button.grab_focus())
	settings_panel.visible = false
	# Boss rush: no retrying a fight halfway through the run.
	var run: Node = get_node_or_null("/root/Run")
	if run != null and run.is_rush():
		restart_button.visible = false


# _unhandled_input gets key presses that no button/UI used up first.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			resume()
		else:
			pause()
		get_viewport().set_input_as_handled()


func pause() -> void:
	get_tree().paused = true
	visible = true
	box.visible = true
	settings_panel.visible = false
	resume_button.grab_focus()  # so Enter/Space and arrow keys work in the menu too


func resume() -> void:
	settings_panel.close()  # saves, if it was open
	get_tree().paused = false
	visible = false


## Swap the menu buttons for the settings panel (Back swaps them back).
func open_settings() -> void:
	box.visible = false
	settings_panel.open()


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0  # in case we paused during a hitstop freeze
	get_tree().reload_current_scene()
