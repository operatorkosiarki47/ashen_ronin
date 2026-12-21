extends VBoxContainer
## The settings panel: volume sliders, mute, the deflect ring, screen shake / flash strength, colour-blind colours.
## Changes are heard immediately and saved when you close the panel.

signal closed

@onready var master_slider: HSlider = $MasterRow/Slider
@onready var master_value: Label = $MasterRow/Value
@onready var sfx_slider: HSlider = $SfxRow/Slider
@onready var sfx_value: Label = $SfxRow/Value
@onready var music_slider: HSlider = $MusicRow/Slider
@onready var music_value: Label = $MusicRow/Value
@onready var mute_box: CheckBox = $MuteBox
@onready var ring_box: CheckBox = $RingBox   # the deflect timing ring around the hero
@onready var shake_slider: HSlider = $ShakeRow/Slider
@onready var shake_value: Label = $ShakeRow/Value
@onready var flash_slider: HSlider = $FlashRow/Slider
@onready var flash_value: Label = $FlashRow/Value
@onready var colorblind_box: CheckBox = $ColorblindBox
@onready var taunts_box: CheckBox = $TauntsBox
@onready var bloom_box: CheckBox = $BloomBox
@onready var back_button: Button = $BackButton

var _last_preview_ms: int = -1000


func _ready() -> void:
	# Show the current settings (sliders go 0-100, settings are 0.0-1.0).
	master_slider.value = Settings.master_volume * 100.0
	sfx_slider.value = Settings.sfx_volume * 100.0
	music_slider.value = Settings.music_volume * 100.0
	mute_box.button_pressed = Settings.muted
	_update_labels()
	master_slider.value_changed.connect(func(v: float):
		Settings.set_master_volume(v / 100.0)
		_update_labels()
		_preview())
	sfx_slider.value_changed.connect(func(v: float):
		Settings.set_sfx_volume(v / 100.0)
		_update_labels()
		_preview())
	music_slider.value_changed.connect(func(v: float):
		Settings.set_music_volume(v / 100.0)
		_update_labels())
	mute_box.toggled.connect(func(on: bool):
		Settings.set_muted(on)
		_update_labels())
	ring_box.button_pressed = Settings.deflect_ring
	ring_box.toggled.connect(func(on: bool): Settings.deflect_ring = on)
	shake_slider.value = Settings.shake_amount * 100.0
	flash_slider.value = Settings.flash_amount * 100.0
	colorblind_box.button_pressed = Settings.colorblind
	taunts_box.button_pressed = Settings.taunts
	bloom_box.button_pressed = Settings.bloom
	shake_slider.value_changed.connect(func(v: float):
		Settings.shake_amount = v / 100.0
		Settings.apply()
		_update_labels())
	flash_slider.value_changed.connect(func(v: float):
		Settings.flash_amount = v / 100.0
		Settings.apply()
		_update_labels())
	colorblind_box.toggled.connect(func(on: bool): Settings.colorblind = on)
	taunts_box.toggled.connect(func(on: bool): Settings.taunts = on)
	bloom_box.toggled.connect(func(on: bool):
		Settings.bloom = on
		for g in get_tree().root.find_children("Glow", "WorldEnvironment", true, false):
			g.environment.glow_enabled = on)
	_add_controls()
	_update_labels()
	back_button.pressed.connect(close)


func open() -> void:
	visible = true
	master_slider.grab_focus()  # arrow keys work too


func close() -> void:
	if not visible:
		return
	if _controls != null and _controls.visible:
		_show_controls(false)
		return
	Settings.save_settings()
	visible = false
	closed.emit()


func _update_labels() -> void:
	master_value.text = "%d%%" % int(master_slider.value)
	sfx_value.text = "%d%%" % int(sfx_slider.value)
	music_value.text = "%d%%" % int(music_slider.value)
	if shake_value != null:
		shake_value.text = "%d%%" % int(shake_slider.value)
		flash_value.text = "%d%%" % int(flash_slider.value)
	# Greyed out while muted, so it's obvious why it's silent.
	var alpha: float = 0.4 if mute_box.button_pressed else 1.0
	$MasterRow.modulate.a = alpha
	$SfxRow.modulate.a = alpha
	$MusicRow.modulate.a = alpha


## Play a sample sound so you can hear the new volume
## (at most every 0.15 s, so dragging doesn't spam it).
func _preview() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_preview_ms < 150:
		return
	_last_preview_ms = now
	Sfx.play("deflect", -4.0)


# ============================ CONTROLS ============================
## "Controls": every action and its key. Click one, press the new key (or
## mouse button). Esc cancels. Keys another action used are swapped.
var _controls: VBoxContainer
var _controls_button: Button
var _key_buttons: Dictionary = {}   # action -> its button
var _listening: String = ""


func _add_controls() -> void:
	_controls_button = Button.new()
	_controls_button.name = "ControlsButton"
	_controls_button.text = "Controls..."
	_controls_button.custom_minimum_size = Vector2(0, 40)
	add_child(_controls_button)
	move_child(_controls_button, back_button.get_index())
	_controls_button.pressed.connect(func(): _show_controls(true))
	_controls = VBoxContainer.new()
	_controls.name = "Controls"
	_controls.add_theme_constant_override("separation", 6)
	_controls.visible = false
	add_child(_controls)
	move_child(_controls, back_button.get_index())
	var hint := Label.new()
	hint.text = "Click an action, then press its new key or mouse button.  Esc cancels."
	hint.add_theme_color_override("font_color", Color(0.65, 0.63, 0.6))
	hint.add_theme_font_size_override("font_size", 14)
	_controls.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_controls.add_child(grid)
	for a in Settings.ACTIONS:
		var name_label := Label.new()
		name_label.text = a[1]
		name_label.custom_minimum_size = Vector2(130, 0)
		grid.add_child(name_label)
		var key := Button.new()
		key.custom_minimum_size = Vector2(170, 34)
		var action: String = a[0]
		key.pressed.connect(func(): _listen(action))
		grid.add_child(key)
		_key_buttons[action] = key
	var reset := Button.new()
	reset.text = "Reset to default keys"
	reset.custom_minimum_size = Vector2(0, 36)
	reset.pressed.connect(func():
		Settings.reset_controls()
		_listening = ""
		_refresh_keys())
	_controls.add_child(reset)
	_refresh_keys()


func _show_controls(on: bool) -> void:
	_listening = ""
	for child in get_children():
		if child == _controls or child == back_button or child == $Title:
			continue
		child.visible = not on
	_controls.visible = on
	back_button.text = "Done" if on else "Back"
	_refresh_keys()
	if on:
		_key_buttons[Settings.ACTIONS[0][0]].grab_focus()
	else:
		_controls_button.grab_focus()


func _listen(action: String) -> void:
	_listening = action
	_refresh_keys()


func _refresh_keys() -> void:
	for action in _key_buttons:
		var b: Button = _key_buttons[action]
		b.text = "Press a key..." if action == _listening else Settings.key_name(action)
		b.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45) if action == _listening else Color(0.9, 0.88, 0.84))


func _input(event: InputEvent) -> void:
	if _listening == "" or not visible:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed and event.button_index <= MOUSE_BUTTON_XBUTTON2 and event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT])
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_listening = ""   # cancel
	else:
		Settings.rebind(_listening, event)
		Sfx.play("deflect", -8.0)
		_listening = ""
	_refresh_keys()
