extends SceneTree
## Short native workload observation; not a portable performance guarantee.
var app: Node

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	app = load("res://main.tscn").instantiate()
	app.store = load("res://scripts/save_store.gd").new("user://benchmark-%d.json" % Time.get_ticks_usec())
	root.add_child(app)
	await create_timer(1).timeout
	var results := []
	for phase in ["active","focus","sleep","tray"]:
		match phase:
			"focus": app._start_focus(25)
			"sleep":
				app.pet.cancel_focus()
				app.pet.sleeping = true
			"tray": app._hide_to_tray()
		await create_timer(0.5).timeout
		var start := Time.get_ticks_usec()
		var count := 0
		var total := 0.0
		var maximum := 0.0
		while Time.get_ticks_usec()-start < 5000000:
			await process_frame
			var work := Performance.get_monitor(Performance.TIME_PROCESS)*1000
			total += work
			maximum = maxf(maximum,work)
			count += 1
		var result := {"mode":phase,"frames":count,"fps":count/((Time.get_ticks_usec()-start)/1000000.0),"mean_frame_work_ms":total/maxi(1,count),"max_frame_work_ms":maximum,"static_memory_mb":OS.get_static_memory_usage()/1048576.0}
		results.append(result)
		print("BENCHMARK ",JSON.stringify(result))
	var file := FileAccess.open("res://.tools/benchmark.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(results,"\t"))
	file.close()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(app.store.path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(app.store.path+suffix))
	app.queue_free()
	await process_frame
	quit()
