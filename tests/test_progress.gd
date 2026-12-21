extends SceneTree
## THE LADDER: bosses sorted easiest to hardest, locked until you beat the
## one before; victories are saved.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_progress.gd

const MainMenu = preload("res://ui/main_menu.gd")
const Card = preload("res://ui/boss_card.gd")
const TEST_FILE := "user://test_progress.cfg"
var failures := 0
var progress: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	create_timer(90.0, true, false, true).timeout.connect(func():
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


func run() -> void:
	progress = root.get_node("Progress")
	check("tests never touch your real save", not progress.persist)
	check("tests start from a blank slate", progress.defeated.is_empty())

	# ---------------- THE ORDER ----------------
	var last := 0
	var sorted := true
	for i in MainMenu.boss_count():
		var d: int = MainMenu.FIGHTS[i][5]
		if d < last or d < 1 or d > 5:
			sorted = false
		last = d
	check("bosses go from easiest to hardest (difficulty never drops)", sorted)
	check("the Iron Warden is first", MainMenu.FIGHTS[0][0] == "THE IRON WARDEN")
	check("the Bell Toller is the final boss", MainMenu.FIGHTS[MainMenu.boss_count() - 1][0] == "THE BELL TOLLER")
	check("training is last, outside the ladder", MainMenu.FIGHTS.back()[2] == MainMenu.TRAINING)

	# ---------------- LOCKS ----------------
	check("at the start: the first boss is open", MainMenu.is_unlocked(0))
	var locked := 0
	for i in range(1, MainMenu.boss_count()):
		if not MainMenu.is_unlocked(i):
			locked += 1
	check("...and the other %d are locked" % locked, locked == MainMenu.boss_count() - 1)
	check("...training is always open", MainMenu.is_unlocked(MainMenu.FIGHTS.size() - 1))

	var menu = load("res://ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await frames(3)
	var cards: Array = menu.fights.get_children()
	check("card I is NEXT and has focus", cards[0].state == Card.State.NEXT and cards[0].has_focus())
	check("card II is LOCKED", cards[1].state == Card.State.LOCKED)
	check("training card is TRAINING", cards.back().state == Card.State.TRAINING)
	cards[2].pressed.emit()
	await frames(5)
	check("pressing a locked card: it shakes, nothing loads", cards[2]._shake > 0.0 and current_scene == menu)
	check("...and the scout panel says it's locked", menu.scout_name.text == "LOCKED")

	# ---------------- WINNING UNLOCKS THE NEXT ----------------
	menu.queue_free()
	var arena = load("res://levels/warden_arena.tscn").instantiate()
	root.add_child(arena)
	current_scene = arena
	await frames(3)
	arena.boss.defeated.emit()
	check("beating the Warden is remembered", progress.is_defeated("res://levels/warden_arena.tscn"))
	check("...which opens the Hook Jailer", MainMenu.is_unlocked(1))
	check("...but not the one after", not MainMenu.is_unlocked(2))
	await create_timer(2.3, true, false, true).timeout
	var end = arena.get_node("EndScreen")
	check("victory screen: a 'Next fight' button", end.visible and end.next_button.visible)
	check("...that names the Hook Jailer", end.next_button.text.contains("HOOK JAILER"))
	check("...and the subtitle announces him", end.subtitle.text.contains("A new foe awaits"))
	end.next_button.pressed.emit()
	var arrived := false
	for i in 120:
		await physics_frame
		if current_scene != null and current_scene.scene_file_path == "res://levels/jailer_arena.tscn":
			arrived = true
			break
	check("'Next fight' takes you to the Jailer's arena", arrived)
	check("...and the game isn't left paused", not paused)

	# Beating the last boss: no Next button, the ending line.
	for i in MainMenu.boss_count():
		progress.mark_defeated(MainMenu.FIGHTS[i][2])
	check("all eleven slain: %d / %d" % [MainMenu.slain_count(), MainMenu.boss_count()], MainMenu.slain_count() == MainMenu.boss_count())
	check("nothing comes after the Bell Toller", MainMenu.next_fight_after("res://levels/toller_arena.tscn").is_empty())

	# ---------------- SAVING ----------------
	progress.persist = true
	progress.save_path = TEST_FILE
	progress.reset()
	progress.mark_defeated("res://levels/warden_arena.tscn")
	progress.mark_defeated("res://levels/jailer_arena.tscn")
	progress.defeated.clear()
	progress.load_progress()
	check("progress is saved and loads back (%d bosses)" % progress.defeated.size(), progress.defeated.size() == 2 and progress.is_defeated("res://levels/jailer_arena.tscn"))
	check("beating a boss twice counts once", not progress.mark_defeated("res://levels/warden_arena.tscn"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
