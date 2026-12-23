extends SceneTree
## Builds the game's sounds into res://audio/sfx (run tools/build_sounds.sh).
## ONLY=hit,slam  builds just the names containing one of those words.
const Recipes = preload("res://tools/sound_recipes.gd")
const OUT := "res://audio/sfx"
var jobs: Array = []
var report: Array = []

func _initialize() -> void:
	var only := OS.get_environment("ONLY").split(",", false)
	for sound in Recipes.LIST:
		var wanted: bool = only.is_empty()
		for word in only:
			wanted = wanted or sound.contains(word)
		if wanted:
			for take in (1 if OS.has_environment("DRAFT") else int(Recipes.LIST[sound][0])):
				jobs.append([sound, take])
	report.resize(jobs.size())
	var t0 := Time.get_ticks_msec()
	var group := WorkerThreadPool.add_group_task(_one, jobs.size(), maxi(OS.get_processor_count() - 2, 2))
	WorkerThreadPool.wait_for_group_task_completion(group)
	var bytes: int = 0
	for i in jobs.size():
		var wav: AudioStreamWAV = report[i]
		if wav == null:
			print("FAILED ", jobs[i])
			continue
		bytes += wav.data.size()
		ResourceSaver.save(wav, "%s/%s_%d.res" % [OUT, jobs[i][0], jobs[i][1]], ResourceSaver.FLAG_COMPRESS)
	print("built %d files, %.1f MB, %.1f s" % [jobs.size(), bytes / 1048576.0, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


func _one(i: int) -> void:
	report[i] = Recipes.new().build(jobs[i][0], jobs[i][1])
