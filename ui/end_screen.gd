extends CanvasLayer
## "VICTORY" or "YOU DIED", with Restart and Quit buttons.
## After a victory that unlocked a new boss: a "Next fight" button too.
## Keeps working while the game is paused (Process Mode: Always).

@onready var title: Label = $Root/Center/Box/Title
@onready var subtitle: Label = $Root/Center/Box/Subtitle
@onready var next_button: Button = $Root/Center/Box/NextButton
@onready var restart_button: Button = $Root/Center/Box/RestartButton
@onready var quit_button: Button = $Root/Center/Box/QuitButton
@onready var menu_button: Button = $Root/Center/Box/MenuButton

var next_level: String = ""   # the arena "Next fight" goes to ("" = no button)


func _ready() -> void:
	visible = false
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(func(): get_tree().quit())
	menu_button.pressed.connect(func(): preload("res://ui/main_menu.gd").go_to_menu(get_tree()))
	next_button.pressed.connect(func():
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(next_level))


## Offer the next boss on the ladder (call before show_result).
func offer_next(level: String, boss_name: String) -> void:
	next_level = level
	next_button.text = "Next fight:  %s" % boss_name


## Show the screen after a short delay, so the final blow can play out.
func show_result(text: String, color: Color, sub: String, delay: float = 1.5) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	title.text = text
	title.add_theme_color_override("font_color", color)
	subtitle.text = sub
	next_button.visible = next_level != ""
	visible = true
	get_tree().paused = true
	(next_button if next_button.visible else restart_button).grab_focus()


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
