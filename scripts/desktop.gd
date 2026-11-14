extends RefCounted
## Geometry is pure and testable; native tray and startup stay behind explicit actions.
var indicator: StatusIndicator
var tray_menu: PopupMenu
var startup_override: String = ""

func monitor_rects() -> Array[Rect2i]:
	var areas: Array[Rect2i] = []
	if DisplayServer.get_name() == "headless":
		areas.append(Rect2i(0,0,1920,1080))
	else:
		for index in range(DisplayServer.get_screen_count()):
			areas.append(DisplayServer.screen_get_usable_rect(index))
	return areas

func area_for(position: Vector2i, size: Vector2i, areas: Array[Rect2i]) -> Rect2i:
	var center := Vector2(position) + Vector2(size) / 2
	var best := areas[0]
	var distance := INF
	for area in areas:
		if area.has_point(Vector2i(center)):
			return area
		var nearest := center.clamp(Vector2(area.position),Vector2(area.end))
		var candidate := center.distance_squared_to(nearest)
		if candidate < distance:
			distance = candidate
			best = area
	return best

func clamp_position(position: Vector2i, size: Vector2i, areas: Array[Rect2i]) -> Vector2i:
	var area := area_for(position,size,areas)
	return Vector2i(clampi(position.x,area.position.x,maxi(area.position.x,area.end.x-size.x)),clampi(position.y,area.position.y,maxi(area.position.y,area.end.y-size.y)))

func fit_scale(logical: Vector2i, requested: float, area: Rect2i) -> float:
	return maxf(0.3,minf(requested,minf((area.size.x-12.0)/logical.x,(area.size.y-12.0)/logical.y)))

func attach_tray(app: Node) -> bool:
	if DisplayServer.get_name() == "headless" or OS.get_name() != "Windows":
		return false
	indicator = StatusIndicator.new()
	indicator.name = "GremlinTray"
	indicator.icon = load("res://icon.svg")
	indicator.tooltip = "Pocket Gremlin — a very small roommate"
	app.add_child(indicator)
	tray_menu = PopupMenu.new()
	tray_menu.name = "TrayMenu"
	tray_menu.prefer_native_menu = true
	tray_menu.add_item("Show gremlin / room",0)
	tray_menu.add_item("Pause / resume companion",1)
	tray_menu.add_separator()
	tray_menu.add_item("Save and quit",2)
	indicator.add_child(tray_menu)
	indicator.menu = NodePath("TrayMenu")
	tray_menu.id_pressed.connect(func(id: int):
		match id:
			0: app._restore_from_tray()
			1: app._setting("paused",not app.pet.paused)
			2: app._quit()
	)
	return true

func startup_path() -> String:
	if not startup_override.is_empty():
		return startup_override
	return OS.get_environment("APPDATA").path_join("Microsoft/Windows/Start Menu/Programs/Startup/PocketGremlin.cmd")

func startup_enabled() -> bool:
	return OS.get_name() == "Windows" and FileAccess.file_exists(startup_path())

func startup_command(executable: String, argument: String, target: String) -> String:
	for path in [executable,target]:
		if '"' in path or "\n" in path or "\r" in path:
			return ""
	if argument not in ["--path","--main-pack"]:
		return ""
	return '@echo off\r\nrem Pocket Gremlin managed startup\r\nstart "Pocket Gremlin" "%s" %s "%s"\r\n' % [executable.replace("%","%%"),argument,target.replace("%","%%")]

func set_startup(enabled: bool) -> Error:
	if OS.get_name() != "Windows":
		return ERR_UNAVAILABLE
	if FileAccess.file_exists(startup_path()) and not FileAccess.get_file_as_string(startup_path()).contains("rem Pocket Gremlin managed startup"):
		return ERR_ALREADY_EXISTS
	var target := ProjectSettings.globalize_path("res://")
	var argument := "--path"
	var args := OS.get_cmdline_args()
	var pack_index := args.find("--main-pack")
	if pack_index >= 0 and pack_index + 1 < args.size():
		argument = "--main-pack"
		target = args[pack_index+1]
	if not enabled:
		return DirAccess.remove_absolute(startup_path()) if startup_enabled() else OK
	var command := startup_command(OS.get_executable_path(),argument,target)
	if command.is_empty():
		return ERR_INVALID_PARAMETER
	var file := FileAccess.open(startup_path(),FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(command)
	file.close()
	return OK
