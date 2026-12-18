extends CanvasLayer
## "VICTORY" or "YOU DIED", with Restart and Quit buttons.
## Keeps working while the game is paused (Process Mode: Always).

@onready var title: Label = $Root/Center/Box/Title
@onready var subtitle: Label = $Root/Center/Box/Subtitle
@onready var restart_button: Button = $Root/Center/Box/RestartButton
@onready var quit_button: Button = $Root/Center/Box/QuitButton
@onready var menu_button: Button = $Root/Center/Box/MenuButton


func _ready() -> void:
	visible = false
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(func(): get_tree().quit())
	menu_button.pressed.connect(func(): preload("res://ui/main_menu.gd").go_to_menu(get_tree()))


## Show the screen after a short delay, so the final blow can play out.
func show_result(text: String, color: Color, sub: String, delay: float = 1.5) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	title.text = text
	title.add_theme_color_override("font_color", color)
	subtitle.text = sub
	visible = true
	get_tree().paused = true
	restart_button.grab_focus()


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
