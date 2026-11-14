extends SceneTree
const State = preload("res://scripts/pet_state.gd")
const Director = preload("res://scripts/behavior.gd")
const Creature = preload("res://scripts/creature.gd")
const Sound = preload("res://scripts/sound.gd")
var failures := 0
var checks := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1000, 900)
	var background := ColorRect.new()
	background.color = Color("142721")
	background.size = Vector2(1000,900)
	root.add_child(background)
	var poses := ["idle","sleep","stretch","drag","play","love","magic","yawn","fidget","sit","hop","eat"]
	var emotions := ["happy","sleepy","curious","surprised","excited","affectionate","curious","bored","annoyed","happy","excited","happy"]
	var sample: Node2D
	for index in range(12):
		var pet = State.new()
		pet.accessory = ["sprout","party","bow","scarf","none","crown","cape","none","bow","none","sprout","none"][index]
		pet.sleeping = index == 1
		var director = Director.new(1)
		director.enter(poses[index], emotions[index], 2)
		var avatar = Creature.new()
		avatar.state = pet
		avatar.director = director
		pet.stage = index/4
		avatar.position = Vector2(125+(index%4)*250, 205+(index/4)*280)
		root.add_child(avatar)
		var label := Label.new()
		label.text = emotions[index] + " / " + poses[index]
		label.position = avatar.position + Vector2(-85,25)
		root.add_child(label)
		if index == 4:
			sample = avatar
	await process_frame
	check(sample.state.play("ball"), "ball starts")
	check(sample.hit_toy(sample.ball), "ball responds to an actual hit")
	check(sample.ball_velocity.y < 0, "batting launches ball upward")
	check(not sample.hit_toy(Vector2(500,500)), "missed toy hit has no effect")
	sample.state.tick(1)
	sample.state.toy = "box"
	check(sample.hit_toy(Vector2(30,-25)), "box responds to taps")
	check(sample._pose() == "surprised", "box tap has a visible expression reaction")
	var audio = Sound.new()
	root.add_child(audio)
	check(audio.sounds.size() == 6, "six synthesized sound cues prepared")
	check(not audio.cue("happy", sample.state), "sound defaults to muted")
	sample.state.muted = false
	check(audio.cue("happy", sample.state), "opt-in sound can play")
	check(not audio.cue("happy", sample.state), "sound repetition is rate limited")
	sample.state.start_focus(1)
	audio.cooldown = 0
	check(not audio.cue("play", sample.state), "focus suppresses ordinary sound")
	sample.state.animations = false
	sample.look = Vector2(4,2)
	var animation_time: float = sample.elapsed
	sample._process(0.1)
	check(sample.elapsed == animation_time and sample.gaze == Vector2.ZERO, "animation toggle freezes clock and cursor eye motion")
	sample.state.animations = true
	if "--capture" in OS.get_cmdline_user_args():
		await create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.tools/preview-expressions.png")
	audio.player.stop()
	for child in root.get_children():
		child.queue_free()
	await process_frame
	print("Visual/toy/audio tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)
