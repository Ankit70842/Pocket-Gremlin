extends SceneTree
const Desktop = preload("res://scripts/desktop.gd")
var failures := 0
var checks := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	var desktop = Desktop.new()
	var areas: Array[Rect2i] = [Rect2i(-1920,0,1920,1040),Rect2i(0,0,2560,1400)]
	check(desktop.clamp_position(Vector2i(-500,100),Vector2i(240,270),areas) == Vector2i(-500,100), "negative-coordinate monitor stays accessible")
	check(desktop.clamp_position(Vector2i(4000,2000),Vector2i(420,700),areas) == Vector2i(2140,700), "off-screen save returns to nearest monitor")
	check(desktop.clamp_position(Vector2i(-2100,-500),Vector2i(240,270),areas) == Vector2i(-1920,0), "left and top edges clamped")
	check(desktop.area_for(Vector2i(-50,100),Vector2i(240,270),areas) == areas[1], "crossing monitor seam selects destination by center")
	check(desktop.fit_scale(Vector2i(420,700),2.0,Rect2i(0,0,800,600)) < 0.85, "small screen caps requested DPI scale")
	check(desktop.fit_scale(Vector2i(240,270),1.5,areas[1]) == 1.5, "large screen preserves requested scale")
	var command: String = desktop.startup_command("C:/Space Here/Godot.exe","--main-pack","C:/100%/pet.pck")
	check(command.contains('"C:/Space Here/Godot.exe"') and command.contains("100%%"), "startup launcher quotes spaces and literal percent")
	check(desktop.startup_command("bad\npath","--path","C:/safe").is_empty(), "unsafe startup input rejected")
	check(desktop.startup_command("C:/app.exe","--script","untrusted").is_empty(), "startup cannot inject arbitrary engine arguments")
	desktop.startup_override = "user://startup-fixture-%d.cmd" % Time.get_ticks_usec()
	check(desktop.set_startup(true) == OK and desktop.startup_enabled(), "explicit startup opt-in writes a fixture launcher")
	check(FileAccess.get_file_as_string(desktop.startup_override).contains("--path"), "source startup launcher points to project")
	check(desktop.set_startup(false) == OK and not desktop.startup_enabled(), "startup opt-out removes only managed fixture")
	var unrelated := FileAccess.open(desktop.startup_override,FileAccess.WRITE)
	unrelated.store_string("unrelated user file")
	unrelated.close()
	check(desktop.set_startup(true) == ERR_ALREADY_EXISTS and desktop.set_startup(false) == ERR_ALREADY_EXISTS, "unrelated startup files are never replaced or removed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(desktop.startup_override))
	print("Desktop tests: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)
