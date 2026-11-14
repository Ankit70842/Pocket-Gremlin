extends SceneTree
const Motion = preload("res://scripts/motion.gd")
const State = preload("res://scripts/pet_state.gd")
const Game = preload("res://scripts/star_game.gd")
var checks := 0
var failures := 0
func check(value: bool, message: String) -> void:
	checks += 1
	if not value: failures += 1; printerr("FAIL: "+message)
func _initialize() -> void:
	var motion = Motion.new()
	motion.tick(0.016,50)
	check(motion.velocity > 0 and motion.velocity < 50,"walk accelerates")
	for index in range(60): motion.tick(0.016,50)
	check(is_equal_approx(motion.velocity,50),"walk reaches cruise speed")
	motion.tick(0.016,-50)
	check(motion.velocity > 0 and motion.facing == 1,"reversal brakes before turning")
	for index in range(60): motion.tick(0.016,-50)
	check(motion.velocity < 0 and motion.facing == -1,"turn completes naturally")
	for index in range(60): motion.tick(0.016,0)
	check(motion.velocity == 0,"deceleration comes to rest")
	var pet = State.new()
	var box_fan = State.new()
	box_fan.play("box")
	check(box_fan.energy == 81 and box_fan.friendship == 3,"favorite toy is gentler and earns extra affection")
	var game = Game.new(pet,42)
	check(game.start(),"rested pet starts star catch")
	check(not game.start(),"cannot restart an active round")
	check(not game.hit(Vector2(400,400)),"misses do not score")
	check(game.hit(game.target) and game.score == 1,"target hit scores")
	check(not game.hit(game.target),"hit cooldown blocks rapid farming")
	pet.paused = true
	game.tick(5)
	check(game.remaining == 20,"global pause freezes game")
	pet.paused = false
	game.tick(21)
	var experience: int = pet.experience
	game.tick(21)
	check(pet.best_game_score == 1 and pet.experience == experience,"round rewards happen once")
	check(not game.start(),"post-round rest cooldown")
	game.tick(31)
	pet.start_focus(1)
	check(not game.start(),"mini-game cannot interrupt focus")
	pet.cancel_focus()
	pet.game_cooldown = 0
	pet.energy = 20
	check(not game.start(),"mini-game reserves enough energy to stay awake")
	pet.energy = 85
	game.restart_in = 0
	check(game.start(),"new round starts after rest")
	game.cancel()
	check(not game.active and game.remaining == 0,"round cancellation leaves no active targets")
	print("Motion/game tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL",checks])
	quit(1 if failures else 0)
