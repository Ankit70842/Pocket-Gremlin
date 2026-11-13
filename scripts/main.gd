extends Node2D

const State = preload("res://scripts/pet_state.gd")
const Creature = preload("res://scripts/creature.gd")
const Store = preload("res://scripts/save_store.gd")
const INK := Color("e5ebe5")
const MUTED := Color("94aaa5")
const MINT := Color("a5e6ca")
var pet = State.new()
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
var room_open: bool = true
var pressed: bool = false
var dragging: bool = false
var press_mouse := Vector2i.ZERO
var press_window := Vector2i.ZERO
var idle_time: float = 0.0
var walk_time: float = 0.0
var walk_wait: float = 8.0
var walk_direction: float = 1.0
var move_remainder: float = 0.0
var message_time: float = 8.0
var rng := RandomNumberGenerator.new()
var store = Store.new()
var save_elapsed: float = 0.0
var save_warning_shown: bool = false


func _ready() -> void:
	rng.randomize()
	store.load_into(pet)
	Engine.max_fps = 30
	get_viewport().transparent_bg = true
	get_window().min_size = Vector2i(240, 270)
	get_window().close_requested.connect(_quit)
	get_window().always_on_top = pet.always_on_top
	creature = Creature.new()
	creature.state = pet
	add_child(creature)
	pet.focus_completed.connect(_focus_completed)
	_build_ui()
	_layout()
	var area := DisplayServer.screen_get_usable_rect()
	get_window().position = area.position + Vector2i(area.size.x - 460, maxi(20, (area.size.y - 700) / 2)) if pet.window_position == Vector2i(-1, -1) else pet.window_position
	_clamp_window()
	_say("Oh. You live here too?", 8.0)
	if store.status == "recovered":
		_say("Recovered our last safe save. Still friends.", 12.0)
	elif store.status == "damaged":
		_say("Our save was unreadable. A fresh little start.", 12.0)


func _style(color: Color, radius: int = 18) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 9
	box.content_margin_bottom = 9
	return box


func _label(text: String, size: int = 14, color: Color = INK) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	return item


func _track_style(color: Color) -> StyleBoxFlat:
	var box := _style(color, 4)
	box.content_margin_left = 0
	box.content_margin_right = 0
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	return box


func _button(text: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 38
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _style(MINT if primary else Color("2a3a38"), 10))
	button.add_theme_stylebox_override("hover", _style(Color("c4f5df") if primary else Color("3d5550"), 10))
	button.add_theme_stylebox_override("pressed", _style(Color("84c5aa") if primary else Color("192b27"), 10))
	button.add_theme_color_override("font_color", Color("17362c") if primary else INK)
	button.add_theme_color_override("font_hover_color", Color("17362c") if primary else Color.WHITE)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	return button


func _build_ui() -> void:
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var theme := Theme.new()
	theme.default_font_size = 14
	ui.theme = theme
	speech = _label("", 15, Color("233c35"))
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_stylebox_override("normal", _style(Color("e8f1df"), 14))
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(speech)
	var room_button := _button("Room / desktop", _toggle_room)
	room_button.name = "RoomButton"
	ui.add_child(room_button)
	var room := PanelContainer.new()
	room.name = "Room"
	room.position = Vector2(16, 322)
	room.size = Vector2(388, 362)
	room.add_theme_stylebox_override("panel", _style(Color("1c2c29"), 20))
	ui.add_child(room)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	room.add_child(column)
	mood_label = _label("", 16)
	column.add_child(mood_label)
	bond_label = _label("", 12, MUTED)
	column.add_child(bond_label)
	var meters := HBoxContainer.new()
	meters.add_theme_constant_override("separation", 12)
	column.add_child(meters)
	for title in ["TUMMY", "ENERGY", "JOY"]:
		var meter := VBoxContainer.new()
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meters.add_child(meter)
		meter.add_child(_label(title, 10, MUTED))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 7)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _track_style(Color("35453f")))
		bar.add_theme_stylebox_override("fill", _track_style(MINT))
		meter.add_child(bar)
		bars.append(bar)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	actions.add_child(_button("Snack", _feed, true))
	actions.add_child(_button("Ball", _play))
	sleep_button = _button("Nap", _sleep)
	actions.add_child(sleep_button)
	var wardrobe := HBoxContainer.new()
	column.add_child(wardrobe)
	wardrobe.add_child(_label("OUTFIT", 10, MUTED))
	var outfits := OptionButton.new()
	outfits.name = "Outfits"
	outfits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for outfit in ["Just me", "Little sprout", "Party hat", "Bow tie"]:
		outfits.add_item(outfit)
	outfits.select(["none", "sprout", "party", "bow"].find(pet.accessory))
	outfits.item_selected.connect(func(index: int):
		pet.accessory = ["none", "sprout", "party", "bow"][index]
		_say("Fashion is my passion. Allegedly."))
	wardrobe.add_child(outfits)
	focus_label = _label("FOCUS BUDDY  /  Let's do a little work.", 12, MUTED)
	column.add_child(focus_label)
	focus_bar = ProgressBar.new()
	focus_bar.custom_minimum_size.y = 4
	focus_bar.show_percentage = false
	focus_bar.add_theme_stylebox_override("background", _track_style(Color("35453f")))
	focus_bar.add_theme_stylebox_override("fill", _track_style(Color("dab88a")))
	column.add_child(focus_bar)
	var focus_actions := HBoxContainer.new()
	column.add_child(focus_actions)
	for minutes in [1, 15, 25, 45]:
		focus_actions.add_child(_button("%dm" % minutes, _start_focus.bind(minutes)))
	pause_button = _button("Pause", _pause_focus)
	focus_actions.add_child(pause_button)
	focus_actions.add_child(_button("Stop", _stop_focus))
	var preferences := HBoxContainer.new()
	column.add_child(preferences)
	var pin := CheckButton.new()
	pin.text = "On top"
	pin.button_pressed = pet.always_on_top
	pin.toggled.connect(func(enabled: bool):
		pet.always_on_top = enabled
		get_window().always_on_top = enabled)
	preferences.add_child(pin)
	var motion := CheckButton.new()
	motion.text = "Less motion"
	motion.button_pressed = pet.reduced_motion
	motion.toggled.connect(func(enabled: bool): pet.reduced_motion = enabled)
	preferences.add_child(motion)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	footer.add_child(_button("Room backdrop", _toggle_backdrop))
	footer.add_child(_button("Quit", _quit))
	_refresh()


func _layout() -> void:
	get_window().size = Vector2i(420, 700) if room_open else Vector2i(240, 270)
	ui.size = Vector2(get_window().size)
	ui.get_node("Room").visible = room_open
	creature.position = Vector2(210, 235) if room_open else Vector2(120, 166)
	speech.position = Vector2(60, 78) if room_open else Vector2(8, 8)
	speech.size = Vector2(300, 54) if room_open else Vector2(224, 54)
	var button: Button = ui.get_node("RoomButton")
	button.position = Vector2(246, 28) if room_open else Vector2(42, 227)
	button.size = Vector2(150, 34)
	button.text = "To desktop ↗" if room_open else "Open room ↗"
	_clamp_window()
	_update_mouse_region()
	queue_redraw()


func _draw() -> void:
	if room_open or pet.room_mode:
		draw_style_box(_style(Color("13221f"), 24), Rect2(Vector2.ZERO, Vector2(get_window().size)))
		if room_open:
			draw_string(ThemeDB.fallback_font, Vector2(26, 37), "POCKET GREMLIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, MINT)
			draw_string(ThemeDB.fallback_font, Vector2(26, 59), "a very small roommate", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MUTED)
			draw_circle(Vector2(210, 236), 91, Color("203730"), true, -1, true)
			draw_arc(Vector2(210,236), 102, 0.2, 2.9, 60, Color("365346"), 1.0, true)
			draw_string(ThemeDB.fallback_font, Vector2(60, 310), "click to pet · drag to relocate · right click for room", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		# Exclude the desktop room button just below the creature's feet.
		var over_pet: bool = Rect2(creature.position + Vector2(-82, -110), Vector2(164, 170)).has_point(event.position)
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and over_pet:
			_toggle_room()
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and over_pet:
				pressed = true
				press_mouse = DisplayServer.mouse_get_position()
				press_window = get_window().position
				idle_time = 0.0
			elif not event.pressed and pressed:
				if not dragging:
					_pet()
				pressed = false
				dragging = false
				_clamp_window()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and room_open:
			_toggle_room()


func _process(delta: float) -> void:
	pet.tick(delta)
	save_elapsed += delta
	if save_elapsed >= 30.0:
		save_elapsed = 0.0
		_save()
	idle_time += delta
	message_time = maxf(0.0, message_time - delta)
	var show_message: bool = message_time > 0.0
	if speech.visible != show_message:
		speech.visible = show_message
		_update_mouse_region()
	if pressed:
		_drag_to(DisplayServer.mouse_get_position())
	creature.look = (get_viewport().get_mouse_position() - creature.position) / 35.0
	if idle_time > 90.0 and not pet.sleeping and pet.focus_left <= 0.0:
		pet.toggle_sleep()
		_say("Just resting my entire personality.")
	_wander(delta)
	_refresh()


func _drag_to(mouse_position: Vector2i) -> void:
	var offset := mouse_position - press_mouse
	if offset.length() > 5:
		dragging = true
	if dragging:
		get_window().position = press_window + offset
		walk_time = 0.0


func _update_mouse_region() -> void:
	# On Windows the polygon also clips drawing. Include the speech, toy, hat,
	# and visible room button, while letting the surrounding desktop receive input.
	if room_open or pet.room_mode:
		get_window().mouse_passthrough_polygon = PackedVector2Array()
		return
	var points := PackedVector2Array()
	if speech.visible:
		points.append_array(PackedVector2Array([Vector2(8, 8), Vector2(232, 8), Vector2(232, 62), Vector2(206, 62)]))
	else:
		points.append_array(PackedVector2Array([Vector2(34, 54), Vector2(206, 54)]))
	points.append_array(PackedVector2Array([Vector2(206,180),Vector2(236,180),Vector2(236,225),Vector2(194,225),Vector2(194,267),Vector2(40,267),Vector2(40,225),Vector2(4,225),Vector2(4,180),Vector2(34,180)]))
	if speech.visible:
		points.append_array(PackedVector2Array([Vector2(34,62), Vector2(8,62)]))
	get_window().mouse_passthrough_polygon = points


func _wander(delta: float) -> void:
	creature.walking = false
	if room_open or pressed or pet.sleeping or pet.reduced_motion or pet.focus_left > 0.0 or pet.activity != "idle":
		walk_time = 0.0
		return
	if get_viewport().get_mouse_position().distance_to(creature.position) < 105.0:
		return
	walk_wait -= delta
	if walk_wait <= 0.0 and walk_time <= 0.0:
		walk_time = rng.randf_range(1.0, 2.5)
		walk_direction = -1.0 if rng.randf() < 0.5 else 1.0
		walk_wait = rng.randf_range(9.0, 18.0)
	if walk_time > 0.0:
		walk_time -= delta
		creature.walking = true
		move_remainder += walk_direction * delta * 28.0
		var step := int(move_remainder)
		move_remainder -= step
		var next_position := get_window().position
		next_position.x += step
		get_window().position = next_position
		_clamp_window()


func _clamp_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var area := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	var limit := area.end - get_window().size
	get_window().position = Vector2i(clampi(get_window().position.x, area.position.x, maxi(area.position.x, limit.x)), clampi(get_window().position.y, area.position.y, maxi(area.position.y, limit.y)))


func _refresh() -> void:
	mood_label.text = pet.mood()
	bond_label.text = "%s  ·  %d friendship" % [pet.bond(), pet.friendship]
	for index in range(3):
		bars[index].value = [pet.fullness, pet.energy, pet.joy][index]
		bars[index].tooltip_text = "%d / 100" % bars[index].value
	sleep_button.text = "Wake" if pet.sleeping else "Nap"
	pause_button.text = "Resume" if pet.focus_paused else "Pause"
	pause_button.disabled = pet.focus_left <= 0.0
	if pet.focus_left > 0.0:
		var seconds := ceili(pet.focus_left)
		focus_label.text = "FOCUS BUDDY  /  %02d:%02d%s" % [seconds / 60, seconds % 60, " · paused" if pet.focus_paused else ""]
		focus_bar.value = 100.0 * (1.0 - pet.focus_left / pet.focus_duration)
		if not room_open:
			ui.get_node("RoomButton").text = "%02d:%02d · Room ↗" % [seconds / 60, seconds % 60]
	else:
		focus_label.text = "FOCUS BUDDY  /  %d sessions together" % pet.focus_sessions
		focus_bar.value = 0.0
		if not room_open:
			ui.get_node("RoomButton").text = "Open room ↗"


func _say(message: String, duration: float = 4.0) -> void:
	speech.text = message
	message_time = duration
	speech.visible = true
	_update_mouse_region()


func _pet() -> void:
	idle_time = 0.0
	if pet.pet():
		var messages := ["Excellent. More of that.", "We are friends now. Legally.", "One whole affection. For me?", "My ears have excellent reception."]
		_say(messages[rng.randi_range(0, messages.size() - 1)])


func _feed() -> void:
	idle_time = 0.0
	_say("A cookie? In this economy?" if pet.feed() else "Still full. Emotionally ready, physically no.")


func _play() -> void:
	idle_time = 0.0
	_say("I meant to drop it. Tactical." if pet.play() else "My legs have filed a complaint. Nap first?")


func _sleep() -> void:
	idle_time = 0.0
	pet.toggle_sleep()
	_say("Five more minutes. Or twelve." if pet.sleeping else "I have returned. Any snacks?")


func _toggle_room() -> void:
	room_open = not room_open
	idle_time = 0.0
	_layout()


func _toggle_backdrop() -> void:
	pet.room_mode = not pet.room_mode
	_update_mouse_region()
	_say("Backdrop %s in desktop mode." % ("on" if pet.room_mode else "off"))
	queue_redraw()


func _start_focus(minutes: int) -> void:
	if pet.focus_left > 0.0:
		_say("Finish or stop our current session first.")
		return
	pet.start_focus(minutes)
	idle_time = 0.0
	_say("You do the work. I'll supervise the vibes.", 6.0)


func _pause_focus() -> void:
	if pet.focus_left > 0.0:
		pet.focus_paused = not pet.focus_paused


func _stop_focus() -> void:
	pet.cancel_focus()
	_say("A break is also a plan.")


func _focus_completed() -> void:
	idle_time = 0.0
	_say("We did it! Mostly you. I was here though.", 12.0)
	pet.perform("love", 5.0)


func _quit() -> void:
	_save()
	get_tree().quit()


func _save() -> void:
	pet.window_position = get_window().position
	if not store.save(pet) and not save_warning_shown:
		save_warning_shown = true
		push_warning(store.last_error)
		_say("I couldn't save. Check your disk permissions.", 12.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressed = false
		dragging = false
