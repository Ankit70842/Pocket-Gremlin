extends Node2D
const State = preload("res://scripts/pet_state.gd")
const Creature = preload("res://scripts/creature.gd")
const Store = preload("res://scripts/save_store.gd")
const Director = preload("res://scripts/behavior.gd")
const Interface = preload("res://scripts/room_ui.gd")
const Desktop = preload("res://scripts/desktop.gd")
const Sound = preload("res://scripts/sound.gd")
const Motion = preload("res://scripts/motion.gd")
const StarGame = preload("res://scripts/star_game.gd")
const INK := Color("554660")
const MUTED := Color("8c7f91")
const MINT := Color("c9dfce")
var pet = State.new()
var store = Store.new()
var director = Director.new()
var desktop = Desktop.new()
var interface = Interface.new()
var motion = Motion.new()
var game: RefCounted
var creature: Node2D
var sound: Node
var speech: Label
var pressed := false
var dragging := false
var press_mouse := Vector2i.ZERO
var press_window := Vector2i.ZERO
var hidden_to_tray := false
var tray_available := false
var actual_scale := 1.0
var layout_running := false
var style_running := false
var style_revision := 0
var quitting := false
var last_screen := -1
var message_time := 0.0
var save_elapsed := 0.0
var refresh_in := 0.0
var save_warning_shown := false
var cursor_near := false
var petting_left := 0.0
var stroke_distance := 0.0
var last_pointer := Vector2.ZERO
var pending_rewards: Array[String] = []
var last_activity := ""
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	store.load_into(pet)
	pet.memory.visits += 1
	get_viewport().transparent_bg = true
	get_viewport().gui_embed_subwindows = DisplayServer.get_name() == "headless"
	get_window().min_size = Vector2i(130,145)
	get_window().close_requested.connect(_quit)
	get_window().always_on_top = pet.always_on_top
	sound = Sound.new()
	add_child(sound)
	game = StarGame.new(pet)
	game.finished.connect(func(score: int):
		director.react("reward",pet)
		_say("%d stars! Best: %d. Tiny paws, big talent." % [score,pet.best_game_score],7)
		_save())
	creature = Creature.new()
	creature.state = pet
	creature.director = director
	creature.game = game
	add_child(creature)
	speech = _label("",13)
	speech.position = Vector2(8,4)
	speech.size = Vector2(244,44)
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech.add_theme_stylebox_override("normal",_style(Color("fcf8f1"),15))
	speech.visible = false
	add_child(speech)
	interface.build(self)
	_connect_pet()
	director.thought.connect(func(text: String):
		if not hidden_to_tray and message_time <= 0 and not interface.busy(): _say(text))
	creature.silhouette_changed.connect(_update_mouse_region)
	tray_available = desktop.attach_tray(self)
	_layout()
	var area: Rect2i = desktop.monitor_rects()[0]
	get_window().position = area.end-get_window().size-Vector2i(24,12) if pet.window_position == Vector2i(-1,-1) else pet.window_position
	_layout()
	if get_window().has_signal("dpi_changed"):
		get_window().connect("dpi_changed",func():
			desktop.bridge("info",get_window())
			if not pressed: _layout.call_deferred())
	if store.status in ["recovered","damaged"]:
		_say("Recovered our last safe save." if store.status == "recovered" else "Save unreadable. Starting a new little chapter.",10)
	print("Pocket Gremlin 0.3 ready. Illustrated frames; Windows bridge: ",not desktop.bridge_state.is_empty())

func _connect_pet() -> void:
	pet.focus_completed.connect(_focus_completed)
	pet.break_completed.connect(func(): _say("Break complete. Ready when you are.",7); _save())
	pet.reward_unlocked.connect(func(item: String): pending_rewards.append(item))

func _style(color: Color, radius: int = 16) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	box.shadow_color = Color(0.22,0.15,0.25,0.15)
	box.shadow_size = 4
	return box

func _track_style(color: Color) -> StyleBoxFlat:
	var box := _style(color,4)
	box.content_margin_left = 0
	box.content_margin_right = 0
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	box.shadow_size = 0
	return box

func _label(text: String, size: int = 13, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 30
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",12)
	button.add_theme_color_override("font_color",INK)
	for state_name in ["normal","hover","pressed"]:
		var box := _style({"normal":Color("f0ece7"),"hover":Color("dfebdf"),"pressed":Color("cbdccc")}[state_name],9)
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		box.content_margin_left = 9
		box.content_margin_right = 9
		button.add_theme_stylebox_override(state_name,box)
	button.pressed.connect(callback)
	return button

func _layout() -> void:
	if layout_running: return
	layout_running = true
	var window := get_window()
	if window.current_screen != last_screen:
		desktop.bridge("info",window)
		last_screen = window.current_screen
	var area: Rect2i = desktop.area_for(window.position,window.size,desktop.monitor_rects())
	var dpi: float = float(desktop.bridge_state.get("dpi",96))/96.0
	actual_scale = desktop.fit_scale(Vector2i(260,290),pet.ui_scale*dpi,area)
	window.content_scale_size = Vector2i(260,290)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.size = Vector2i(Vector2(260,290)*actual_scale)
	creature.position = Vector2(130,242)
	_clamp_window()
	_update_mouse_region()
	queue_redraw()
	_request_style()
	layout_running = false

func _request_style() -> void:
	style_revision += 1
	if not style_running: _apply_styles()

func _apply_styles() -> void:
	style_running = true
	var handled := -1
	while handled != style_revision:
		handled = style_revision
		var request: Dictionary = desktop.bridge("toolwindow",get_window())
		if request.has("pid"): await desktop.wait_job(request.pid,get_window())
	style_running = false

func _wait_styles() -> void:
	var deadline := Time.get_ticks_msec()+3500
	while style_running and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame

func _draw() -> void:
	if pet.room_mode: draw_style_box(_style(Color("f4efe8"),24),Rect2(0,0,260,290))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var local: Vector2 = event.position-creature.position
		var over_pet: bool = creature.hit_body(local)
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and over_pet:
			interface.show_settings()
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and creature.hit_toy(local):
				if not game.active: director.react("play",pet)
				sound.cue("play",pet)
				return
			if event.pressed and over_pet and not pet.paused:
				pressed = true
				press_mouse = DisplayServer.mouse_get_position()
				press_window = get_window().position
			elif not event.pressed and pressed:
				if dragging: director.react("drop",pet)
				else: interface.show_menu()
				pressed = false
				dragging = false
				_layout()
			elif event.pressed and not over_pet:
				interface.menu.hide()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		interface.dismiss()

func _process(delta: float) -> void:
	pet.tick(delta)
	game.tick(delta)
	save_elapsed += delta
	if save_elapsed >= 30:
		save_elapsed = 0
		_save()
	Engine.max_fps = 5 if hidden_to_tray else (30 if interface.busy() or interface.timer.visible else (5 if pet.paused else (15 if pet.sleeping or pet.focus_left > 0 else 30)))
	if hidden_to_tray: return
	if get_window().mode == Window.MODE_MINIMIZED and tray_available:
		_hide_to_tray()
		return
	if pressed: _drag_to(DisplayServer.mouse_get_position())
	var pointer := Vector2(DisplayServer.mouse_get_position()-get_window().position)/actual_scale-creature.position
	creature.pointer = pointer
	creature.look = pointer/32.0 if pet.antics else Vector2.ZERO
	var near: bool = creature.hit_body(pointer)
	if near and not cursor_near and pet.antics: director.react("cursor",pet)
	cursor_near = near
	if not pet.paused:
		petting_left = maxf(0,petting_left-delta)
		if petting_left > 0 and near:
			stroke_distance += minf(25,pointer.distance_to(last_pointer))
			if stroke_distance > 45 and pet.pet_cooldown <= 0:
				_pet()
				stroke_distance = 0
		last_pointer = pointer
		message_time = maxf(0,message_time-delta)
		director.tick(delta,pet,interface.busy(),near)
	if speech.visible != (message_time > 0 and pet.speech_enabled):
		speech.visible = message_time > 0 and pet.speech_enabled
		_update_mouse_region()
	if pet.activity != last_activity:
		last_activity = pet.activity
		_update_mouse_region()
	_wander(delta)
	if not pending_rewards.is_empty() and pet.focus_left <= 0 and not pet.paused:
		_say("New outfit: %s!" % ", ".join(pending_rewards),7)
		director.react("reward",pet)
		sound.cue("unlock",pet,true)
		pending_rewards.clear()
	refresh_in -= delta
	if refresh_in <= 0:
		refresh_in = 0.25
		_refresh()

func _drag_to(mouse_position: Vector2i) -> void:
	var offset := mouse_position-press_mouse
	if offset.length() > 6 and not dragging:
		dragging = true
		pet.wake()
		motion.stop()
		interface.dismiss()
		director.react("pickup",pet)
		sound.cue("surprise",pet)
	if dragging:
		get_window().position = desktop.clamp_position(press_window+offset,get_window().size,desktop.monitor_rects())

func _update_mouse_region() -> void:
	if not is_instance_valid(creature): return
	if pet.room_mode or not pet.click_through:
		get_window().mouse_passthrough_polygon = PackedVector2Array()
		return
	var points := PackedVector2Array()
	for point in creature.current_outline: points.append(creature.position+point+creature.body_offset)
	if creature.blend > 0:
		var previous_scale: float = [0.72,0.79,0.86][creature.previous_stage]
		for point in creature.Atlas.outline(creature.previous_stage,creature.previous_frame,previous_scale,creature.facing < 0):
			points.append(creature.position+point+creature.body_offset)
	# Include layers outside the body: hat, shadow, active toy and transient thought.
	if pet.accessory not in ["none","bow","scarf","cape"]:
		var data: Dictionary = creature.Atlas.frame_data(pet.stage,creature.frame_index)
		var anchor: Vector2 = Vector2(data.head[0]-128,data.head[1]-data.baseline)*creature.model_scale()
		if creature.facing < 0: anchor.x *= -1
		anchor += creature.position
		for corner in [Vector2(-30,-42),Vector2(30,-42),Vector2(30,6),Vector2(-30,6)]: points.append(anchor+corner)
	for point in [Vector2(-61,-4),Vector2(61,-4),Vector2(61,9),Vector2(-61,9)]: points.append(creature.position+point)
	if pet.accessory == "cape":
		for point in [Vector2(-70,-80),Vector2(70,-80),Vector2(70,3),Vector2(-70,3)]: points.append(creature.position+point)
	if pet.activity == "play" or game.active:
		for point in [Vector2(-122,-173),Vector2(122,-173),Vector2(122,15),Vector2(-122,15)]: points.append(creature.position+point)
	if speech != null and speech.visible:
		for point in [Vector2(4,0),Vector2(256,0),Vector2(256,51),Vector2(4,51)]: points.append(point)
	var hull := Geometry2D.convex_hull(points)
	var expanded := Geometry2D.offset_polygon(hull,2.0)
	if not expanded.is_empty(): hull = expanded[0]
	for index in range(hull.size()): hull[index] *= actual_scale
	get_window().mouse_passthrough_polygon = hull

func _wander(delta: float) -> void:
	var blocked: bool = pressed or cursor_near or interface.busy() or pet.paused or not pet.wandering or not pet.animations or pet.sleeping or pet.reduced_motion or pet.focus_left > 0 or game.active
	var desired := 0.0
	if not blocked and director.pose in ["walk","run"]:
		desired = director.direction*pet.movement_speed*actual_scale*(1.8 if director.pose == "run" else 1.0)
	var step: int = motion.tick(delta,desired)
	creature.walking = absf(motion.velocity) > 1 and not blocked
	creature.running = absf(motion.velocity) > pet.movement_speed*actual_scale*1.15 and not blocked
	creature.movement_direction = motion.facing
	if not pressed and step != 0:
		var current := get_window().position
		var area: Rect2i = desktop.area_for(current,get_window().size,desktop.monitor_rects())
		var areas: Array[Rect2i] = [area]
		var candidate := current+Vector2i(step,0)
		get_window().position = desktop.clamp_position(candidate,get_window().size,areas)
		if get_window().position != candidate:
			motion.stop()
			director.direction *= -1
			director.enter("look","curious",1.4)

func _clamp_window() -> void:
	get_window().position = desktop.clamp_position(get_window().position,get_window().size,desktop.monitor_rects())

func _refresh() -> void:
	interface.refresh()
	if game.active and pet.speech_enabled:
		speech.text = "Star catch · %d stars · %ds" % [game.score,ceili(game.remaining)]
		speech.visible = true
		message_time = 0.5
		_update_mouse_region()

func _say(message: String, duration: float = 4.0) -> void:
	if speech == null or not pet.speech_enabled or pet.chill_mode: return
	speech.text = message
	message_time = duration
	speech.visible = not hidden_to_tray
	_update_mouse_region()

func _pet() -> void:
	if pet.paused: return
	if pet.pet():
		director.react("pet",pet)
		sound.cue("happy",pet)
		var lines := ["Mrrp. One whole affection!","The ears approve.","A tiny cloud of happiness."] if pet.friendship < 45 else ["My favorite person. Found you.","Always room for one more cuddle.","We make a pretty good little team."]
		_say(lines[rng.randi_range(0,lines.size()-1)])
	else:
		director.react("spam",pet)
		_say("Gently. Mostly fluff in here.",2)

func _feed() -> void:
	if pet.paused: return
	if pet.feed(interface.food_choice):
		director.react("feed",pet)
		sound.cue("eat",pet)
		_say({"cookie":"Cookie! My favorite little constellation.","berries":"Sweet little forest treasures.","soup":"Warm tummy. Warm heart.","broccoli":"A tiny tree? I have questions."}[pet.food])
	else: _say("Still full. Maybe a little later?")

func _play() -> void:
	if pet.paused: return
	if pet.play(interface.toy_choice):
		director.react("play",pet)
		sound.cue("play",pet)
		_say({"ball":"Tap the ball. I'll almost catch it!","feather":"A suspiciously tiny bird…","box":"Tap my box. Luxury cloud housing."}[pet.toy],5)
	else: _say("A little rest first. Then adventures.")

func _start_game() -> void:
	if game.start():
		director.react("play",pet)
		_say("Catch the stars! Twenty little seconds.",4)
		_update_mouse_region()
	else: _say("Rest a moment, or finish our focus first.")

func _sleep() -> void:
	if pet.paused: return
	game.cancel()
	pet.toggle_sleep()
	if not pet.sleeping: director.react("wake",pet)
	sound.cue("sleep",pet)
	_say("Just borrowing a dream." if pet.sleeping else "New day. Same excellent ears.")

func _evolve(form: int) -> void:
	if pet.change_stage(form,true):
		director.react("reward",pet)
		sound.cue("unlock",pet,true)
		creature._update_outline()
		creature.queue_redraw()
		_say("Still me. A little more wonder.",7)
		_save()

func _setting(key: String, value: Variant) -> void:
	pet.set(key,value)
	if key == "always_on_top":
		get_window().always_on_top = pet.always_on_top
		_request_style()
	if key == "ui_scale": _layout()
	if key in ["room_mode","click_through"]: _update_mouse_region(); queue_redraw()
	if key == "speech_enabled" and not value: speech.hide(); message_time = 0; _update_mouse_region()
	if key == "chill_mode" and value: speech.hide(); message_time = 0; _update_mouse_region()
	if key in ["muted","paused"] and value: sound.player.stop()
	if key == "volume": sound.player.volume_db = linear_to_db(maxf(0.0001,pet.volume))
	creature.queue_redraw()
	_refresh()

func _start_focus(minutes: int) -> void:
	if pet.focus_left > 0: _say("Stop our current session first."); return
	game.cancel()
	pet.start_focus(minutes)
	_say("You focus. I'll keep a little company.",4)
	_save()

func _start_break() -> void:
	if pet.start_break(): _say("Stretch. Breathe. Tiny snack?")
	else: _say("Stop our current timer before a break.")

func _pause_focus() -> void:
	if pet.focus_left > 0: pet.focus_paused = not pet.focus_paused
	_save()

func _reset_timer() -> void:
	pet.reset_timer()
	_save()

func _stop_focus() -> void:
	pet.cancel_focus()
	_save()

func _focus_completed() -> void:
	director.idle_time = 0
	director.react("reward",pet)
	pet.perform("love",5)
	_say("We did it! A little brighter together.",8)
	sound.cue("unlock",pet,true)
	_save()

func _hide_to_tray() -> void:
	if not tray_available: _say("Tray unavailable here."); return
	interface.dismiss()
	pressed = false
	dragging = false
	hidden_to_tray = true
	motion.stop()
	creature.set_process(false)
	_save()
	await _wait_styles()
	var result: Dictionary = desktop.bridge("hide",get_window())
	if result.has("pid"):
		if not await desktop.wait_job(result.pid,get_window()): get_window().mode = Window.MODE_MINIMIZED
	else: get_window().mode = Window.MODE_MINIMIZED

func _restore_from_tray() -> void:
	get_window().mode = Window.MODE_WINDOWED
	_layout()
	await _wait_styles()
	var result: Dictionary = desktop.bridge("show",get_window())
	if result.has("pid"): await desktop.wait_job(result.pid,get_window())
	hidden_to_tray = false
	creature.set_process(true)
	get_window().grab_focus()

func _move_monitor(index: int) -> void:
	var areas: Array[Rect2i] = desktop.monitor_rects()
	if index >= 0 and index < areas.size():
		get_window().position = areas[index].position+Vector2i(20,20)
		_layout()
		_save()

func _reset_progress() -> void:
	if store._future_version(store.path): _say("A newer version owns this save. Kept safe."); return
	_save()
	if FileAccess.file_exists(store.path):
		var archive: String = store.path+".before-reset-%d-%d" % [Time.get_unix_time_from_system(),Time.get_ticks_usec()]
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(store.path),ProjectSettings.globalize_path(archive)) != OK:
			_say("Couldn't preserve a backup. Reset cancelled.")
			return
	var fresh = State.new()
	for key in ["muted","volume","antics","wandering","animations","reduced_motion","click_through","movement_speed","ui_scale","always_on_top","room_mode","focus_minutes","break_minutes","paused","speech_enabled","chill_mode"]:
		fresh.set(key,pet.get(key))
	fresh.window_position = get_window().position
	if not store.save(fresh): _say("Couldn't save a fresh start. Progress was kept."); return
	pet = fresh
	pending_rewards.clear()
	_connect_pet()
	creature.state = pet
	game.pet = pet
	game.active = false
	director.enter("look","curious",2)
	creature._update_outline()
	_refresh()
	_say("New chapter. Same little heart.")

func _save() -> void:
	pet.window_position = get_window().position
	if not store.save(pet) and not save_warning_shown:
		save_warning_shown = true
		push_warning(store.last_error)
		_say("Couldn't save. Your previous file is safe.",10)

func _quit() -> void:
	if quitting: return
	quitting = true
	_save()
	await _wait_styles()
	if desktop.indicator != null: desktop.indicator.visible = false
	sound.player.stop()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if dragging: director.react("drop",pet)
		pressed = false
		dragging = false
