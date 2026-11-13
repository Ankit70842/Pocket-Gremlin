extends SceneTree
## Run with -- --capture for native render snapshots in .tools/.

const Store = preload("res://scripts/save_store.gd")
var failures: int = 0
var checks: int = 0
var app: Node


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	app = load("res://main.tscn").instantiate()
	app.store = Store.new("user://app-test-%d.json" % Time.get_ticks_usec())
	root.add_child(app)
	await process_frame
	await process_frame
	check(app.room_open and root.size == Vector2i(420, 700), "room starts at intended size")
	var room: Control = app.ui.get_node("Room")
	check(room.position.y + room.size.y <= 700, "room controls fit inside window")
	var friendship_before: int = app.pet.friendship
	var press := InputEventMouseButton.new()
	press.position = app.creature.position
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	app._input(press)
	app._drag_to(app.press_mouse + Vector2i(-40, 20))
	check(app.dragging, "movement over threshold begins drag")
	var release := InputEventMouseButton.new()
	release.position = app.creature.position
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	app._input(release)
	check(not app.dragging and not app.pressed and app.pet.friendship == friendship_before, "drag release does not count as petting")
	app._pet()
	check(app.pet.friendship == 1, "pet gesture reaches simulation")
	app._feed()
	check(app.pet.fullness > 99.0, "snack control feeds creature")
	app._play()
	check(app.pet.activity == "play", "ball control starts play")
	app._sleep()
	check(app.pet.sleeping, "nap control sleeps")
	app._sleep()
	check(not app.pet.sleeping, "wake control wakes")
	app._start_focus(1)
	app._pause_focus()
	check(app.pet.focus_paused, "pause control pauses")
	app._pause_focus()
	app.pet.tick(61.0)
	check(app.pet.focus_sessions == 1 and app.speech.text.contains("We did it"), "completion celebrates")
	var outfits: OptionButton = room.find_child("Outfits", true, false)
	outfits.select(1)
	outfits.item_selected.emit(1)
	check(app.pet.accessory == "sprout", "wardrobe selection reaches character")
	app._say("Oh. You live here too?", 30.0)
	if "--capture" in OS.get_cmdline_user_args():
		await _capture("room")
	app._toggle_room()
	await process_frame
	check(root.size == Vector2i(240, 270) and not room.visible, "desktop mode hides room and resizes")
	check(not root.mouse_passthrough_polygon.is_empty(), "desktop input area follows companion footprint")
	press.position = Vector2(120, 246)
	app._input(press)
	check(not app.pressed, "room button is excluded from creature hit area")
	app.idle_time = 1000.0
	app._focus_completed()
	check(app.idle_time == 0.0, "completion resets inactivity so celebration is not replaced by sleep")
	if "--capture" in OS.get_cmdline_user_args():
		await _capture("desktop")
	app._toggle_backdrop()
	check(app.pet.room_mode, "opaque backdrop can be enabled")
	check(root.mouse_passthrough_polygon.is_empty(), "backdrop restores full window input")
	app._save()
	var restored = load("res://scripts/pet_state.gd").new()
	app.store.load_into(restored)
	check(restored.accessory == "sprout" and restored.friendship == app.pet.friendship, "app saves current progress")
	for suffix in ["", ".bak", ".tmp"]:
		var file_path: String = app.store.path + suffix
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
	app.queue_free()
	await process_frame
	print("App integration tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)


func _capture(name: String) -> void:
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://.tools/preview-%s.png" % name)
