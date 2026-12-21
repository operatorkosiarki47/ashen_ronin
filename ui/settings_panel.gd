extends VBoxContainer
## The settings panel: volume sliders (all, effects, music), a mute switch, the deflect ring.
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
	back_button.pressed.connect(close)


func open() -> void:
	visible = true
	master_slider.grab_focus()  # arrow keys work too


func close() -> void:
	if not visible:
		return
	Settings.save_settings()
	visible = false
	closed.emit()


func _update_labels() -> void:
	master_value.text = "%d%%" % int(master_slider.value)
	sfx_value.text = "%d%%" % int(sfx_slider.value)
	music_value.text = "%d%%" % int(music_slider.value)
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
