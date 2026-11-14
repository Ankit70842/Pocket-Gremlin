extends Node2D

const State = preload("res://scripts/pet_state.gd")
const Creature = preload("res://scripts/creature.gd")
const Store = preload("res://scripts/save_store.gd")
const Director = preload("res://scripts/behavior.gd")
const Room = preload("res://scripts/room_ui.gd")
const Desktop = preload("res://scripts/desktop.gd")
const Sound = preload("res://scripts/sound.gd")
const INK := Color("e5ebe5")
const MUTED := Color("94aaa5")
const MINT := Color("a5e6ca")
var pet = State.new()
var store = Store.new()
var director = Director.new()
var desktop = Desktop.new()
var room_ui = Room.new()
var sound: Node
var creature: Node2D
var ui: Control
var speech: Label
var mood_label: Label
var bond_label: Label
var bars: Array[ProgressBar] = []
var focus_label: Label
var focus_bar: ProgressBar
var sleep_button: Button
var pause_button: Button
var room_open := true
var pressed := false
var dragging := false
var hidden_to_tray := false
var tray_available := false
var press_mouse := Vector2i.ZERO
var press_window := Vector2i.ZERO
var idle_time := 0.0
var message_time := 8.0
var save_elapsed := 0.0
var refresh_in := 0.0
var save_warning_shown := false
var move_remainder := 0.0
var cursor_near := false
var actual_scale := 1.0
var last_activity := ""
var pending_rewards: Array[String] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	store.load_into(pet)
	pet.memory.visits += 1
	_connect_pet()
	get_viewport().transparent_bg = true
	get_window().min_size = Vector2i(160,180)
	get_window().close_requested.connect(_quit)
	get_window().always_on_top = pet.always_on_top
	director.thought.connect(func(text: String):
		if not hidden_to_tray and message_time <= 0:
			_say(text))
	sound = Sound.new()
	add_child(sound)
	creature = Creature.new()
	creature.state = pet
	creature.director = director
	add_child(creature)
	_build_ui()
	tray_available = desktop.attach_tray(self)
	_layout()
	var area: Rect2i = desktop.monitor_rects()[0]
	get_window().position = area.position + Vector2i(area.size.x-get_window().size.x-30,20) if pet.window_position == Vector2i(-1,-1) else pet.window_position
	_layout()
	_say("Oh. You live here too?" if pet.memory.visits == 1 else "My favorite snack provider is back.",6)
	if store.status == "recovered":
		_say("Recovered our last safe save. Still friends.",12)
	elif store.status == "damaged":
		_say("Our save was unreadable. A fresh little start.",12)

func _connect_pet() -> void:
	pet.focus_completed.connect(_focus_completed)
	pet.break_completed.connect(func():
		_say("Break complete. Ready when you are.",8)
		sound.cue("happy",pet,true))
	pet.reward_unlocked.connect(func(item: String):
		pending_rewards.append(item)
		room_ui.refresh_outfits())

func _style(color: Color, radius: int = 18) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	return box

func _track_style(color: Color) -> StyleBoxFlat:
	var box := _style(color,4)
	box.content_margin_left = 0
	box.content_margin_right = 0
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	return box

func _label(text: String, size: int = 14, color: Color = INK) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",color)
	return item

func _button(text: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 32
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal",_style(MINT if primary else Color("2a3e35"),9))
	button.add_theme_stylebox_override("hover",_style(Color("c4f5df") if primary else Color("3d5550"),9))
	button.add_theme_stylebox_override("pressed",_style(Color("84c5aa") if primary else Color("192b27"),9))
	button.add_theme_color_override("font_color",Color("17362c") if primary else INK)
	button.add_theme_color_override("font_hover_color",Color("17362c") if primary else Color.WHITE)
	button.add_theme_font_size_override("font_size",13)
	button.pressed.connect(action)
	return button

func _build_ui() -> void:
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var theme := Theme.new()
	theme.default_font_size = 13
	theme.set_stylebox("normal","OptionButton",_style(Color("283e34"),8))
	theme.set_stylebox("hover","OptionButton",_style(Color("365046"),8))
	theme.set_color("font_color","OptionButton",INK)
	ui.theme = theme
	speech = _label("",14,Color("233c35"))
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_stylebox_override("normal",_style(Color("e8f1df"),15))
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(speech)
	var room_button := _button("Room / desktop",_toggle_room)
	room_button.name = "RoomButton"
	ui.add_child(room_button)
	room_ui.build(self)
	_refresh()

func _layout() -> void:
	var logical := Vector2i(420,700) if room_open else Vector2i(240,320)
	var areas: Array[Rect2i] = desktop.monitor_rects()
	var area: Rect2i = desktop.area_for(get_window().position,get_window().size,areas)
	var dpi := 1.0
	if DisplayServer.get_name() != "headless":
		dpi = maxf(1.0,DisplayServer.screen_get_scale(get_window().current_screen))
	actual_scale = desktop.fit_scale(logical,pet.ui_scale*dpi,area)
	get_window().content_scale_size = logical
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(Vector2(logical)*actual_scale)
	ui.size = Vector2(logical)
	ui.get_node("Room").visible = room_open
	creature.position = Vector2(210,235) if room_open else Vector2(120,194)
	speech.position = Vector2(60,78) if room_open else Vector2(8,8)
	speech.size = Vector2(300,54) if room_open else Vector2(224,54)
	var button: Button = ui.get_node("RoomButton")
	button.position = Vector2(256,27) if room_open else Vector2(36,278)
	button.size = Vector2(140,32) if room_open else Vector2(168,32)
	button.text = "To desktop ↗" if room_open else "Open room ↗"
	_clamp_window()
	_update_mouse_region()
	queue_redraw()

func _draw() -> void:
	if room_open or pet.room_mode:
		draw_style_box(_style(Color("13221f"),24),Rect2(Vector2.ZERO,Vector2(420,700) if room_open else Vector2(240,320)))
		if room_open:
			draw_string(ThemeDB.fallback_font,Vector2(26,37),"POCKET GREMLIN",HORIZONTAL_ALIGNMENT_LEFT,-1,17,MINT)
			draw_string(ThemeDB.fallback_font,Vector2(26,58),"small roommate. big feelings.",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)
			draw_circle(Vector2(210,236),91,Color("203730"),true,-1,true)
			draw_arc(Vector2(210,236),102,0.2,2.9,60,Color("365346"),1,true)
			draw_string(ThemeDB.fallback_font,Vector2(57,310),"pet · drag gently · tap toys · right click for room",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var over_pet := Rect2(creature.position+Vector2(-84,-110),Vector2(168,177)).has_point(event.position)
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and over_pet:
			_toggle_room()
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and creature.hit_toy(event.position-creature.position):
				director.react("play",pet)
				sound.cue("play",pet)
				return
			if event.pressed and over_pet and not pet.paused:
				pressed = true
				press_mouse = DisplayServer.mouse_get_position()
				press_window = get_window().position
				idle_time = 0
			elif not event.pressed and pressed:
				if not dragging:
					_pet()
				else:
					director.react("landing",pet)
				pressed = false
				dragging = false
				_layout()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if room_ui.reset_dialog.visible:
			room_ui.reset_dialog.hide()
		elif room_open:
			_toggle_room()

func _process(delta: float) -> void:
	pet.tick(delta)
	save_elapsed += delta
	if save_elapsed >= 30:
		save_elapsed = 0
		_save()
	Engine.max_fps = 5 if hidden_to_tray or pet.paused else (15 if pet.sleeping or pet.focus_left > 0 else 30)
	if hidden_to_tray:
		return
	if get_window().mode == Window.MODE_MINIMIZED and tray_available:
		_hide_to_tray()
		return
	if pressed:
		_drag_to(DisplayServer.mouse_get_position())
	# Native coordinates remain current after the pointer leaves our window.
	var pointer := Vector2(DisplayServer.mouse_get_position()-get_window().position)/actual_scale-creature.position
	creature.pointer = pointer.clamp(Vector2(-98,-65),Vector2(98,42))
	creature.look = pointer / 32.0 if pet.antics else Vector2.ZERO
	var near := pointer.length() < 100
	if near and not cursor_near and pet.antics:
		director.react("cursor",pet)
	cursor_near = near
	if not pet.paused:
		idle_time += delta
		message_time = maxf(0,message_time-delta)
		director.tick(delta,pet,room_open,near)
	var show_message := message_time > 0
	if speech.visible != show_message:
		speech.visible = show_message
		_update_mouse_region()
	if pet.activity != last_activity:
		last_activity = pet.activity
		_update_mouse_region()
	_wander(delta)
	if not pending_rewards.is_empty() and pet.focus_left <= 0 and not pet.paused:
		_say("Unlocked %s! Tiny wardrobe upgrade." % ", ".join(pending_rewards),8)
		director.react("reward",pet)
		sound.cue("unlock",pet,true)
		pending_rewards.clear()
	refresh_in -= delta
	if refresh_in <= 0:
		refresh_in = 0.25
		_refresh()

func _drag_to(mouse_position: Vector2i) -> void:
	var offset := mouse_position-press_mouse
	if offset.length() > 5 and not dragging:
		dragging = true
		pet.wake()
		director.react("pickup",pet)
		sound.cue("surprise",pet)
	if dragging:
		get_window().position = desktop.clamp_position(press_window+offset,get_window().size,desktop.monitor_rects())

func _update_mouse_region() -> void:
	if room_open or pet.room_mode or not pet.click_through:
		get_window().mouse_passthrough_polygon = PackedVector2Array()
		return
	# A single connected outline includes all VFX/toys. Windows clips outside it.
	var left := 4.0 if pet.activity == "play" else 26.0
	var right := 236.0 if pet.activity == "play" else 214.0
	var points := PackedVector2Array([Vector2(82,62),Vector2(158,62),Vector2(right,110),Vector2(right,274),Vector2(205,274),Vector2(205,313),Vector2(34,313),Vector2(34,274),Vector2(left,274),Vector2(left,110)])
	if speech.visible:
		points = PackedVector2Array([Vector2(4,4),Vector2(236,4),Vector2(236,62),Vector2(158,62),Vector2(right,110),Vector2(right,274),Vector2(205,274),Vector2(205,313),Vector2(34,313),Vector2(34,274),Vector2(left,274),Vector2(left,110),Vector2(82,62),Vector2(4,62)])
	for index in range(points.size()):
		points[index] *= actual_scale
	get_window().mouse_passthrough_polygon = points

func _wander(delta: float) -> void:
	creature.walking = false
	if room_open or pressed or cursor_near or pet.paused or not pet.wandering or not pet.animations or pet.sleeping or pet.reduced_motion or pet.focus_left > 0 or director.pose != "walk":
		return
	creature.walking = true
	move_remainder += director.direction * delta * pet.movement_speed * actual_scale
	var step := int(move_remainder)
	move_remainder -= step
	var current := get_window().position
	var area: Rect2i = desktop.area_for(current,get_window().size,desktop.monitor_rects())
	var candidate := current+Vector2i(step,0)
	var bounds: Array[Rect2i] = [area]
	get_window().position = desktop.clamp_position(candidate,get_window().size,bounds)
	if candidate != get_window().position:
		director.direction *= -1
		director.enter("look","curious",1.5)

func _clamp_window() -> void:
	get_window().position = desktop.clamp_position(get_window().position,get_window().size,desktop.monitor_rects())

func _refresh() -> void:
	mood_label.text = "Taking a little pause" if pet.paused else pet.mood()
	bond_label.text = "Level %d · %s · %d XP" % [pet.level(),pet.bond(),pet.experience]
	for index in range(4):
		bars[index].value = [pet.fullness,pet.energy,pet.joy,pet.affection][index]
		bars[index].tooltip_text = "%d / 100" % bars[index].value
	sleep_button.text = "Wake" if pet.sleeping else "Nap"
	pause_button.text = "Resume" if pet.focus_paused else "Pause"
	pause_button.disabled = pet.focus_left <= 0
	var button: Button = ui.get_node("RoomButton")
	if pet.focus_left > 0:
		var seconds := ceili(pet.focus_left)
		focus_label.text = "%s · %02d:%02d%s" % ["FOCUS" if pet.focus_phase == "focus" else "BREAK",seconds/60,seconds%60," · paused" if pet.focus_paused else ""]
		focus_bar.value = 100*(1-pet.focus_left/pet.focus_duration)
		if not room_open:
			button.text = "%02d:%02d%s · Room ↗" % [seconds/60,seconds%60," Ⅱ" if pet.focus_paused or pet.paused else ""]
	else:
		focus_label.text = "Ready when you are. No automatic interruptions."
		focus_bar.value = 0
		if not room_open:
			button.text = "Open room ↗"
	room_ui.stats.text = "%d focus · %d breaks · %d min together" % [pet.focus_sessions,pet.break_sessions,pet.focused_seconds/60]
	room_ui.refresh_outfits()

func _say(message: String, duration: float = 4.0) -> void:
	if not is_instance_valid(speech):
		return
	speech.text = message
	message_time = duration
	speech.visible = not hidden_to_tray
	_update_mouse_region()

func _pet() -> void:
	if pet.paused:
		return
	idle_time = 0
	if pet.pet():
		director.react("pet",pet)
		sound.cue("happy",pet)
		var messages := ["Excellent. More of that.","We are friends now. Legally.","One whole affection. For me?","My ears have excellent reception."]
		_say(messages[rng.randi_range(0,messages.size()-1)])
	else:
		director.react("spam",pet)
		_say("Gently. I am mostly ears.",2)

func _feed() -> void:
	if pet.paused:
		return
	idle_time = 0
	if pet.feed(room_ui.food_choice):
		director.react("feed",pet)
		sound.cue("eat",pet)
		_say({"cookie":"A cookie? You remembered my favorite!","berries":"Tiny fruit. Excellent engineering.","soup":"Warm soup. Warm feelings.","broccoli":"A tiny tree? I have concerns."}[pet.food])
	else:
		_say("Still full. Emotionally ready, physically no.")

func _play() -> void:
	if pet.paused:
		return
	idle_time = 0
	if pet.play(room_ui.toy_choice):
		director.react("play",pet)
		sound.cue("play",pet)
		_say({"ball":"Tap the ball. I'll definitely catch it.","feather":"Move the feather near me. Suspicious bird.","box":"Tap my box. Luxury real estate."}[pet.toy],6)
	else:
		_say("A tiny breather first. Then more chaos.")

func _sleep() -> void:
	if pet.paused:
		return
	pet.toggle_sleep()
	idle_time = 0
	if not pet.sleeping:
		director.react("wake",pet)
	sound.cue("sleep",pet)
	_say("Five more minutes. Or twelve." if pet.sleeping else "I have returned. Any snacks?")

func _toggle_room() -> void:
	room_open = not room_open
	pressed = false
	dragging = false
	_layout()

func _toggle_backdrop() -> void:
	_setting("room_mode",not pet.room_mode)

func _setting(key: String, value: Variant) -> void:
	pet.set(key,value)
	get_window().always_on_top = pet.always_on_top
	if key == "ui_scale":
		_layout()
	if key in ["room_mode","click_through"]:
		_update_mouse_region()
		queue_redraw()
	if key == "paused" and room_ui.settings.has(key):
		room_ui.settings[key].set_pressed_no_signal(value)
	if key in ["paused","muted"] and (pet.paused or pet.muted):
		sound.player.stop()
	if key == "volume":
		sound.player.volume_db = linear_to_db(maxf(0.0001,pet.volume))
	_refresh()

func _start_focus(minutes: int) -> void:
	if pet.focus_left > 0:
		_say("Finish or stop our current session first.")
		return
	pet.start_focus(minutes)
	idle_time = 0
	_say("You do the work. I'll supervise the vibes.",6)
	_save()

func _start_break() -> void:
	if pet.start_break():
		_say("A little break. Breathe. Stretch. Snack?")
	else:
		_say("Stop the current timer before starting a break.")

func _pause_focus() -> void:
	if pet.focus_left > 0:
		pet.focus_paused = not pet.focus_paused
	_save()

func _reset_timer() -> void:
	pet.reset_timer()
	_save()

func _stop_focus() -> void:
	pet.cancel_focus()
	_say("A break is also a plan.")
	_save()

func _focus_completed() -> void:
	idle_time = 0
	director.idle_time = 0
	director.react("reward",pet)
	_say("We did it! Mostly you. I was here though.",10)
	pet.perform("love",5)
	sound.cue("unlock",pet,true)
	_save()

func _hide_to_tray() -> void:
	if not tray_available:
		_say("Tray unavailable here. Use desktop mode instead.")
		return
	pressed = false
	dragging = false
	hidden_to_tray = true
	creature.set_process(false)
	_save()
	# Godot's main Window cannot be hidden. Minimize it and restore via the native
	# tray; retain the taskbar entry as a reliable fallback instead of Win32 hooks.
	get_window().mode = Window.MODE_MINIMIZED

func _restore_from_tray() -> void:
	hidden_to_tray = false
	room_open = true
	get_window().mode = Window.MODE_WINDOWED
	creature.set_process(true)
	_layout()
	get_window().grab_focus()
	_say("Back from my pocket dimension.")

func _move_monitor(index: int) -> void:
	var areas: Array[Rect2i] = desktop.monitor_rects()
	if index >= 0 and index < areas.size():
		get_window().position = areas[index].position+Vector2i(20,20)
		_layout()
		_save()

func _reset_progress() -> void:
	if store._future_version(store.path):
		_say("A newer app owns this save. It was left untouched.",8)
		return
	_save()
	if FileAccess.file_exists(store.path):
		var archive: String = store.path+".before-reset-%d-%d" % [Time.get_unix_time_from_system(),Time.get_ticks_usec()]
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(store.path),ProjectSettings.globalize_path(archive)) != OK:
			_say("Couldn't keep a backup. Reset cancelled.")
			return
	var fresh = State.new()
	for key in ["muted","volume","antics","wandering","animations","reduced_motion","click_through","movement_speed","ui_scale","always_on_top","room_mode","focus_minutes","break_minutes","paused"]:
		fresh.set(key,pet.get(key))
	fresh.window_position = get_window().position
	if not store.save(fresh):
		_say("Couldn't save the reset. Progress was kept.")
		return
	pet = fresh
	pending_rewards.clear()
	_connect_pet()
	creature.state = pet
	director.enter("look","curious",2)
	_refresh()
	_say("New chapter. Same ridiculous ears.",6)

func _save() -> void:
	pet.window_position = get_window().position
	if not store.save(pet) and not save_warning_shown:
		save_warning_shown = true
		push_warning(store.last_error)
		_say("I couldn't save. Your previous file is safe.",10)

func _quit() -> void:
	_save()
	if desktop.indicator != null:
		desktop.indicator.visible = false
	sound.player.stop()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if dragging:
			director.react("landing",pet)
		pressed = false
		dragging = false
