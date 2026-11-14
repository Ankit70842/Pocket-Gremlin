extends RefCounted
## Versioned, validated JSON; write a temporary file before replacing the save.

const State = preload("res://scripts/pet_state.gd")
const VERSION := 3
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
	if not data is Dictionary:
		return {}
	if not _finite_number(data.get("version")) or data.get("version") < 1 or data.get("version") > VERSION or fmod(float(data.get("version")),1.0) != 0:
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
	for key in ["fullness", "energy", "joy", "affection"]:
		pet.set(key, _number(data, key, pet.get(key), 0.0, 100.0))
	for key in ["friendship", "focus_sessions", "experience", "break_sessions"]:
		pet.set(key, int(_number(data, key, pet.get(key), 0.0, 1000000.0)))
	for key in ["sleeping", "reduced_motion", "always_on_top", "room_mode", "muted", "antics", "wandering", "animations", "click_through", "paused", "speech_enabled", "chill_mode"]:
		if data.get(key) is bool:
			pet.set(key, data[key])
	if data.get("version") == 1:
		pet.experience = mini(1000000, pet.friendship * 3)
	if data.get("unlocked") is Array:
		for item in data["unlocked"]:
			if item is String and item in State.REWARDS and item not in pet.unlocked:
				pet.unlocked.append(item)
	# Derive earned rewards even if a save omitted the unlocked list.
	pet.gain_experience(0)
	if data.get("accessory") in pet.unlocked:
		pet.accessory = data["accessory"]
	var position = data.get("position")
	if position is Array and position.size() == 2:
		if _finite_number(position[0]) and _finite_number(position[1]):
			pet.window_position = Vector2i(clampi(int(position[0]), -100000, 100000), clampi(int(position[1]), -100000, 100000))
	pet.focus_duration = _number(data, "focus_duration", 0.0, 0.0, 10800.0)
	pet.focus_left = _number(data, "focus_left", 0.0, 0.0, pet.focus_duration)
	# A restart never silently consumes focus time while the app was closed.
	pet.focus_paused = pet.focus_left > 0.0
	pet.activity = "sleep" if pet.sleeping else "idle"
	for key in ["movement_speed", "ui_scale", "volume", "focused_seconds", "focus_minutes", "break_minutes"]:
		var limits: Array = {"movement_speed": [0.0,80.0], "ui_scale": [0.65,2.0], "volume": [0.0,1.0], "focused_seconds": [0.0,100000000.0], "focus_minutes": [1.0,180.0], "break_minutes": [1.0,60.0]}[key]
		pet.set(key, _number(data, key, pet.get(key), limits[0], limits[1]))
	if data.get("focus_phase") in ["focus", "break"]:
		pet.focus_phase = data["focus_phase"]
	if pet.focus_phase == "break":
		pet.focus_duration = minf(pet.focus_duration,3600.0)
		pet.focus_left = minf(pet.focus_left,pet.focus_duration)
	if data.get("memory") is Dictionary:
		for key in pet.memory:
			pet.memory[key] = int(_number(data["memory"], key, 0.0, 0.0, 1000000.0))
	pet.highest_stage = int(_number(data,"highest_stage",0,0,2))
	pet.stage = int(_number(data,"stage",0,0,pet.highest_stage))
	pet.shared_seconds = _number(data,"shared_seconds",0,0,100000000.0)
	pet.shared_credits = int(_number(data,"shared_credits",int(pet.shared_seconds/300.0),0,int(pet.shared_seconds/300.0)))
	pet.best_game_score = int(_number(data,"best_game_score",0,0,1000))
	if data.get("color_variant") in ["original","sunrise","moonlight"]:
		pet.color_variant = data.color_variant


func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


func _number(data: Dictionary, key: String, fallback: float, low: float, high: float) -> float:
	var value = data.get(key)
	return clampf(float(value), low, high) if _finite_number(value) else fallback


func save(pet: RefCounted) -> bool:
	last_error = ""
	# A future-version save belongs to a newer application. Never replace it.
	if FileAccess.file_exists(path) and _future_version(path):
		last_error = "This save was created by a newer Pocket Gremlin. It was left untouched."
		return false
	var previous := _read(path)
	if previous.get("version") == 2 and not FileAccess.file_exists(path+".v2-backup"):
		var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".v2-backup"))
		if error != OK:
			last_error = "Could not preserve the original v2 save."
			return false
	if previous.get("version") == 1 and not FileAccess.file_exists(path+".v1-backup"):
		var migration_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".v1-backup"))
		if migration_error != OK:
			last_error = "Could not preserve the original v1 save: " + error_string(migration_error)
			return false
	var data := {"version": VERSION}
	for key in ["fullness", "energy", "joy", "friendship", "focus_sessions", "sleeping", "reduced_motion", "always_on_top", "room_mode", "accessory", "focus_duration", "focus_left", "affection", "experience", "memory", "unlocked", "muted", "volume", "antics", "wandering", "animations", "click_through", "movement_speed", "ui_scale", "focus_minutes", "break_minutes", "focused_seconds", "break_sessions", "focus_phase", "paused"]:
		data[key] = pet.get(key)
	for key in ["stage","highest_stage","color_variant","speech_enabled","chill_mode","shared_seconds","shared_credits","best_game_score"]:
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
	if not previous.is_empty():
		var backup_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
		if backup_error != OK:
			last_error = "Could not back up save: " + error_string(backup_error)
			return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path))
	if result != OK:
		last_error = "Could not replace save: " + error_string(result)
		return false
	return true


func _future_version(candidate: String) -> bool:
	var file := FileAccess.open(candidate, FileAccess.READ)
	if file == null or file.get_length() > 65536:
		return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return false
	var version = parser.data.get("version")
	return _finite_number(version) and version > VERSION
