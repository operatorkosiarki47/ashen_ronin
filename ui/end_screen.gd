extends CanvasLayer
## "VICTORY" or "YOU DIED", with Restart and Quit buttons.
## After a victory that unlocked a new boss: a "Next fight" button too.
## A victory also shows the fight's RANK (S, A, B, C, D) in big letters.
## Keeps working while the game is paused (Process Mode: Always).

@onready var title: Label = $Root/Center/Box/Title
@onready var rank_label: Label = $Root/Center/Box/Rank
@onready var subtitle: Label = $Root/Center/Box/Subtitle
@onready var next_button: Button = $Root/Center/Box/NextButton
@onready var restart_button: Button = $Root/Center/Box/RestartButton
@onready var quit_button: Button = $Root/Center/Box/QuitButton
@onready var menu_button: Button = $Root/Center/Box/MenuButton

var next_level: String = ""   # the arena "Next fight" goes to ("" = no button)
var _restart_action: Callable = Callable()   # set by restart_as (boss rush)


func _ready() -> void:
	visible = false
	rank_label.visible = false
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(func(): get_tree().quit())
	menu_button.pressed.connect(func(): preload("res://ui/main_menu.gd").go_to_menu(get_tree()))
	next_button.pressed.connect(func():
		var run: Node = get_node_or_null("/root/Run")
		if run != null and not run.is_rush():
			run.pick_fight(false)   # a new boss: he introduces himself
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(next_level))


## Offer the next boss on the ladder (call before show_result).
func offer_next(level: String, boss_name: String, label: String = "Next fight:  %s") -> void:
	next_level = level
	next_button.text = label % boss_name


## The big rank letter under the title (call before show_result).
func show_rank(letter: String, color: Color) -> void:
	rank_label.text = "RANK  " + letter
	rank_label.add_theme_color_override("font_color", color)
	rank_label.visible = true


## Change what "Fight again" does (boss rush): `text` "" hides the button.
func restart_as(text: String, action: Callable) -> void:
	restart_button.visible = text != ""
	restart_button.text = text
	_restart_action = action


## Show the screen after a short delay, so the final blow can play out.
func show_result(text: String, color: Color, sub: String, delay: float = 1.5) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	title.text = text
	title.add_theme_color_override("font_color", color)
	subtitle.text = sub
	next_button.visible = next_level != ""
	visible = true
	get_tree().paused = true
	if next_button.visible:
		next_button.grab_focus()
	elif restart_button.visible:
		restart_button.grab_focus()
	else:
		menu_button.grab_focus()
	if rank_label.visible:
		# The letter slams in.
		rank_label.pivot_offset = rank_label.size * 0.5
		rank_label.scale = Vector2(2.2, 2.2)
		rank_label.modulate.a = 0.0
		var tween := create_tween().set_parallel(true)
		tween.tween_property(rank_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(rank_label, "modulate:a", 1.0, 0.2)
		get_node("/root/Sfx").play("critical", -6.0, 0.0, 0.9)


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if _restart_action.is_valid():
		_restart_action.call()
		return
	get_tree().reload_current_scene()
