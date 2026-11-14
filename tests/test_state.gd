extends SceneTree

const State = preload("res://scripts/pet_state.gd")
var failures: int = 0
var checks: int = 0


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _initialize() -> void:
	var pet = State.new()
	check(pet.feed(), "hungry pet accepts a snack")
	check(not pet.feed(), "full pet refuses another snack")
	check(pet.fullness == 100.0, "food clamps at 100")
	check(pet.pet(), "first pet accepted")
	check(not pet.pet(), "rapid petting cannot farm friendship")
	pet.tick(3.1)
	check(pet.pet(), "petting recovers after cooldown")
	pet.energy = 7.0
	pet.tick(1.0)
	check(pet.sleeping, "exhausted creature sleeps")
	check(not pet.play(), "exhausted pet refuses play")
	pet.tick(200.0)
	check(pet.energy == 100.0, "sleep restores energy within bounds")
	pet.start_focus(1)
	pet.focus_paused = true
	pet.tick(60.0)
	check(pet.focus_left == 60.0, "paused focus does not advance")
	pet.focus_paused = false
	pet.tick(61.0)
	check(pet.focus_sessions == 1, "focus completion counted once")
	pet.tick(61.0)
	check(pet.focus_sessions == 1, "completion not repeated")
	pet.start_focus(0)
	check(pet.focus_left == 0.0, "unsupported duration rejected")
	pet.start_focus(15)
	pet.cancel_focus()
	check(pet.focus_left == 0.0, "focus cancellation clears timer")
	var before: float = pet.fullness
	pet.tick(-10.0)
	pet.tick(INF)
	check(pet.fullness == before, "invalid elapsed time ignored")
	pet.tick(100000.0)
	check(pet.fullness >= 0.0 and pet.joy >= 0.0, "needs stay nonnegative")
	var relaxed = State.new()
	relaxed.chill_mode = true
	var original_fullness: float = relaxed.fullness
	var original_joy: float = relaxed.joy
	relaxed.tick(600)
	check(relaxed.fullness == original_fullness and relaxed.joy == original_joy, "chill mode preserves care needs")
	check(relaxed.energy < 85, "chill retains natural energy and sleep rhythm")
	relaxed.chill_mode = false
	relaxed.tick(10)
	check(relaxed.fullness < original_fullness, "normal care remains available")
	print("State tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)
