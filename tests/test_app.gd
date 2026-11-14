extends SceneTree
const Store = preload("res://scripts/save_store.gd")
var app: Node
var checks := 0
var failures := 0
func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: "+message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	app = load("res://main.tscn").instantiate()
	app.store = Store.new("user://v3-app-%d.json" % Time.get_ticks_usec())
	root.add_child(app)
	await process_frame
	await process_frame
	check(root.content_scale_size == Vector2i(260,290),"compact creature-first viewport")
	check(not app.speech.visible and not app.interface.busy() and not app.interface.timer.visible,"launch shows only creature")
	check(not root.mouse_passthrough_polygon.is_empty(),"input follows sprite outline")
	if "--capture" in OS.get_cmdline_user_args(): await _capture(root,"desktop")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = app.creature.position+Vector2(0,-70)
	press.pressed = true
	app._input(press)
	app._drag_to(app.press_mouse+Vector2i(-35,-20))
	check(app.dragging and app.director.pose == "drag","pickup begins after movement threshold")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = press.position
	release.pressed = false
	app._input(release)
	check(not app.dragging and app.pet.friendship == 0 and app.director.pose == "fall","drop is not petting and begins falling pose")
	app._input(press)
	app._input(release)
	check(app.interface.menu.visible,"click opens contextual menu")
	if "--capture" in OS.get_cmdline_user_args(): await _capture(app.interface.menu,"menu")
	press.position = Vector2.ZERO
	app._input(press)
	check(not app.interface.menu.visible,"clicking elsewhere dismisses menu")
	app.interface.widgets.Pet.pressed.emit()
	check(app.pet.friendship == 1 and app.petting_left > 0,"pet action enables gentle stroke mode")
	app.interface.widgets.Feed.pressed.emit()
	check(app.interface.actions.visible and app.interface.action_kind == "feed","feed action reveals food choices")
	if "--capture" in OS.get_cmdline_user_args(): await _capture(app.interface.actions,"feed")
	app.interface.widgets.cookie.pressed.emit()
	check(app.pet.fullness > 99 and not app.interface.actions.visible,"food card feeds and closes")
	app.interface.show_action("play")
	if "--capture" in OS.get_cmdline_user_args(): await _capture(app.interface.actions,"play")
	app.interface.widgets.ball.pressed.emit()
	check(app.pet.activity == "play" and app.pet.toy == "ball","play card starts responsive toy")
	check(app.creature.hit_toy(app.creature.ball),"ball responds to a hit")
	app.pet.tick(6)
	app._start_game()
	check(app.game.active,"mini-game starts when rested")
	check(app.creature.hit_toy(app.game.target),"mini-game target is clickable")
	app.game.tick(21)
	check(app.pet.best_game_score == 1,"mini-game stores best score")
	app._sleep()
	check(app.pet.sleeping,"manual nap")
	app._sleep()
	check(not app.pet.sleeping,"manual waking")
	app.interface.show_timer()
	app.interface.widgets.focus_minutes.value = 2
	app._start_focus(app.pet.focus_minutes)
	check(app.pet.focus_duration == 120 and app.interface.timer.visible,"floating timer uses custom duration")
	app._pause_focus()
	check(app.pet.focus_paused,"pause control")
	app._reset_timer()
	check(app.pet.focus_paused and app.pet.focus_left == 120,"timer resets paused")
	if "--capture" in OS.get_cmdline_user_args(): await _capture(app.interface.timer,"focus")
	app.interface.timer.hide()
	check(app.pet.focus_left > 0,"dismissing timer does not stop it")
	app._pause_focus()
	app.pet.tick(121)
	check(app.pet.focus_sessions == 1 and app.speech.text.contains("We did it"),"focus completion celebrates")
	app.pet.break_minutes = 3
	app._start_break()
	check(app.pet.focus_phase == "break" and app.pet.focus_left == 180,"custom break remains available")
	app._stop_focus()
	app.interface.show_action("dress")
	app.interface.widgets.sprout.pressed.emit()
	check(app.pet.accessory == "sprout","wardrobe applies original accessory")
	if "--capture" in OS.get_cmdline_user_args(): await _capture(app.interface.actions,"wardrobe")
	app.pet.experience = 200
	app.pet.friendship = 50
	app.interface.show_action("evolution")
	check(app.pet.stage == 0,"evolution preview leaves actual form alone")
	if "--capture" in OS.get_cmdline_user_args(): await _capture(app.interface.actions,"evolution")
	app.interface.request_stage(2)
	check(app.interface.evolution_dialog.visible and app.pet.stage == 0,"new evolution requires confirmation")
	app.interface.evolution_dialog.hide()
	check(app.pet.stage == 0,"cancelled evolution is harmless")
	app.interface.request_stage(2)
	app.interface.evolution_dialog.confirmed.emit()
	app.interface.evolution_dialog.hide()
	check(app.pet.stage == 2 and app.pet.highest_stage == 2,"confirmed evolution applies")
	app.interface.request_stage(0)
	check(app.pet.stage == 0,"earned forms are reversible from UI")
	app.interface.show_settings()
	if "--capture" in OS.get_cmdline_user_args(): await _capture(app.interface.preferences,"settings")
	app._setting("click_through",false)
	check(root.mouse_passthrough_polygon.is_empty(),"click-through optional")
	app._setting("speech_enabled",false)
	app._say("Not visible")
	check(not app.speech.visible,"thought bubbles optional")
	app._setting("paused",true)
	var energy: float = app.pet.energy
	app._process(1)
	check(app.pet.energy == energy and app.interface.settings.paused.button_pressed,"pause synchronizes controls and simulation")
	check(Engine.max_fps == 30,"preferences stay responsive while companion is paused")
	app._setting("paused",false)
	app._setting("antics",false)
	app._process(0.01)
	check(app.creature.look == Vector2.ZERO,"contextual cursor gaze can be disabled")
	app._setting("ui_scale",0.8)
	check(is_equal_approx(app.actual_scale,0.8) if DisplayServer.get_name() == "headless" else root.size.x > 0,"scale resizes native window")
	app._setting("ui_scale",1.0)
	app.interface.dismiss()
	if app.tray_available:
		await create_timer(0.3).timeout
		var info: Dictionary = app.desktop.bridge("info",root)
		check(info.get("toolwindow",false),"native bridge removes taskbar app style")
		var output := []
		var handle := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE,root.get_window_id())
		var code := OS.execute(ProjectSettings.globalize_path("res://native/bin/pocket-gremlin-bridge.exe"),["hide",str(handle),str(OS.get_process_id()+1)],output,false,false)
		check(code == 4,"bridge rejects forged parent identity before changing a window")
		await app._hide_to_tray()
		check(app.hidden_to_tray and not app.desktop.bridge("info",root).get("visible",true),"native tray fully hides main window")
		await app._restore_from_tray()
		check(not app.hidden_to_tray and app.desktop.bridge("info",root).get("visible",false),"tray restores creature without panels")
	app._save()
	var restored = load("res://scripts/pet_state.gd").new()
	app.store.load_into(restored)
	check(restored.highest_stage == 2 and restored.accessory == "sprout" and restored.best_game_score == 1,"new and old progress persists")
	var before: int = app.pet.friendship
	app.interface.reset_dialog.popup_centered()
	check(app.pet.friendship == before,"reset dialog does not change progress before confirmation")
	app.interface.reset_dialog.hide()
	app.interface.reset_dialog.confirmed.emit()
	check(app.pet.friendship == 0 and app.pet.stage == 0 and app.pet.highest_stage == 0,"confirmed reset clears evolution and progress")
	check(not app.pet.speech_enabled and app.pet.ui_scale == 1.0,"reset keeps preferences")
	var folder := DirAccess.open("user://")
	for name in folder.get_files():
		if name.begins_with(app.store.path.get_file()): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://"+name))
	app.queue_free()
	await process_frame
	print("App integration tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL",checks])
	quit(1 if failures else 0)

func _capture(window: Window, name: String) -> void:
	app._refresh()
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	if window != root:
		var panel := window.get_child(0) as Control
		var logical: Vector2i = window.content_scale_size
		check(panel.get_combined_minimum_size().x <= logical.x+1 and panel.get_combined_minimum_size().y <= logical.y+1,"popup content fits logical viewport: "+name)
		var area: Rect2i = app.desktop.area_for(window.position,window.size,app.desktop.monitor_rects())
		check(area.encloses(Rect2i(window.position,window.size)),"popup remains within usable display: "+name)
	window.get_texture().get_image().save_png("res://.tools/v03-%s.png" % name)
