extends SceneTree
## THE DEFLECT CUE: the ring at your feet, the glint on the blade, the "shing".
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_deflect_cue.gd

const Cue = preload("res://effects/deflect_cue.gd")
## The hero aims where this says (instead of the real mouse).
const FAKE_MOUSE_PLAYER := """
extends "res://player/player.gd"
var fake_mouse: Callable
func _get_aim_point() -> Vector2:
	return fake_mouse.call()
"""
var failures := 0
var arena: Node
var boss: Node
var player: Node
var cue: Node
var sfx: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	root.get_node("Settings").save_path = "user://test_settings_%d.cfg" % OS.get_process_id()  # never touch real settings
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
		await process_frame


func open() -> void:
	if arena != null:
		arena.queue_free()
		await process_frame
	arena = load("res://levels/warden_arena.tscn").instantiate()
	var script := GDScript.new()
	script.source_code = FAKE_MOUSE_PLAYER
	script.reload()
	arena.get_node("Player").set_script(script)
	root.add_child(arena)
	boss = arena.boss
	player = arena.get_node("Player")
	player.respawn_on_death = true
	player.max_health = 99999.0
	player.health = 99999.0
	player.fake_mouse = func() -> Vector2: return boss.global_position
	boss.idle_time = 999.0
	boss.can_move = false
	cue = player.get_node("DeflectCue")
	await frames(3)
	boss.global_position = player.global_position + Vector2(40, -110)
	await frames(2)


## Start one Warden attack and wait until the ring says "deflect NOW".
func attack_and_wait_for_window(move: int) -> bool:
	boss._start_combo([[move, 0.7]])
	for i in 200:
		await process_frame
		if cue.in_window:
			return true
	return false


func run() -> void:
	sfx = root.get_node("Sfx")
	await open()
	check("the hero has a deflect ring", cue != null and cue is Cue)
	check("nothing coming: the ring is hidden", not cue.visible)

	# ---------------- A NORMAL ATTACK ----------------
	boss._start_combo([[boss.Move.SLASH, 0.7]])
	var appeared_at := -1.0
	for i in 120:
		await process_frame
		if cue.visible and appeared_at < 0.0:
			appeared_at = cue.threat_time
		if cue.in_window:
			break
	check("an attack is coming: the ring appears early (%.2f s before the hit)" % appeared_at, appeared_at > 0.4 and appeared_at <= Cue.APPROACH + 0.02)
	check("...then snaps to DEFLECT NOW (%.2f s before)" % cue.threat_time, cue.in_window and cue.threat_time <= Cue.WINDOW)
	check("...gold, not red (it can be deflected)", not cue.threat_unblockable)
	check("...its notch points at the Warden", cue.threat_direction.dot((boss.global_position - player.global_position).normalized()) > 0.95)
	check("...a 'shing!' rings out", sfx.history.has("glint"))
	var glints := 0
	for c in arena.get_children():
		if c is Node2D and c.z_index == 20:
			glints += 1
	check("...and a glint flashes on his blade", glints >= 1)
	check("the ring and the blade flash agree (same moment)", absf(Cue.WINDOW - boss.DEFLECT_CUE) < 0.001)

	# ---------------- DEFLECT ON THE FLASH ----------------
	await frames(60)
	boss._change_state(0)
	await frames(30)
	var results: Array = []
	player.attack_resolved.connect(func(r, _a): results.append(r))
	await attack_and_wait_for_window(boss.Move.SLASH)
	player._start_deflect()
	await frames(40)
	check("pressing deflect the moment the ring flashes DEFLECTS the hit (%s)" % str(results), results.has("deflected") and not results.has("hit"))

	# ---------------- UNBLOCKABLE ----------------
	await open()
	await attack_and_wait_for_window(boss.Move.THRUST)
	check("an unblockable thrust: the ring turns RED (dodge!)", cue.threat_unblockable)

	# ---------------- SETTINGS ----------------
	var settings = root.get_node("Settings")
	settings.deflect_ring = false
	await open()
	boss._start_combo([[boss.Move.SLASH, 0.7]])
	var ever_visible := false
	for i in 60:
		await process_frame
		ever_visible = ever_visible or cue.visible
	check("turned off in Settings: no ring", not ever_visible)
	settings.save_settings()
	settings.deflect_ring = true
	settings.load_settings()
	check("...and that choice is saved", settings.deflect_ring == false)
	settings.deflect_ring = true

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings_%d.cfg" % OS.get_process_id()))
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
