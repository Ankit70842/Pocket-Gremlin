extends RefCounted
## Creature-first interface. Only requested surfaces exist on screen.
const Atlas = preload("res://scripts/atlas_animation.gd")
var app: Node
var menu: Popup
var actions: Popup
var timer: Window
var preferences: Window
var evolution_dialog: ConfirmationDialog
var reset_dialog: ConfirmationDialog
var action_kind := ""
var food_choice := "cookie"
var toy_choice := "ball"
var requested_stage := 0
var widgets := {}
var windows: Array[Window] = []
var timer_label: Label
var stats: Label
var progress: ProgressBar
var settings := {}
var theme := Theme.new()

func build(owner: Node) -> void:
	app = owner
	theme.default_font_size = 13
	for type in ["Label","Button","CheckButton","LineEdit","OptionButton"]:
		theme.set_color("font_color",type,app.INK)
	for role in ["font_pressed_color","font_hover_pressed_color","font_hover_color"]:
		theme.set_color(role,"CheckButton",app.INK)
	var edit_style: StyleBoxFlat = app._style(Color("f0ece7"),8)
	edit_style.content_margin_top = 6
	edit_style.content_margin_bottom = 6
	theme.set_stylebox("normal","LineEdit",edit_style)
	theme.set_stylebox("panel","PopupPanel",app._style(Color("fcf8f1"),18))
	theme.set_stylebox("panel","Window",app._style(Color("fcf8f1"),18))
	theme.set_stylebox("normal","Button",app._style(Color("f0ece7"),10))
	theme.set_stylebox("hover","Button",app._style(Color("dfeadd"),10))
	theme.set_stylebox("pressed","Button",app._style(Color("c9ddcd"),10))
	menu = _window("Dewkin actions",Vector2i(266,188),true) as Popup
	actions = _window("Dewkin",Vector2i(310,240),true) as Popup
	timer = _window("Focus companion",Vector2i(310,310))
	preferences = _window("Dewkin preferences",Vector2i(370,560))
	_build_menu()
	_build_timer()
	_build_preferences()
	evolution_dialog = ConfirmationDialog.new()
	evolution_dialog.title = "A little growth"
	evolution_dialog.ok_button_text = "Choose this form"
	evolution_dialog.confirmed.connect(func(): app._evolve(requested_stage))
	evolution_dialog.theme = theme
	app.add_child(evolution_dialog)
	windows.append(evolution_dialog)
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Start a new chapter?"
	reset_dialog.dialog_text = "Reset progress, evolution and focus statistics?\nYour preferences stay and your old save is archived."
	reset_dialog.ok_button_text = "Reset progress"
	reset_dialog.confirmed.connect(app._reset_progress)
	reset_dialog.theme = theme
	app.add_child(reset_dialog)
	windows.append(reset_dialog)

func _window(title: String, logical: Vector2i, popup: bool = false) -> Window:
	# Plain Popup leaves logical layout to our panel. PopupPanel's native minimum
	# sizing uses physical pixels, which double-scales content on mixed-DPI setups.
	var window: Window = Popup.new() if popup else Window.new()
	window.title = title
	window.size = logical
	window.set_meta("logical",logical)
	window.content_scale_size = logical
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.borderless = true
	window.unresizable = true
	window.wrap_controls = false
	window.transparent = true
	window.transparent_bg = true
	window.theme = theme
	window.visible = false
	app.add_child(window)
	window.transient = true
	window.close_requested.connect(func(): window.hide(); app._save())
	windows.append(window)
	return window

func _content(window: Window) -> VBoxContainer:
	for child in window.get_children():
		window.remove_child(child)
		child.queue_free()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel",app._style(Color("fcf8f1"),18))
	window.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	panel.add_child(column)
	return column

func _heading(parent: Node, title: String, window: Window) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label: Label = app._label(title,16)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var close: Button = app._button("×",func(): close_window(window); app._save())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.custom_minimum_size = Vector2(26,26)
	row.add_child(close)

func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	parent.add_child(row)
	return row

func icon(index: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = load("res://assets/ui/icons.svg")
	texture.region = Rect2(index*64,0,64,64)
	texture.filter_clip = true
	return texture

func _tile(text: String, image: Texture2D, callback: Callable) -> Button:
	var button: Button = app._button("",callback)
	button.custom_minimum_size = Vector2(72,66)
	button.tooltip_text = text
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 5
	column.offset_bottom = -5
	button.add_child(column)
	var picture := TextureRect.new()
	picture.texture = image
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(28,28)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)
	var label: Label = app._label(text,12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	return button

func _build_menu() -> void:
	var column := _content(menu)
	var title: Label = app._label("A little company?",13,app.MUTED)
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	column.add_child(grid)
	var callbacks: Array[Callable] = [func(): show_action("feed"),func(): menu.hide(); app._pet(); app.petting_left = 9.0,func(): show_action("play"),func(): show_action("dress"),show_timer,show_settings]
	var names := ["Feed","Pet","Play","Dress up","Focus","More"]
	for index in range(6):
		var button := _tile(names[index],icon(index),callbacks[index])
		grid.add_child(button)
		widgets[names[index]] = button

func _place(window: Window) -> void:
	var logical: Vector2i = window.get_meta("logical",Vector2i(350,180))
	var area: Rect2i = app.desktop.area_for(app.get_window().position,app.get_window().size,app.desktop.monitor_rects())
	var scale_value: float = app.desktop.fit_scale(logical,app.actual_scale,area)
	window.content_scale_size = logical
	window.size = Vector2i(Vector2(logical)*scale_value)
	var point: Vector2i = app.get_window().position+Vector2i(app.get_window().size.x-20,45)
	if point.x+window.size.x > area.end.x: point.x = app.get_window().position.x-window.size.x+20
	var areas: Array[Rect2i] = [area]
	point = app.desktop.clamp_position(point,window.size,areas)
	# Owned/transient windows follow their owner's Z order. Windows disallows
	# combining Godot's transient and always-on-top flags on the same window.
	if DisplayServer.get_name() == "headless":
		# Dummy display has no physical screen. Test control/state flow embedded;
		# real placement and outside-click popup behavior use the native suite.
		window.position = Vector2i.ZERO
		window.show()
	else:
		window.popup(Rect2i(point,window.size))
	if DisplayServer.get_name() != "headless": app.desktop.bridge("toolwindow",window)
	var child: Control = window.get_child(0) as Control if window.get_child_count() > 0 else null
	if child != null and app.pet.animations and not app.pet.reduced_motion:
		child.modulate.a = 0
		child.create_tween().tween_property(child,"modulate:a",1.0,0.13)

func show_menu() -> void:
	actions.hide()
	if menu.visible: menu.hide()
	else: _place(menu)

func show_action(kind: String) -> void:
	menu.hide()
	action_kind = kind
	var column := _content(actions)
	_heading(column,{"feed":"A little snack","play":"Make a little mischief","dress":"A tiny wardrobe","evolution":"Watch me grow"}[kind],actions)
	var grid := GridContainer.new()
	grid.columns = 2 if kind in ["feed","play"] else 3
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	column.add_child(grid)
	var height := 240
	if kind == "feed":
		for food in ["cookie","berries","soup","broccoli"]:
			var button := _tile({"cookie":"Cookie ♥","berries":"Berries","soup":"Warm soup","broccoli":"Broccoli ?"}[food],icon({"cookie":7,"berries":8,"soup":0,"broccoli":9}[food]),func(): food_choice = food; app._feed(); actions.hide())
			grid.add_child(button)
			widgets[food] = button
		column.add_child(app._label("Favorite: cookies. Tiny trees remain suspicious.",11,app.MUTED))
	elif kind == "play":
		for toy in ["ball","feather","box","star"]:
			var button := _tile({"ball":"Bouncy ball","feather":"Feather wand","box":"Cozy box ♥","star":"Star catch"}[toy],icon({"ball":2,"feather":10,"box":11,"star":6}[toy]),func():
				if toy == "star": app._start_game()
				else: toy_choice = toy; app._play()
				actions.hide())
			grid.add_child(button)
			widgets[toy] = button
		column.add_child(app._label("Star catch: 20 seconds. Best: %d" % app.pet.best_game_score,11,app.MUTED))
	elif kind == "dress":
		height = 370
		for outfit in app.pet.REWARDS:
			var label: String = {"none":"Bare fluff","sprout":"Sprout","party":"Party hat","bow":"Bow tie","scarf":"Cozy scarf","crown":"Tiny crown","cape":"Moon cape"}[outfit]
			var image: Texture2D = Atlas.texture(app.pet.stage,0) if outfit == "none" else icon({"sprout":15,"party":3,"bow":13,"scarf":12,"crown":16,"cape":14}[outfit])
			var button := _tile(label,image,func(): app.pet.equip(outfit); app._save(); app.creature.queue_redraw())
			button.disabled = outfit not in app.pet.unlocked
			button.tooltip_text = label if not button.disabled else "%d XP to unlock" % app.pet.REWARDS[outfit]
			grid.add_child(button)
			widgets[outfit] = button
		var row := _row(column)
		for color in ["original","sunrise","moonlight"]:
			row.add_child(app._button(color.capitalize(),func(): app._setting("color_variant",color)))
		column.add_child(app._button("Growth & evolution…",func(): show_action("evolution")))
	else:
		height = 300
		for form in range(3):
			var card := VBoxContainer.new()
			grid.add_child(card)
			var image := TextureRect.new()
			image.texture = Atlas.texture(form,0)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.custom_minimum_size = Vector2(82,105)
			card.add_child(image)
			var button: Button = app._button(["Baby","Growing","Evolved"][form],func(): request_stage(form))
			button.disabled = form > maxi(app.pet.highest_stage,app.pet.eligible_stage())
			card.add_child(button)
			widgets["stage%d" % form] = button
			card.add_child(app._label(["Always yours","60 XP / 15 friends","180 XP / 45 friends"][form],9,app.MUTED))
		var hint: Label = app._label("Earned forms are always reversible.\n%d XP · %d friendship" % [app.pet.experience,app.pet.friendship],12,app.MUTED)
		column.add_child(hint)
	actions.set_meta("logical",Vector2i(320,height))
	_place(actions)

func request_stage(form: int) -> void:
	if form <= app.pet.highest_stage:
		app._evolve(form)
		return
	if form > app.pet.eligible_stage(): return
	requested_stage = form
	evolution_dialog.dialog_text = "Choose the %s form?\nYour progress stays. You can return to any earned form." % ["Baby","Growing","Evolved"][form]
	evolution_dialog.set_meta("logical",Vector2i(360,180))
	_place(evolution_dialog)

func _spin(parent: Node, title: String, key: String, high: int) -> SpinBox:
	var row := _row(parent)
	var label: Label = app._label(title,12,app.MUTED)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = 1
	spin.max_value = high
	spin.value = app.pet.get(key)
	spin.suffix = "min"
	spin.value_changed.connect(func(value: float): app.pet.set(key,int(value)))
	row.add_child(spin)
	widgets[key] = spin
	return spin

func _build_timer() -> void:
	var column := _content(timer)
	_heading(column,"Focus, softly",timer)
	var durations := _row(column)
	_spin(durations,"Focus","focus_minutes",180)
	_spin(durations,"Break","break_minutes",60)
	timer_label = app._label("",18)
	column.add_child(timer_label)
	progress = ProgressBar.new()
	progress.custom_minimum_size.y = 7
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background",app._track_style(Color("e5dfda")))
	progress.add_theme_stylebox_override("fill",app._track_style(Color("b4cdb8")))
	column.add_child(progress)
	var row := _row(column)
	row.add_child(app._button("Start",func(): app._start_focus(app.pet.focus_minutes)))
	row.add_child(app._button("Pause / resume",app._pause_focus))
	row.add_child(app._button("Reset",app._reset_timer))
	var second := _row(column)
	second.add_child(app._button("Take a break",app._start_break))
	second.add_child(app._button("Stop",app._stop_focus))
	stats = app._label("",11,app.MUTED)
	column.add_child(stats)

func show_timer() -> void:
	menu.hide()
	actions.hide()
	refresh()
	_place(timer)

func _toggle(parent: Node, title: String, key: String) -> void:
	var check := CheckButton.new()
	check.text = title
	check.button_pressed = app.pet.get(key)
	check.toggled.connect(func(enabled: bool): app._setting(key,enabled))
	parent.add_child(check)
	settings[key] = check

func _build_preferences() -> void:
	var column := _content(preferences)
	_heading(column,"Dewkin & you",preferences)
	var status: Label = app._label("",12,app.MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	widgets.status = status
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",5)
	scroll.add_child(list)
	for pair in [["Chill mode · no care demands","chill_mode"],["Always on top","always_on_top"],["Click through empty space","click_through"],["Wander around","wandering"],["Little spontaneous antics","antics"],["Thought bubbles","speech_enabled"],["Animate character","animations"],["Reduce motion","reduced_motion"],["Solid backdrop","room_mode"],["Pause pet and timer","paused"],["Mute sound","muted"]]:
		_toggle(list,pair[0],pair[1])
	for key in ["volume","movement_speed","ui_scale"]:
		var row := _row(list)
		var title: Label = app._label({"volume":"Volume","movement_speed":"Walk speed","ui_scale":"Size"}[key],12,app.MUTED)
		title.custom_minimum_size.x = 90
		row.add_child(title)
		var slider := HSlider.new()
		slider.min_value = 0.65 if key == "ui_scale" else 0
		slider.max_value = {"volume":1.0,"movement_speed":80.0,"ui_scale":2.0}[key]
		slider.step = 1 if key == "movement_speed" else 0.05
		slider.value = app.pet.get(key)
		slider.custom_minimum_size.y = 28
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(value: float): app._setting(key,value))
		row.add_child(slider)
	var startup := CheckButton.new()
	startup.text = "Start with Windows (opt-in)"
	startup.button_pressed = app.desktop.startup_enabled()
	startup.toggled.connect(func(enabled: bool):
		if app.desktop.set_startup(enabled) != OK:
			startup.set_pressed_no_signal(not enabled)
			app._say("Couldn't change startup. Your file was kept."))
	list.add_child(startup)
	var monitors := OptionButton.new()
	monitors.add_item("Move to monitor…")
	for index in range(app.desktop.monitor_rects().size()): monitors.add_item("Monitor %d" % (index+1))
	monitors.item_selected.connect(func(index: int):
		if index > 0: app._move_monitor(index-1)
		monitors.select(0))
	list.add_child(monitors)
	list.add_child(app._button("Growth & evolution…",func(): show_action("evolution")))
	list.add_child(app._button("Reset progress…",func(): reset_dialog.set_meta("logical",Vector2i(360,180)); _place(reset_dialog)))
	var row := _row(column)
	row.add_child(app._button("Nap / wake",app._sleep))
	row.add_child(app._button("To tray",app._hide_to_tray))
	row.add_child(app._button("Quit",app._quit))

func show_settings() -> void:
	menu.hide()
	actions.hide()
	refresh()
	_place(preferences)

func refresh() -> void:
	if timer_label == null: return
	var seconds := ceili(app.pet.focus_left)
	timer_label.text = "%s · %02d:%02d%s" % ["Focus" if app.pet.focus_phase == "focus" else "Break",seconds/60,seconds%60," · paused" if app.pet.focus_paused or app.pet.paused else ""] if seconds > 0 else "Ready when you are."
	progress.value = 100*(1-app.pet.focus_left/app.pet.focus_duration) if app.pet.focus_duration > 0 and seconds > 0 else 0
	stats.text = "%d focus · %d breaks · %d minutes together" % [app.pet.focus_sessions,app.pet.break_sessions,app.pet.focused_seconds/60]
	widgets.status.text = "%s\nTummy %d · Energy %d · Joy %d · Affection %d\nLevel %d · %d XP · %d friendship" % [app.pet.mood(),app.pet.fullness,app.pet.energy,app.pet.joy,app.pet.affection,app.pet.level(),app.pet.experience,app.pet.friendship]
	for key in settings: settings[key].set_pressed_no_signal(app.pet.get(key))

func busy() -> bool:
	return menu.visible or actions.visible or preferences.visible or evolution_dialog.visible or reset_dialog.visible

func dismiss() -> void:
	for window in windows: window.hide()

func close_window(window: Window) -> void:
	if not app.pet.animations or app.pet.reduced_motion or window.get_child_count() == 0:
		window.hide()
		return
	var content := window.get_child(0) as Control
	if content == null: window.hide(); return
	var tween := content.create_tween()
	tween.tween_property(content,"modulate:a",0.0,0.09)
	tween.tween_callback(window.hide)
