extends RefCounted
## Versioned, validated JSON; write a temporary file before replacing the save.

const State = preload("res://scripts/pet_state.gd")
const VERSION := 1
var path: String
var status: String = "new"
var last_error: String = ""


func _init(save_path: String = "user://companion.json") -> void:
	path = save_path


func _read(candidate: String) -> Dictionary:
	if not FileAccess.file_exists(candidate):
		return {}
	var file := FileAccess.open(candidate, FileAccess.READ)
	if file == null or file.get_length() > 65536:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var data = parser.data
	if not data is Dictionary or data.get("version") != VERSION:
		return {}
	return data


func load_into(pet: RefCounted) -> void:
	var data := _read(path)
	status = "loaded"
	if data.is_empty():
		data = _read(path + ".bak")
		status = "recovered" if not data.is_empty() else ("damaged" if FileAccess.file_exists(path) else "new")
	if data.is_empty():
		return
	for key in ["fullness", "energy", "joy"]:
		pet.set(key, _number(data, key, pet.get(key), 0.0, 100.0))
	for key in ["friendship", "focus_sessions"]:
		pet.set(key, int(_number(data, key, pet.get(key), 0.0, 1000000.0)))
	for key in ["sleeping", "reduced_motion", "always_on_top", "room_mode"]:
		if data.get(key) is bool:
			pet.set(key, data[key])
	if data.get("accessory") in ["none", "sprout", "party", "bow"]:
		pet.accessory = data["accessory"]
	var position = data.get("position")
	if position is Array and position.size() == 2:
		if _finite_number(position[0]) and _finite_number(position[1]):
			pet.window_position = Vector2i(clampi(int(position[0]), -100000, 100000), clampi(int(position[1]), -100000, 100000))
	pet.focus_duration = _number(data, "focus_duration", 0.0, 0.0, 2700.0)
	pet.focus_left = _number(data, "focus_left", 0.0, 0.0, pet.focus_duration)
	# A restart never silently consumes focus time while the app was closed.
	pet.focus_paused = pet.focus_left > 0.0
	pet.activity = "sleep" if pet.sleeping else "idle"


func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


func _number(data: Dictionary, key: String, fallback: float, low: float, high: float) -> float:
	var value = data.get(key)
	return clampf(float(value), low, high) if _finite_number(value) else fallback


func save(pet: RefCounted) -> bool:
	last_error = ""
	var data := {"version": VERSION}
	for key in ["fullness", "energy", "joy", "friendship", "focus_sessions", "sleeping", "reduced_motion", "always_on_top", "room_mode", "accessory", "focus_duration", "focus_left"]:
		data[key] = pet.get(key)
	data["position"] = [pet.window_position.x, pet.window_position.y]
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		last_error = "Could not open save: " + error_string(FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		last_error = "Could not finish save: " + error_string(write_error)
		return false
	# Keep the previous valid save; never overwrite a good backup with damaged JSON.
	if not _read(path).is_empty():
		var backup_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
		if backup_error != OK:
			last_error = "Could not back up save: " + error_string(backup_error)
			return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path))
	if result != OK:
		last_error = "Could not replace save: " + error_string(result)
		return false
	return true
