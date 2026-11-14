extends RefCounted
## Builds the room controls; state and side effects remain in the controller.
var app: Node
var tabs: TabContainer
var outfits: OptionButton
var reward_label: Label
var stats: Label
var focus_spin: SpinBox
var break_spin: SpinBox
var reset_dialog: ConfirmationDialog
var settings: Dictionary = {}
var food_choice := "cookie"
var toy_choice := "ball"

func build(owner: Node) -> void:
	app = owner
	var room := PanelContainer.new()
	room.name = "Room"
	room.position = Vector2(16,322)
	room.size = Vector2(388,362)
	room.add_theme_stylebox_override("panel",app._style(Color("1c2c29"),20))
	app.ui.add_child(room)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",6)
	room.add_child(column)
	app.mood_label = app._label("",16)
	column.add_child(app.mood_label)
	app.bond_label = app._label("",11,app.MUTED)
	column.add_child(app.bond_label)
	var meters := _row(column)
	for title in ["TUMMY","ENERGY","JOY","AFFECTION"]:
		var meter := VBoxContainer.new()
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meters.add_child(meter)
		meter.add_child(app._label(title,9,app.MUTED))
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 6
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background",app._track_style(Color("35453f")))
		bar.add_theme_stylebox_override("fill",app._track_style(app.MINT))
		meter.add_child(bar)
		app.bars.append(bar)
	tabs = TabContainer.new()
	tabs.name = "Sections"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size.y = 202
	tabs.add_theme_stylebox_override("panel",app._style(Color("1c2c29"),8))
	tabs.add_theme_stylebox_override("tab_selected",app._style(Color("355147"),8))
	tabs.add_theme_stylebox_override("tab_unselected",app._style(Color("243a32"),8))
	column.add_child(tabs)
	_care()
	_focus()
	_settings()
	var footer := _row(column)
	app.sleep_button = app._button("Nap",app._sleep)
	footer.add_child(app.sleep_button)
	footer.add_child(app._button("To tray",app._hide_to_tray))
	footer.add_child(app._button("Quit",app._quit))
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Give us a fresh start?"
	reset_dialog.dialog_text = "Reset needs, friendship, experience and focus statistics?\nYour preferences stay. A copy of the old save is kept."
	reset_dialog.ok_button_text = "Reset progress"
	reset_dialog.confirmed.connect(app._reset_progress)
	app.add_child(reset_dialog)

func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	parent.add_child(row)
	return row

func _tab(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = title
	column.add_theme_constant_override("separation",6)
	tabs.add_child(column)
	return column

func _choice(parent: Node, labels: Array, callback: Callable) -> OptionButton:
	var choice := OptionButton.new()
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.custom_minimum_size.y = 32
	for label in labels:
		choice.add_item(label)
	choice.item_selected.connect(callback)
	parent.add_child(choice)
	return choice

func _care() -> void:
	var column := _tab("Care")
	var food_row := _row(column)
	_choice(food_row,["Cookie · favorite","Berries","Warm soup","Broccoli · suspicious"],func(index: int): food_choice = ["cookie","berries","soup","broccoli"][index])
	food_row.add_child(app._button("Feed",app._feed,true))
	var toy_row := _row(column)
	_choice(toy_row,["Bouncy ball","Feather wand","Cardboard box"],func(index: int): toy_choice = ["ball","feather","box"][index])
	toy_row.add_child(app._button("Play",app._play))
	var wardrobe := _row(column)
	outfits = _choice(wardrobe,["Just me","Little sprout","Party hat","Bow tie","Cozy scarf · 30 XP","Tiny crown · 90 XP","Moon cape · 160 XP"],func(index: int):
		if app.pet.equip(app.pet.REWARDS.keys()[index]):
			app._say("Fashion is my passion. Allegedly.")
			app._save())
	outfits.name = "Outfits"
	wardrobe.add_child(app._button("Pet",app._pet))
	reward_label = app._label("",11,app.MUTED)
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(reward_label)
	refresh_outfits()

func _number(parent: Node, title: String, value: float, high: float, callback: Callable) -> SpinBox:
	var row := _row(parent)
	var label: Label = app._label(title,12,app.MUTED)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = 1
	spin.max_value = high
	spin.value = value
	spin.suffix = "min"
	spin.custom_minimum_size.x = 110
	spin.value_changed.connect(callback)
	row.add_child(spin)
	return spin

func _focus() -> void:
	var column := _tab("Focus")
	focus_spin = _number(column,"Focus",app.pet.focus_minutes,180,func(value: float): app.pet.focus_minutes = int(value))
	break_spin = _number(column,"Break",app.pet.break_minutes,60,func(value: float): app.pet.break_minutes = int(value))
	app.focus_label = app._label("",12,app.MUTED)
	column.add_child(app.focus_label)
	app.focus_bar = ProgressBar.new()
	app.focus_bar.custom_minimum_size.y = 5
	app.focus_bar.show_percentage = false
	app.focus_bar.add_theme_stylebox_override("background",app._track_style(Color("35453f")))
	app.focus_bar.add_theme_stylebox_override("fill",app._track_style(Color("dab88a")))
	column.add_child(app.focus_bar)
	var actions := _row(column)
	actions.add_child(app._button("Start",func(): app._start_focus(app.pet.focus_minutes),true))
	actions.add_child(app._button("Break",app._start_break))
	app.pause_button = app._button("Pause",app._pause_focus)
	actions.add_child(app.pause_button)
	actions.add_child(app._button("Reset",app._reset_timer))
	actions.add_child(app._button("Stop",app._stop_focus))
	stats = app._label("",10,app.MUTED)
	column.add_child(stats)

func _toggle(parent: Node, title: String, key: String, tip: String) -> void:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.tooltip_text = tip
	toggle.button_pressed = app.pet.get(key)
	toggle.toggled.connect(func(value: bool): app._setting(key,value))
	parent.add_child(toggle)
	settings[key] = toggle

func _slider(parent: Node, title: String, key: String, low: float, high: float, step: float) -> void:
	var row := _row(parent)
	var label: Label = app._label(title,12,app.MUTED)
	label.custom_minimum_size.x = 105
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = app.pet.get(key)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 26
	slider.tooltip_text = title
	slider.value_changed.connect(func(value: float): app._setting(key,value))
	row.add_child(slider)

func _settings() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Settings"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",4)
	scroll.add_child(column)
	_toggle(column,"Always on top","always_on_top","Keep the gremlin above other windows.")
	_toggle(column,"Let desktop clicks pass around me","click_through","Shape the compact window's input area. The pet and room button stay clickable.")
	_toggle(column,"Wander around","wandering","Native window movement is disabled near your pointer and during focus.")
	_toggle(column,"Contextual antics","antics","Idle variety, occasional thoughts, cursor reactions and automatic sleep/wake.")
	_toggle(column,"Animate character","animations","Disable pose motion and blinking. Direct interactions still work.")
	_toggle(column,"Reduce motion","reduced_motion","Small movements; no wandering or large hops.")
	_toggle(column,"Solid desktop backdrop","room_mode","Use if your compositor has trouble with transparency.")
	_toggle(column,"Pause companion and timer","paused","Freeze needs, focus, animations and wandering.")
	_toggle(column,"Mute sound","muted","Sound starts muted. All cues are short and rate limited.")
	_slider(column,"Volume","volume",0,1,0.05)
	_slider(column,"Walk speed","movement_speed",0,80,1)
	_slider(column,"Size / UI scale","ui_scale",0.65,2,0.05)
	var startup := CheckButton.new()
	startup.text = "Start with Windows (this location)"
	startup.button_pressed = app.desktop.startup_enabled()
	startup.toggled.connect(func(enabled: bool):
		var result: Error = app.desktop.set_startup(enabled)
		if result != OK:
			startup.set_pressed_no_signal(not enabled)
			app._say("Couldn't change startup: " + error_string(result))
		else:
			app._say("Startup %s. Keep this app folder in place." % ("enabled" if enabled else "disabled")))
	column.add_child(startup)
	var monitors := OptionButton.new()
	monitors.add_item("Move to monitor…")
	for index in range(app.desktop.monitor_rects().size()):
		monitors.add_item("Monitor %d" % (index+1))
	monitors.item_selected.connect(func(index: int):
		if index > 0:
			app._move_monitor(index-1)
			monitors.select(0))
	column.add_child(monitors)
	column.add_child(app._button("Reset progress…",func(): reset_dialog.popup_centered()))
	var tip: Label = app._label("Startup is opt-in. No tracking or global input hooks.",10,app.MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(tip)

func refresh_outfits() -> void:
	for index in range(app.pet.REWARDS.size()):
		outfits.set_item_disabled(index,app.pet.REWARDS.keys()[index] not in app.pet.unlocked)
	outfits.select(app.pet.REWARDS.keys().find(app.pet.accessory))
	var next := "All accessories unlocked. Tiny wardrobe, huge potential."
	for item in app.pet.REWARDS:
		if item not in app.pet.unlocked:
			next = "Next: %s · %d XP to go. Magic idle at 60 XP." % [item,app.pet.REWARDS[item]-app.pet.experience]
			break
	reward_label.text = next
	reward_label.tooltip_text = "%d visits · %d pets · %d meals · %d games · %d toy hits" % [app.pet.memory.visits,app.pet.memory.pets,app.pet.memory.meals,app.pet.memory.games,app.pet.memory.toy_hits]
