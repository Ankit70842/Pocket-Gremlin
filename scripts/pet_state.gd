class_name PetState
extends RefCounted
## Pure companion simulation. Nothing here depends on a window or wall clock.

signal focus_completed
signal break_completed
signal reward_unlocked(item: String)

const FOODS := {"cookie": [25.0, 8.0], "berries": [18.0, 6.0], "soup": [32.0, 4.0], "broccoli": [20.0, -2.0]}
const FAVORITE_TOY := "box"
const REWARDS := {"none": 0, "sprout": 0, "party": 0, "bow": 0, "scarf": 30, "crown": 90, "cape": 160}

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
var affection: float = 30.0
var experience: int = 0
var memory: Dictionary = {"pets": 0, "meals": 0, "games": 0, "visits": 0, "toy_hits": 0}
var unlocked: Array = ["none", "sprout", "party", "bow"]
var food: String = "cookie"
var toy: String = "ball"
var game_cooldown: float = 0.0
var toy_cooldown: float = 0.0
var focus_phase: String = "focus"
var focus_minutes: int = 25
var break_minutes: int = 5
var focused_seconds: float = 0.0
var break_sessions: int = 0
var antics: bool = true
var wandering: bool = true
var animations: bool = true
var click_through: bool = true
var movement_speed: float = 28.0
var ui_scale: float = 1.0
var muted: bool = true
var volume: float = 0.35
var paused: bool = false
var stage: int = 0
var highest_stage: int = 0
var color_variant: String = "original"
var speech_enabled: bool = true
var chill_mode: bool = false
var shared_seconds: float = 0.0
var shared_credits: int = 0
var best_game_score: int = 0


func tick(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta) or paused:
		return
	# Credit actual shared app time conservatively; a resume/stall cannot farm hours.
	shared_seconds += minf(delta,5.0)
	var credits := int(shared_seconds / 300.0)
	if credits > shared_credits:
		friendship += credits-shared_credits
		gain_experience((credits-shared_credits)*2)
		shared_credits = credits
	# Chill preserves care progress without requiring feeding or attention.
	if not chill_mode:
		fullness = clampf(fullness - delta * 0.018, 0.0, 100.0)
		joy = clampf(joy - delta * 0.012, 0.0, 100.0)
	energy = clampf(energy + delta * (0.8 if sleeping else -0.025), 0.0, 100.0)
	pet_cooldown = maxf(0.0, pet_cooldown - delta)
	game_cooldown = maxf(0.0, game_cooldown - delta)
	toy_cooldown = maxf(0.0, toy_cooldown - delta)
	activity_left = maxf(0.0, activity_left - delta)
	if activity_left == 0.0:
		activity = "sleep" if sleeping else "idle"
	if energy < 8.0 and not sleeping and focus_left <= 0.0:
		sleeping = true
		activity = "sleep"
	if focus_left > 0.0 and not focus_paused:
		if focus_phase == "focus":
			focused_seconds += minf(delta, focus_left)
		focus_left = maxf(0.0, focus_left - delta)
		if focus_left == 0.0:
			if focus_phase == "focus":
				focus_sessions += 1
				friendship += 5
				gain_experience(8)
				joy = minf(100.0, joy + 15.0)
				focus_completed.emit()
			else:
				break_sessions += 1
				break_completed.emit()


func pet() -> bool:
	if pet_cooldown > 0.0:
		return false
	wake()
	joy = minf(100.0, joy + 8.0)
	friendship += 1
	affection = minf(100.0, affection + 3.0)
	memory["pets"] += 1
	gain_experience(2)
	pet_cooldown = 3.0
	perform("love", 2.0)
	return true


func feed(kind: String = "cookie") -> bool:
	if fullness > 90.0 or kind not in FOODS:
		return false
	wake()
	food = kind
	fullness = minf(100.0, fullness + FOODS[kind][0])
	joy = clampf(joy + FOODS[kind][1], 0.0, 100.0)
	if kind == "soup":
		energy = minf(100.0, energy + 5.0)
	friendship += 2
	memory["meals"] += 1
	gain_experience(4)
	perform("eat", 3.0)
	return true


func play(kind: String = "ball") -> bool:
	if energy < 15.0 or game_cooldown > 0.0 or kind not in ["ball", "feather", "box"]:
		return false
	wake()
	energy = maxf(0.0, energy - (4.0 if kind == FAVORITE_TOY else 8.0))
	joy = minf(100.0, joy + (18.0 if kind == FAVORITE_TOY else 15.0))
	friendship += 3 if kind == FAVORITE_TOY else 2
	toy = kind
	game_cooldown = 5.0
	memory["games"] += 1
	gain_experience(4)
	perform("play", 20.0)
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
	if minutes < 1 or minutes > 180 or focus_left > 0.0:
		return
	wake()
	focus_duration = minutes * 60.0
	focus_left = focus_duration
	focus_paused = false
	focus_phase = "focus"
	focus_minutes = minutes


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


func gain_experience(amount: int) -> void:
	experience = mini(1000000, experience + maxi(0, amount))
	for item in REWARDS:
		if experience >= REWARDS[item] and item not in unlocked:
			unlocked.append(item)
			reward_unlocked.emit(item)


func level() -> int:
	return 1 + int(sqrt(experience / 20.0))


func equip(item: String) -> bool:
	if item not in unlocked or item not in REWARDS:
		return false
	accessory = item
	return true


func bat_toy() -> bool:
	if activity != "play" or sleeping or toy_cooldown > 0.0:
		return false
	toy_cooldown = 0.8
	memory["toy_hits"] += 1
	joy = minf(100.0, joy + 2.0)
	gain_experience(1)
	return true


func start_break() -> bool:
	if focus_left > 0.0:
		return false
	focus_phase = "break"
	focus_duration = clampi(break_minutes, 1, 60) * 60.0
	focus_left = focus_duration
	focus_paused = false
	return true


func reset_timer() -> void:
	if focus_duration > 0.0:
		focus_left = focus_duration
		focus_paused = true


func eligible_stage() -> int:
	if experience >= 180 and friendship >= 45:
		return 2
	if experience >= 60 and friendship >= 15:
		return 1
	return 0


func change_stage(next: int, confirmed: bool = false) -> bool:
	if next < 0 or next > 2:
		return false
	if next > highest_stage:
		if not confirmed or next > eligible_stage():
			return false
		highest_stage = next
	stage = next
	return true
