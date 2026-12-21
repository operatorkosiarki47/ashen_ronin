extends "res://tests/test_combat.gd"
## Checks the audio settings: sliders change the audio buses, mute works,
## and settings are saved and loaded again.
## Saves to a separate TEST file, so running this never touches your real settings.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_settings.gd

var TEST_PATH: String = "user://test_settings_%d.cfg" % OS.get_process_id()


func bus_db(bus_name: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus_name))

func bus_muted(bus_name: String) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(bus_name))


func run() -> void:
	var settings: Node = root.get_node("Settings")
	var sfx: Node = root.get_node("Sfx")
	settings.save_path = TEST_PATH
	var menu: CanvasLayer = dummy.get_parent().get_node("PauseMenu")
	var panel = menu.settings_panel
	await frames(3)

	# ---------- Buses ----------
	check("an 'SFX' audio bus exists, flowing into Master", AudioServer.get_bus_index("SFX") != -1 and AudioServer.get_bus_send(AudioServer.get_bus_index("SFX")) == "Master")
	check("all sound players use the SFX bus", sfx._players.all(func(p): return p.bus == "SFX"))

	# ---------- Opening the panel ----------
	menu.pause()
	await frames(1)
	menu.settings_button.pressed.emit()
	await frames(1)
	check("pause menu -> Settings opens the audio panel (buttons hidden)", panel.visible and not menu.box.visible)

	# ---------- Sliders ----------
	panel.master_slider.value = 50
	check("master slider 50%% -> Master bus at %.1f dB (half volume = about -6 dB)" % bus_db("Master"), is_equal_approx(settings.master_volume, 0.5) and absf(bus_db("Master") - (-6.02)) < 0.1)
	check("...label shows '%s'" % panel.master_value.text, panel.master_value.text == "50%")
	check("...and plays a preview sound", sfx.history.has("deflect"))
	panel.sfx_slider.value = 30
	check("sound effects slider 30%% -> SFX bus at %.1f dB" % bus_db("SFX"), is_equal_approx(settings.sfx_volume, 0.3) and absf(bus_db("SFX") - linear_to_db(0.3)) < 0.1)
	panel.sfx_slider.value = 0
	check("sound effects slider at 0 -> SFX bus silenced", bus_muted("SFX"))
	panel.sfx_slider.value = 70
	check("...and back up -> sound again", not bus_muted("SFX"))

	# ---------- Mute ----------
	panel.mute_box.button_pressed = true
	check("'Mute all sound' mutes the Master bus", bus_muted("Master") and settings.muted)
	panel.mute_box.button_pressed = false
	check("unticking it brings the sound back", not bus_muted("Master"))
	panel.mute_box.button_pressed = true  # leave it muted, to test saving

	# ---------- Back + saving ----------
	panel.back_button.pressed.emit()
	await frames(1)
	check("Back -> menu buttons again", not panel.visible and menu.box.visible)
	var config := ConfigFile.new()
	var loaded: bool = config.load(TEST_PATH) == OK
	check("settings saved to a file: master %s, sfx %s, muted %s" % [config.get_value("audio", "master_volume"), config.get_value("audio", "sfx_volume"), config.get_value("audio", "muted")],
		loaded and is_equal_approx(config.get_value("audio", "master_volume"), 0.5) and is_equal_approx(config.get_value("audio", "sfx_volume"), 0.7) and config.get_value("audio", "muted") == true)

	# Simulate restarting the game: change the values, then load the file.
	settings.master_volume = 1.0
	settings.sfx_volume = 1.0
	settings.muted = false
	settings.load_settings()
	check("next time the game starts, the saved settings come back", is_equal_approx(settings.master_volume, 0.5) and is_equal_approx(settings.sfx_volume, 0.7) and settings.muted)

	# ---------- Closing with P also saves ----------
	menu.open_settings()
	panel.master_slider.value = 90
	menu.resume()
	config.load(TEST_PATH)
	check("pressing P (resume) while in settings: saved too (master %s)" % config.get_value("audio", "master_volume"), is_equal_approx(config.get_value("audio", "master_volume"), 0.9) and not paused)
	menu.pause()
	check("reopening the pause menu shows the buttons, not the panel", menu.box.visible and not panel.visible)
	menu.resume()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))  # clean up
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
