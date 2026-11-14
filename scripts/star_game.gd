extends RefCounted
signal finished(score: int)
var pet: RefCounted
var active := false
var remaining := 0.0
var score := 0
var target := Vector2.ZERO
var cooldown := 0.0
var restart_in := 0.0
var rng := RandomNumberGenerator.new()

func _init(state: RefCounted, seed_value: int = 0) -> void:
	pet = state
	if seed_value: rng.seed = seed_value
	else: rng.randomize()

func start() -> bool:
	if active or restart_in > 0 or pet.paused or pet.focus_left > 0 or pet.energy < 23: return false
	if not pet.play("ball"): return false
	active = true
	remaining = 20
	score = 0
	cooldown = 0
	_next()
	return true

func cancel() -> void:
	active = false
	remaining = 0

func _next() -> void:
	target = Vector2(rng.randf_range(-92,92),rng.randf_range(-150,-35))

func hit(point: Vector2) -> bool:
	if not active or pet.paused or cooldown > 0 or point.distance_to(target) > 24: return false
	score += 1
	cooldown = 0.3
	_next()
	return true

func tick(delta: float) -> void:
	if pet.paused or delta <= 0 or not is_finite(delta): return
	restart_in = maxf(0,restart_in-delta)
	cooldown = maxf(0,cooldown-delta)
	if not active: return
	remaining = maxf(0,remaining-delta)
	if remaining <= 0:
		active = false
		restart_in = 30
		pet.best_game_score = maxi(pet.best_game_score,score)
		pet.gain_experience(mini(8,score))
		pet.friendship += mini(3,score/3)
		pet.joy = minf(100,pet.joy+score)
		finished.emit(score)
