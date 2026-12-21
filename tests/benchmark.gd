extends SceneTree
## BENCHMARK: plays each arena for 6 seconds and prints how long frames take
## and how many draw calls they need. Run it WITH a window (not headless):
##   Godot_console.exe --path . -s res://tests/benchmark.gd
## (ONLY=monk runs just one arena.) Lower numbers = faster.
var arenas := ["warden","jailer","rhino","archer","duelist","monk","widow","shaman","reaper","fox","toller","training"]
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # measure the real cost, not the 60 fps cap
	var only := OS.get_environment("ONLY")
	for a in arenas:
		if only != "" and a != only:
			continue
		var scene = load("res://levels/%s_arena.tscn" % a).instantiate()
		root.add_child(scene)
		current_scene = scene
		var p = scene.get_node("Player")
		p.respawn_on_death = true
		for i in 30:
			await process_frame
		var worst := 0.0
		var total := 0.0
		var proc := 0.0
		var phys := 0.0
		var draws := 0.0
		var n := 0
		var t0 := Time.get_ticks_usec()
		var last := t0
		while Time.get_ticks_usec() - t0 < 6_000_000:
			await process_frame
			var now := Time.get_ticks_usec()
			var dt := (now - last) / 1000.0
			last = now
			worst = maxf(worst, dt)
			total += dt
			proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			n += 1
		print("%-9s frame %.2f ms (worst %.1f) | scripts %.2f ms | physics %.2f ms | draw calls %d | nodes %d | objects %d" % [a, total / n, worst, proc / n, phys / n, int(draws / n), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
		scene.queue_free()
		for i in 5:
			await process_frame
	quit()
