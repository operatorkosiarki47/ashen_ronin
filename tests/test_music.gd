extends SceneTree
## BOSS MUSIC: every boss has his own theme, and it follows the fight.
## (Builds every theme, which is slow: tests/run_tests.sh runs it in PARTS side
## by side, "-- part=2/7". Part 1 = the fight and the settings, the others share
## the themes. Without a part: everything.)
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_music.gd

const Composer = preload("res://effects/music_composer.gd")
const MainMenu = preload("res://ui/main_menu.gd")
var failures := 0
var music: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	root.get_node("Settings").save_path = "user://test_settings_%d.cfg" % OS.get_process_id()  # never touch real settings
	create_timer(400.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func run() -> void:
	music = root.get_node("Music")
	var part := 0
	var parts := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.get_slice("=", 1).get_slice("/", 0))
			parts = int(a.get_slice("/", 1))
	if part != 1:
		themes(part, parts)
	if part <= 1:
		await fight()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)


func fight() -> void:
	check("tests never build music in the background", not music.background)

	# ---------------- ONE THEME PER BOSS ----------------
	var titles := {}
	var all_have := true
	for i in MainMenu.boss_count():
		var key: String = music.key_for_scene(MainMenu.FIGHTS[i][2])
		all_have = all_have and Composer.THEMES.has(key)
		titles[music.theme_title(key)] = true
	check("every boss on the ladder has his own theme, plus the menu and the two secret fights (%d)" % Composer.THEMES.size(), all_have and Composer.THEMES.size() == MainMenu.boss_count() + 3 and Composer.THEMES.has("menu") and Composer.THEMES.has("ronin") and Composer.THEMES.has("black_sun"))
	check("...each with its own title", titles.size() == MainMenu.boss_count())
	var tempos := {}
	var find := RegEx.create_from_string("\\n\\tsetup\\(([0-9.]+)")
	for m in find.search_all(FileAccess.get_file_as_string("res://effects/music_composer.gd")):
		tempos[float(m.get_string(1))] = true
	check("the themes have different tempos (%d different)" % tempos.size(), tempos.size() >= 9)
	await in_a_fight()


## The themes of this part (parts 2..n share them; no parts = all).
func themes(part: int, parts: int) -> void:
	var turn := -1
	for key in Composer.THEMES:
		turn += 1
		if parts > 1 and turn % (parts - 1) != part - 2:
			continue
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = Composer.new().compose(key)
		var ms := Time.get_ticks_msec() - t0
		var main: PackedFloat32Array = r.main
		var rise: PackedFloat32Array = r.rise
		var peak := 0.0
		var sum_main := 0.0
		var sum_rise := 0.0
		var quiet_seconds := 0
		for s in int(r.length / float(Composer.RATE)):   # no long dead silence anywhere
			var loud := 0.0
			for i in range(s * Composer.RATE, (s + 1) * Composer.RATE, 16):
				loud = maxf(loud, absf(main[i]))
			if loud < 0.02:
				quiet_seconds += 1
		for i in range(0, r.length, 3):
			peak = maxf(peak, maxf(absf(main[i]), absf(rise[i])))
			sum_main += main[i] * main[i]
			sum_rise += rise[i] * rise[i]
		var n: float = r.length / 3.0
		var seconds: float = r.length / float(Composer.RATE)
		check("%s \"%s\": %.0f s at %d bpm, built in %.1f s" % [key, music.theme_title(key), seconds, r.bpm, ms / 1000.0],
			seconds > 30.0 and seconds < 70.0)
		check("...main layer has music in it (loudness %.2f), never silent for long" % sqrt(sum_main / n), sqrt(sum_main / n) > 0.08 and quiet_seconds <= 1)
		check("...the second-phase layer adds to it (%.2f)" % sqrt(sum_rise / n), sqrt(sum_rise / n) > 0.03)
		check("...never too loud for the speakers (peak %.2f)" % peak, peak <= 1.0)


# ---------------- IN A FIGHT ----------------
func in_a_fight() -> void:
	var t0 := Time.get_ticks_msec()
	music.build_now("warden")
	print("      (warden theme built for playback in %d ms)" % (Time.get_ticks_msec() - t0))
	var arena: Node = load("res://levels/warden_arena.tscn").instantiate()
	root.add_child(arena)
	await frames(3)
	check("entering the Iron Warden's arena starts his theme", music.current == "warden" and music.is_playing())
	await wait(1.7)
	check("...it fades in to full volume (%.1f dB)" % music._main.volume_db, absf(music._main.volume_db - music.LEVEL_DB) < 0.5)
	check("...the second-phase layer waits, silent", music._rise.volume_db <= music.SILENT_DB + 1.0 and music._rise.playing)
	check("...both layers play in sync", absf(music._main.get_playback_position() - music._rise.get_playback_position()) < 0.05)
	var bus: int = AudioServer.get_bus_index("Music")
	check("the music has its own bus, into Master", bus != -1 and AudioServer.get_bus_send(bus) == &"Master")
	var fx := []
	for i in AudioServer.get_bus_effect_count(bus):
		fx.append(AudioServer.get_bus_effect(bus, i).get_class())
	check("...with a hall reverb, a muffler, a ducker for hits and a limiter %s" % str(fx), fx.has("AudioEffectReverb") and fx.has("AudioEffectLowPassFilter") and fx.has("AudioEffectHardLimiter"))
	var comp: AudioEffectCompressor = AudioServer.get_bus_effect(bus, 3)
	check("...the music dips under the sound effects (sidechain)", comp.sidechain == &"SFX")

	paused = true
	await frames(3)
	check("paused: the music goes quiet and muffled", AudioServer.is_bus_effect_enabled(bus, 1) and AudioServer.get_bus_effect(bus, 2).volume_db < -5.0)
	paused = false
	await frames(3)
	check("...and back when you resume", not AudioServer.is_bus_effect_enabled(bus, 1) and AudioServer.get_bus_effect(bus, 2).volume_db == 0.0)

	var boss: Node = arena.boss
	boss.fell.emit()
	await wait(1.0)
	check("the boss FALLS: the music sinks and is muffled (%.1f dB)" % music._main.volume_db, music.hushed and music._main.volume_db < music.LEVEL_DB - 10.0 and AudioServer.is_bus_effect_enabled(bus, 1))
	boss.risen.emit()
	await wait(2.2)
	check("he RISES: the music swells back...", absf(music._main.volume_db - music.LEVEL_DB) < 0.5 and not AudioServer.is_bus_effect_enabled(bus, 1))
	check("...with the second-phase layer (%.1f dB)" % music._rise.volume_db, music.rise_on and absf(music._rise.volume_db - music.LEVEL_DB) < 0.5)

	boss.defeated.emit()
	await wait(3.3)
	check("victory: the music fades out and stops", music.current == "" and not music.is_playing())

	# Retry: the theme starts again from the top.
	arena.queue_free()
	await frames(2)
	arena = load("res://levels/warden_arena.tscn").instantiate()
	root.add_child(arena)
	await frames(3)
	check("fighting again: his theme starts again", music.current == "warden" and music.is_playing() and not music.rise_on)
	arena.queue_free()
	await wait(0.6)
	check("leaving the arena (back to the menu): the music fades away", music.current == "" and not music.is_playing())

	# ---------------- SETTINGS ----------------
	var settings = root.get_node("Settings")
	settings.set_music_volume(0.5)
	check("the Music slider sets the music volume (%.1f dB)" % AudioServer.get_bus_volume_db(bus), absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.5)) < 0.1)
	settings.save_settings()
	settings.music_volume = 1.0
	settings.load_settings()
	check("...and it's saved", absf(settings.music_volume - 0.5) < 0.001)
	settings.set_music_volume(0.0)
	check("...at 0 the music is silent", AudioServer.is_bus_mute(bus))
	settings.set_music_volume(0.7)

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings_%d.cfg" % OS.get_process_id()))
