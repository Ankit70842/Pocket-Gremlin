extends SceneTree
const State = preload("res://scripts/pet_state.gd")
const Director = preload("res://scripts/behavior.gd")
var failures := 0
var checks := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	var pet = State.new()
	var director = Director.new(42)
	director.react("pickup", pet)
	check(director.pose == "drag" and director.emotion == "surprised", "pickup surprises")
	director.react("landing", pet)
	check(director.pose == "land", "drop starts landing transition")
	director.tick(1, pet)
	check(director.pose != "land", "landing ends")
	pet.start_focus(25)
	director.react("play", pet)
	director.tick(0.1, pet)
	check(director.pose == "sit", "focus suppresses distracting activity")
	director.react("pet",pet)
	director.tick(0.1,pet)
	check(director.pose == "love", "focus still permits gentle direct affection")
	pet.cancel_focus()
	pet.toggle_sleep()
	director.tick(0.1, pet)
	check(director.pose == "sleep", "sleep outranks all idle choices")
	pet.energy = 100
	director.tick(91, pet)
	check(not pet.sleeping and director.pose == "stretch", "rested creature naturally wakes")
	pet.antics = false
	director.tick(10, pet)
	check(director.pose == "idle", "contextual behavior can be disabled")
	pet.antics = true
	director.idle_time = 0
	var previous := ""
	var seen := {}
	for index in range(30):
		director.remaining = 0
		director.decision_in = 0
		director.tick(0.1, pet, false, true)
		check(director.pose != previous and director.pose != "walk", "idles vary and pointer proximity prevents wandering")
		previous = director.pose
		seen[director.pose] = true
	check(seen.size() >= 5, "multiple different idle behaviors are reachable")
	pet.paused = true
	var time: float = director.pose_time
	director.tick(10, pet)
	check(director.pose_time == time, "pause freezes animation clock")
	print("Behavior tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)
