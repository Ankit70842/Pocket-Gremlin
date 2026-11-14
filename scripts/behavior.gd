extends RefCounted
## Priority state machine: direct actions > needs > quiet focus > varied idle.
## Inject a seed for repeatable tests; this never inspects other applications.

signal thought(text: String)
var pose: String = "idle"
var emotion: String = "curious"
var remaining: float = 0.0
var pose_time: float = 0.0
var idle_time: float = 0.0
var sleep_time: float = 0.0
var speech_cooldown: float = 70.0
var decision_in: float = 4.0
var last_idle: String = "idle"
var direction: float = 1.0
var rng := RandomNumberGenerator.new()

func _init(seed_value: int = 0) -> void:
	if seed_value:
		rng.seed = seed_value
	else:
		rng.randomize()

func enter(next: String, mood: String, duration: float) -> void:
	if pose != next:
		pose_time = 0.0
	pose = next
	emotion = mood
	remaining = duration

func react(event: String, pet: RefCounted) -> void:
	idle_time = 0.0
	match event:
		"pet": enter("love", "affectionate", 2.8)
		"spam": enter("fidget", "annoyed", 1.4)
		"pickup": enter("drag", "surprised", 120.0)
		"landing": enter("land", "surprised", 0.55)
		"drop": enter("fall", "surprised", 0.18)
		"feed": enter("eat", "annoyed" if pet.food == "broccoli" else "happy", 3.0)
		"play": enter("play", "excited", 20.0)
		"wake": enter("stretch", "sleepy", 2.0)
		"reward": enter("celebrate", "excited", 3.0)
		"cursor":
			if pose == "idle" and pet.antics and pet.focus_left <= 0:
				enter("look", "curious", 1.4)

func tick(delta: float, pet: RefCounted, room: bool = false, cursor_near: bool = false) -> void:
	if delta <= 0 or not is_finite(delta) or pet.paused:
		return
	pose_time += delta
	idle_time += delta
	speech_cooldown -= delta
	remaining = maxf(0.0, remaining - delta)
	if pose == "fall" and remaining == 0:
		enter("land","surprised",0.45)
		return
	if pet.sleeping:
		sleep_time += delta
		enter("sleep", "sleepy", 0)
		if sleep_time > 90 and pet.energy >= 98 and pet.antics:
			pet.wake()
			sleep_time = 0.0
			react("wake", pet)
		return
	sleep_time = 0.0
	if pose == "drag" and remaining > 0:
		return
	if pet.focus_left > 0:
		if pose in ["love","eat","land"] and remaining > 0:
			return
		enter("sit", "curious", 0)
		return
	if remaining > 0:
		if pose == "play" and pet.activity != "play":
			remaining = 0
		else:
			return
	if not pet.antics or not pet.animations:
		enter("idle", "happy", 0)
		return
	if idle_time > 300 or pet.energy < 12:
		pet.toggle_sleep()
		enter("sleep", "sleepy", 0)
		return
	if pet.chill_mode:
		emotion = "happy"
	elif pet.fullness < 25:
		emotion = "bored"
	elif pet.energy < 30:
		emotion = "sleepy"
	elif pet.joy < 35:
		emotion = "bored"
	else:
		emotion = "happy"
	decision_in -= delta
	if decision_in > 0:
		enter("idle", emotion, 0)
		return
	decision_in = rng.randf_range(4.0, 9.0)
	var choices := ["look", "fidget", "stretch", "yawn", "sit", "hop"]
	if not room and pet.wandering and not pet.reduced_motion and not cursor_near:
		choices.append("walk")
		if pet.highest_stage >= 1: choices.append("run")
	if pet.experience >= 60:
		choices.append("magic")
	choices.erase(last_idle)
	var next: String = choices[rng.randi_range(0, choices.size() - 1)]
	last_idle = next
	direction = -1.0 if rng.randf() < 0.5 else 1.0
	enter(next, "curious" if next in ["look", "magic"] else emotion, rng.randf_range(1.6, 3.5))
	if not pet.chill_mode and speech_cooldown <= 0 and rng.randf() < 0.35:
		var lines := ["Checking for imaginary crumbs.", "A tiny stretch. A huge achievement.", "My schedule has a snack-shaped hole.", "You are my favorite furniture-adjacent person."]
		thought.emit(lines[rng.randi_range(0, lines.size()-1)])
		speech_cooldown = rng.randf_range(90.0, 160.0)
