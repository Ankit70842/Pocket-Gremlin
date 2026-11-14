extends SceneTree
const State = preload("res://scripts/pet_state.gd")
const Store = preload("res://scripts/save_store.gd")
const Atlas = preload("res://scripts/atlas_animation.gd")
var checks := 0
var failures := 0
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: "+message)
func _initialize() -> void:
	var pet = State.new()
	check(not pet.change_stage(2,true),"unearned evolution rejected")
	pet.experience = 200
	pet.friendship = 50
	check(pet.eligible_stage() == 2 and not pet.change_stage(1),"earned evolution still needs confirmation")
	check(pet.stage == 0,"preview eligibility does not mutate form")
	check(pet.change_stage(1,true) and pet.change_stage(0) and pet.change_stage(1),"earned forms are reversible")
	check(pet.change_stage(2,true) and pet.highest_stage == 2,"final stage recorded")
	var friend_before: int = pet.friendship
	for index in range(60): pet.tick(5)
	check(pet.friendship == friend_before+1,"shared time rewards companionship gradually")
	var path := "user://v3-test-%d.json" % Time.get_ticks_usec()
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string('{"version":2,"friendship":50,"experience":200,"accessory":"crown","unlocked":["crown"]}')
	file.close()
	var store = Store.new(path)
	var restored = State.new()
	store.load_into(restored)
	check(restored.experience == 200 and restored.friendship == 50 and restored.accessory == "crown","v2 migration preserves progress and outfit")
	check(restored.stage == 0 and restored.eligible_stage() == 2,"migration never auto-evolves")
	restored.change_stage(2,true)
	restored.color_variant = "moonlight"
	check(store.save(restored) and FileAccess.file_exists(path+".v2-backup"),"original v2 file archived")
	store.load_into(pet)
	check(pet.stage == 2 and pet.highest_stage == 2 and pet.color_variant == "moonlight","evolution and color persist")
	var animator = Atlas.new()
	animator.select("walk")
	check(animator.tick(0.01) != animator.tick(0.22),"walk uses different illustrated frames")
	animator.select("run")
	check(animator.tick(0.01) in [6,7],"run uses dedicated poses")
	for form in range(3):
		for index in range(24):
			check(Atlas.outline(form,index,1,false).size() >= 4,"sprite cell has an alpha-derived outline")
	for suffix in ["", ".bak", ".tmp", ".v2-backup"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Evolution/atlas tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL",checks])
	quit(1 if failures else 0)
