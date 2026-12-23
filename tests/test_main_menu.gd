extends SceneTree
## Clicks through the MAIN MENU: choosing each fight, settings, and coming
## back to the menu from the pause menu and the end screen. Also: the hat!
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_main_menu.gd

const MENU := "res://ui/main_menu.tscn"
var failures := 0


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	root.get_node("Settings").save_path = "user://test_settings_%d.cfg" % OS.get_process_id()  # never touch real settings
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
	check("game starts on the save-file screen", ProjectSettings.get_setting("application/run/main_scene") == "res://ui/save_select.tscn")
	var menu = current_scene
	check("a new player: the hub opens with TUTORIAL chosen", menu.current == "hub" and menu.tutorial_item.has_focus() and menu.tutorial_item.badge == "NEW")
	menu.journey_item.pressed.emit()
	await create_timer(0.5).timeout
	check("JOURNEY opens the boss list, the first boss chosen", menu.current == "journey" and menu.warden_button.has_focus())
	check("%d bosses to choose from (no training dummy)" % menu.fight_buttons.size(), menu.fight_buttons.size() == 11)
	menu.back()
	await create_timer(0.5).timeout
	check("Back returns to the hub", menu.current == "hub" and menu.buttons.is_visible_in_tree())

	# Settings
	menu.settings_button.pressed.emit()
	await create_timer(0.5).timeout
	check("Settings opens the audio panel", menu.settings_panel.is_visible_in_tree() and not menu.buttons.is_visible_in_tree())
	menu.settings_panel.back_button.pressed.emit()
	await create_timer(0.5).timeout
	check("Back returns to the menu buttons", menu.buttons.is_visible_in_tree() and not menu.settings_panel.is_visible_in_tree())

	# No locks: every boss is open from the start.
	check("a fresh game: the archer is already open", not menu.archer_button.is_locked())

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

	# A new boss
	current_scene.fight_buttons["res://levels/jailer_arena.tscn"].pressed.emit()
	check("'THE HOOK JAILER' loads his arena", await scene_is("res://levels/jailer_arena.tscn"))
	check("...boss bar shows his name", current_scene.get_node("BossHUD").name_label.text == "THE HOOK JAILER")

	# The game-file screen (the real first screen): pick a file -> the main menu.
	change_scene_to_file("res://ui/save_select.tscn")
	check("the save-file screen opens", await scene_is("res://ui/save_select.tscn"))
	var files = current_scene
	check("...with 3 game files", files.find_child("File1", true, false) != null and files.find_child("File3", true, false) != null)
	files.find_child("File2", true, false).pressed.emit()
	check("picking File 2 opens the main menu", await scene_is(MENU))
	check("...on file 2", root.get_node("Progress").slot == 2)
	var file_button = current_scene.find_child("FileButton", true, false)
	check("...which has a Game file button for file 2", file_button != null and file_button.subtitle.contains("File 2"))
	file_button.pressed.emit()
	check("...that goes back to the save-file screen", await scene_is("res://ui/save_select.tscn"))

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings_%d.cfg" % OS.get_process_id()))
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
