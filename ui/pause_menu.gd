extends CanvasLayer
## Pause menu. Press P or Esc to pause or resume.
##
## How pausing works in Godot: get_tree().paused = true freezes every node...
## except nodes whose "Process Mode" is set to ALWAYS. This menu is ALWAYS,
## so it keeps listening for P and button clicks while the game is frozen.
##
## The fight drains to ash behind it (ui/veil.gdshader); no boxes, only words.
## A CanvasLayer draws on top of the game and ignores the camera, so the
## menu stays fixed on screen.

const Gothic = preload("res://ui/gothic.gd")
const FightButton = preload("res://ui/fight_button.gd")

@onready var resume_button: Button = $Root/Center/Box/ResumeButton
@onready var restart_button: Button = $Root/Center/Box/RestartButton
@onready var quit_button: Button = $Root/Center/Box/QuitButton
@onready var menu_button: Button = $Root/Center/Box/MenuButton
@onready var settings_button: Button = $Root/Center/Box/SettingsButton
@onready var box: VBoxContainer = $Root/Center/Box
@onready var settings_panel: VBoxContainer = $Root/Center/SettingsPanel

var _veil: ColorRect
var _slab: ColorRect     # soot behind the settings
var _back: Control


func _ready() -> void:
	visible = false
	_dress()
	resume_button.pressed.connect(resume)
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(func(): get_tree().quit())
	settings_button.pressed.connect(open_settings)
	menu_button.pressed.connect(func():
		settings_panel.close()
		preload("res://ui/main_menu.gd").go_to_menu(get_tree()))
	settings_panel.closed.connect(func():
		box.visible = true
		_back.visible = true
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
	_back.visible = true
	resume_button.grab_focus()  # so Enter/Space and arrow keys work in the menu too
	_open()


func resume() -> void:
	settings_panel.close()  # saves, if it was open
	get_tree().paused = false
	visible = false


## Swap the menu buttons for the settings panel (Back swaps them back).
func open_settings() -> void:
	box.visible = false
	_back.visible = false
	settings_panel.open()


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0  # in case we paused during a hitstop freeze
	get_tree().reload_current_scene()


# ============================ THE LOOK ============================
func _dress() -> void:
	_veil = Gothic.veil(Color(0.48, 0.48, 0.5), 0.35)
	$Root.add_child(_veil)
	$Root.move_child(_veil, 0)
	# A black sun hangs behind the words, 止 ("stop") burnt into it.
	_back = Control.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	$Root.add_child(_back)
	$Root.move_child(_back, 1)
	_back.add_child(Gothic.eclipse(Vector2(0, -10), 205.0, Color(0.36, 0.33, 0.29), 0.8))
	var ink := Control.new()
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.draw.connect(func():
		var f: Font = Gothic.brush()
		var w: float = f.get_string_size("止", HORIZONTAL_ALIGNMENT_LEFT, -1, 300).x
		ink.draw_string(f, Vector2(-w * 0.5, 100), "止", HORIZONTAL_ALIGNMENT_LEFT, -1, 300, Color(Gothic.BONE, 0.035))
		for s in [-1.0, 1.0]:
			Gothic.thorns(ink, Vector2(s * 14, -96), Vector2(s * 200, -95), 10.0, Color(Gothic.TARNISH, 0.85), 1.0 + s)
		Gothic.sword(ink, Vector2(0, -74), Vector2.DOWN, 34.0, Gothic.BONE))
	_back.add_child(ink)
	_slab = Gothic.soot(Rect2(0, 0, 10, 10), 0.8, Vector2(90, 60))
	$Root.add_child(_slab)
	$Root.move_child(_slab, 1)
	_slab.visible = false
	settings_panel.visibility_changed.connect(_place_slab)
	settings_panel.resized.connect(_place_slab)
	Gothic.letter($Root/Center/Box/Title, 54, Gothic.BONE, 12)
	Gothic.letter($Root/Center/Box/Hint, 13, Gothic.ASH)
	for b in [resume_button, settings_button, restart_button, menu_button, quit_button]:
		FightButton.dress(b, 22)


func _place_slab() -> void:
	_slab.visible = settings_panel.is_visible_in_tree()
	if _slab.visible:
		var r := settings_panel.get_global_rect().grow_individual(110, 70, 110, 70)
		_slab.global_position = r.position
		_slab.size = r.size


func _open() -> void:
	var mat: ShaderMaterial = _veil.material
	mat.set_shader_parameter("open", 0.0)
	create_tween().tween_method(func(v: float): mat.set_shader_parameter("open", v), 0.0, 1.0, 0.25)
	for n in [box, _back]:
		n.modulate.a = 0.0
		create_tween().tween_property(n, "modulate:a", 1.0, 0.22)
