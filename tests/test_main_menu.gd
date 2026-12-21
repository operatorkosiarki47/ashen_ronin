extends SceneTree
## Clicks through the MAIN MENU: choosing each fight, settings, and coming
## back to the menu from the pause menu and the end screen. Also: the hat!
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_main_menu.gd

const MENU := "res://ui/main_menu.tscn"
var failures := 0


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	root.get_node("Settings").save_path = "user://test_settings.cfg"  # never touch real settings
	var menu = load(MENU).instantiate()
	root.add_child(menu)
	current_scene = menu
	create_timer(120.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

## Wait until the game has switched to the scene at `path`.
func scene_is(path: String) -> bool:
	for i in 120:
		if current_scene != null and current_scene.scene_file_path == path:
			await frames(2)
			return true
		await physics_frame
	return false


func run() -> void:
	await frames(3)
	check("game starts on the main menu", ProjectSettings.get_setting("application/run/main_scene") == MENU)
	var menu = current_scene
	check("title: '%s'" % menu.get_node("Center/Box/Title").text, menu.get_node("Center/Box/Title").text == "PARRY THE PLATYPUS")
	check("first fight button has keyboard focus", menu.warden_button.has_focus())
	check("%d fights to choose from (11 bosses + training)" % menu.fights.get_child_count(), menu.fights.get_child_count() == 12)

	# Settings
	menu.settings_button.pressed.emit()
	await frames(1)
	check("Settings opens the audio panel", menu.settings_panel.visible and not menu.buttons.visible)
	menu.settings_panel.back_button.pressed.emit()
	await frames(1)
	check("Back returns to the menu buttons", menu.buttons.visible and not menu.settings_panel.visible)

	# Locks: on a fresh start only the first boss (and training) are open.
	var progress = root.get_node("Progress")
	check("a fresh game: the archer is LOCKED", menu.archer_button.is_locked())
	menu.archer_button.pressed.emit()
	await frames(10)
	check("...pressing a locked boss does nothing", current_scene == menu)
	for arena in ["res://levels/warden_arena.tscn", "res://levels/jailer_arena.tscn", "res://levels/rhino_arena.tscn"]:
		progress.mark_defeated(arena)
	check("beat the 3 bosses before him: the archer opens", not menu.archer_button.is_locked())

	# Archer fight
	menu.archer_button.pressed.emit()
	check("'THE WIND ARCHER' loads his arena", await scene_is("res://levels/archer_arena.tscn"))
	check("...with the archer in it", current_scene.get_node_or_null("WindArcher") != null)
	var hat: Node2D = current_scene.get_node_or_null("Player/Visual/Hat")
	check("the platypus wears a HAT", hat != null and hat.visible)

	# Pause -> Main menu
	var pause_menu = current_scene.get_node("PauseMenu")
	pause_menu.pause()
	await frames(1)
	pause_menu.menu_button.pressed.emit()
	check("pause menu 'Main menu' goes back to the menu", await scene_is(MENU))
	check("...and the game isn't left paused", not paused)

	# Warden fight, then the end screen's Main menu button
	current_scene.warden_button.pressed.emit()
	check("'THE IRON WARDEN' loads his arena", await scene_is("res://levels/warden_arena.tscn"))
	check("...boss bar shows his name", current_scene.get_node("BossHUD").name_label.text == "THE IRON WARDEN")
	current_scene.get_node("EndScreen").menu_button.pressed.emit()
	check("end screen 'Main menu' goes back to the menu", await scene_is(MENU))

	# Training
	current_scene.training_button.pressed.emit()
	check("'TRAINING GROUNDS' loads the dummy's arena", await scene_is("res://levels/training_arena.tscn"))
	current_scene.get_node("PauseMenu").menu_button.pressed.emit()   # (training has no end screen)
	await scene_is(MENU)

	# A new boss
	current_scene.fight_buttons["res://levels/jailer_arena.tscn"].pressed.emit()
	check("'THE HOOK JAILER' loads his arena", await scene_is("res://levels/jailer_arena.tscn"))
	check("...boss bar shows his name", current_scene.get_node("BossHUD").name_label.text == "THE HOOK JAILER")

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings.cfg"))
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
