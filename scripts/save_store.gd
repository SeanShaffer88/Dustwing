extends RefCounted
## Disk persistence for settings and rescue progress. One file, one schema.
## A bad or future file loads as empty. The game then starts fresh.
## The store never throws. Callers always get a plain Dictionary.

const DEFAULT_PATH := "user://dustwing.cfg"
const SCHEMA := 1
const PHASES: Array[String] = ["Rescue", "Completion", "FreeExplore"]

var path := DEFAULT_PATH

func _init(store_path := DEFAULT_PATH) -> void:
	path = store_path

func save_game(data: Dictionary) -> bool:
	var file := ConfigFile.new()
	file.set_value("meta", "schema", SCHEMA)
	file.set_value("settings", "reduced_motion", bool(data.get("reduced_motion", false)))
	file.set_value("settings", "audio_enabled", bool(data.get("audio_enabled", true)))
	file.set_value("settings", "haptics_enabled", bool(data.get("haptics_enabled", true)))
	file.set_value("progress", "rescued", _string_list(data.get("rescued", [])))
	file.set_value("progress", "recruited", _string_list(data.get("recruited", [])))
	file.set_value("progress", "encounters", _string_list(data.get("encounters", [])))
	file.set_value("progress", "pollen", _int_list(data.get("pollen", [])))
	file.set_value("progress", "spool_open", bool(data.get("spool_open", false)))
	file.set_value("progress", "pencil_open", bool(data.get("pencil_open", false)))
	file.set_value("progress", "tie_released", bool(data.get("tie_released", false)))
	file.set_value("progress", "fan_redirected", bool(data.get("fan_redirected", false)))
	file.set_value("progress", "finished", bool(data.get("finished", false)))
	var phase := str(data.get("phase", "Rescue"))
	file.set_value("progress", "phase", phase if phase in PHASES else "Rescue")
	return file.save(path) == OK

func load_game() -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return {}
	if int(file.get_value("meta", "schema", 0)) != SCHEMA:
		return {}
	return {
		"reduced_motion": bool(file.get_value("settings", "reduced_motion", false)),
		"audio_enabled": bool(file.get_value("settings", "audio_enabled", true)),
		"haptics_enabled": bool(file.get_value("settings", "haptics_enabled", true)),
		"rescued": _string_list(file.get_value("progress", "rescued", [])),
		"recruited": _string_list(file.get_value("progress", "recruited", [])),
		"encounters": _string_list(file.get_value("progress", "encounters", [])),
		"pollen": _int_list(file.get_value("progress", "pollen", [])),
		"spool_open": bool(file.get_value("progress", "spool_open", false)),
		"pencil_open": bool(file.get_value("progress", "pencil_open", false)),
		"tie_released": bool(file.get_value("progress", "tie_released", false)),
		"fan_redirected": bool(file.get_value("progress", "fan_redirected", false)),
		"finished": bool(file.get_value("progress", "finished", false)),
		"phase": str(file.get_value("progress", "phase", "Rescue")),
	}

func clear() -> bool:
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK

func _string_list(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for item in value:
			out.append(str(item))
	return out

func _int_list(value: Variant) -> Array[int]:
	var out: Array[int] = []
	if value is Array:
		for item in value:
			out.append(int(item))
	return out
