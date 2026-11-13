class_name PetState
extends RefCounted
## Pure companion simulation. Nothing here depends on a window or wall clock.

signal focus_completed

var fullness: float = 75.0
var energy: float = 85.0
var joy: float = 70.0
var friendship: int = 0
var sleeping: bool = false
var activity: String = "idle"
var activity_left: float = 0.0
var focus_left: float = 0.0
var focus_duration: float = 0.0
var focus_paused: bool = false
var focus_sessions: int = 0
var accessory: String = "none"
var reduced_motion: bool = false
var always_on_top: bool = true
var room_mode: bool = false
var window_position := Vector2i(-1, -1)
var pet_cooldown: float = 0.0


func tick(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	fullness = clampf(fullness - delta * 0.018, 0.0, 100.0)
	joy = clampf(joy - delta * 0.012, 0.0, 100.0)
	energy = clampf(energy + delta * (0.8 if sleeping else -0.025), 0.0, 100.0)
	pet_cooldown = maxf(0.0, pet_cooldown - delta)
	activity_left = maxf(0.0, activity_left - delta)
	if activity_left == 0.0:
		activity = "sleep" if sleeping else "idle"
	if energy < 8.0 and not sleeping and focus_left <= 0.0:
		sleeping = true
		activity = "sleep"
	if focus_left > 0.0 and not focus_paused:
		focus_left = maxf(0.0, focus_left - delta)
		if focus_left == 0.0:
			focus_sessions += 1
			friendship += 5
			joy = minf(100.0, joy + 15.0)
			focus_completed.emit()


func pet() -> bool:
	if pet_cooldown > 0.0:
		return false
	wake()
	joy = minf(100.0, joy + 8.0)
	friendship += 1
	pet_cooldown = 3.0
	perform("love", 2.0)
	return true


func feed() -> bool:
	if fullness > 90.0:
		return false
	wake()
	fullness = minf(100.0, fullness + 25.0)
	joy = minf(100.0, joy + 5.0)
	friendship += 2
	perform("eat", 3.0)
	return true


func play() -> bool:
	if energy < 15.0:
		return false
	wake()
	energy = maxf(0.0, energy - 8.0)
	joy = minf(100.0, joy + 15.0)
	friendship += 2
	perform("play", 6.0)
	return true


func perform(next: String, duration: float) -> void:
	activity = next
	activity_left = duration


func wake() -> void:
	sleeping = false
	activity = "idle"
	activity_left = 0.0


func toggle_sleep() -> void:
	if sleeping:
		wake()
	else:
		sleeping = true
		perform("sleep", 0.0)


func start_focus(minutes: int) -> void:
	if minutes not in [1, 15, 25, 45]:
		return
	wake()
	focus_duration = minutes * 60.0
	focus_left = focus_duration
	focus_paused = false


func cancel_focus() -> void:
	focus_left = 0.0
	focus_duration = 0.0
	focus_paused = false


func mood() -> String:
	if sleeping:
		return "Dreaming of snacks"
	if focus_left > 0.0:
		return "Keeping you company"
	if fullness < 25.0:
		return "A little peckish"
	if energy < 25.0:
		return "Running on one brain cell"
	if joy < 25.0:
		return "Could use a little love"
	return "Content. Suspiciously so."


func bond() -> String:
	if friendship >= 50:
		return "Partners in chaos"
	if friendship >= 15:
		return "Certified snack provider"
	return "Getting acquainted"
