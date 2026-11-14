extends SceneTree

const State = preload("res://scripts/pet_state.gd")
const Store = preload("res://scripts/save_store.gd")
var failures: int = 0
var checks: int = 0


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func write(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _initialize() -> void:
	var path := "user://test-save-%d.json" % Time.get_ticks_usec()
	var store = Store.new(path)
	var pet = State.new()
	store.load_into(pet)
	check(store.status == "new", "missing save starts fresh")
	pet.friendship = 42
	pet.accessory = "sprout"
	pet.chill_mode = true
	pet.window_position = Vector2i(-500, 250)
	pet.start_focus(25)
	pet.tick(10.0)
	check(store.save(pet), "first save succeeds")
	var restored = State.new()
	store.load_into(restored)
	check(restored.friendship == 42 and restored.accessory == "sprout", "progress and outfit roundtrip")
	check(restored.chill_mode, "chill preference roundtrips without resetting progress")
	check(restored.window_position == pet.window_position, "negative monitor coordinates roundtrip")
	check(restored.focus_left == 1490.0 and restored.focus_paused, "focus restored paused")
	pet.friendship = 50
	check(store.save(pet), "replacement save succeeds")
	store.load_into(restored)
	check(restored.friendship == 50, "replacement contains latest state")
	write(path, "{broken")
	store.load_into(restored)
	check(store.status == "recovered" and restored.friendship == 42, "corrupt primary uses previous valid backup")
	check(store.save(restored), "recovered state can be saved")
	write(path, '{"version":1,"fullness":-10,"energy":999,"joy":"bad","friendship":-1,"sleeping":"yes","accessory":"bad","position":[{},3],"focus_left":9999,"focus_duration":60}')
	var malformed = State.new()
	store.load_into(malformed)
	check(malformed.fullness == 0.0 and malformed.energy == 100.0, "needs clamped")
	check(malformed.joy == 70.0 and not malformed.sleeping, "wrong types use defaults")
	check(malformed.friendship == 0 and malformed.accessory == "none", "invalid progression sanitized")
	check(malformed.focus_left == 60.0, "focus cannot exceed its duration")
	write(path, '{"version":999}')
	store.load_into(malformed)
	check(store.status == "recovered", "unknown version falls back to backup")
	write(path + ".bak", "[]")
	store.load_into(malformed)
	check(store.status == "damaged", "two invalid saves handled without crash")
	var impossible = Store.new("user://missing-folder/no-save.json")
	check(not impossible.save(pet) and not impossible.last_error.is_empty(), "write failure surfaced")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("Save tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)
