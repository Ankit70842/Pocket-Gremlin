extends SceneTree
const State = preload("res://scripts/pet_state.gd")
const Store = preload("res://scripts/save_store.gd")
var checks := 0
var failures := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	var pet = State.new()
	pet.fullness = 20
	check(pet.feed("broccoli") and pet.joy < 70, "disliked food has a different response")
	check(not pet.feed("plastic"), "invalid food is rejected")
	check(pet.feed("cookie") and pet.memory.meals == 2, "favorite food and meal memory")
	check(not pet.equip("crown"), "locked outfit cannot be equipped")
	pet.gain_experience(90)
	check(pet.equip("crown") and pet.level() >= 3, "experience unlocks rewards and levels")
	pet.play("feather")
	check(pet.bat_toy() and not pet.bat_toy(), "interactive toys have a reward cooldown")
	check(not pet.play("ball"), "rapid toy restart cannot farm progression")
	pet.start_focus(2)
	check(pet.focus_left == 120, "custom focus duration accepted")
	pet.tick(121)
	check(pet.focus_sessions == 1 and pet.focused_seconds == 120, "focus stats count actual session time")
	check(pet.start_break(), "manual break starts")
	pet.tick(301)
	check(pet.break_sessions == 1 and pet.focus_sessions == 1, "breaks do not inflate focus stats")
	pet.start_focus(180)
	pet.tick(10)
	pet.reset_timer()
	check(pet.focus_paused and pet.focus_left == 10800, "reset returns to duration paused")
	pet.paused = true
	var energy: float = pet.energy
	pet.tick(30)
	check(pet.energy == energy and pet.focus_left == 10800, "global pause freezes needs and focus")
	var path := "user://upgrade-test-%d.json" % Time.get_ticks_usec()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":1,"friendship":42,"accessory":"party","joy":81}')
	file.close()
	var store = Store.new(path)
	var migrated = State.new()
	store.load_into(migrated)
	check(migrated.friendship == 42 and migrated.joy == 81 and migrated.accessory == "party", "legacy progress and outfit preserved")
	check(migrated.experience == 126 and "crown" in migrated.unlocked, "legacy friendship receives experience credit")
	migrated.affection = 88
	migrated.volume = 0.2
	migrated.paused = true
	check(store.save(migrated), "migrated save upgrades safely")
	check(FileAccess.file_exists(path+".v1-backup") and JSON.parse_string(FileAccess.get_file_as_string(path+".v1-backup")).get("friendship") == 42, "original v1 save is archived before migration")
	var loaded = State.new()
	store.load_into(loaded)
	check(loaded.affection == 88 and is_equal_approx(loaded.volume, 0.2), "new needs and preferences roundtrip")
	check(loaded.paused, "global pause survives restart")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":99,"friendship":1234}')
	file.close()
	check(not store.save(pet), "future save is never overwritten")
	check(FileAccess.get_file_as_string(path).contains("1234"), "future save bytes survive failed write")
	for suffix in ["", ".bak", ".tmp", ".v1-backup"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("Upgrade tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)
