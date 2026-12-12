extends RefCounted
## Disk persistence for settings and rescue progress. One file, one schema.
## An unreadable or unsupported file is left alone. Play can continue without saving.

enum State { MISSING, READY, UNREADABLE, UNSUPPORTED, WRITE_FAILED }

const Styles = preload("res://scripts/moth_styles.gd")
const DEFAULT_PATH := "user://dustwing.cfg"
const SCHEMA := 1
const PHASES: Array[String] = ["Rescue", "Completion", "FreeExplore"]

var path := DEFAULT_PATH
var status := State.MISSING

func _init(store_path := DEFAULT_PATH) -> void:
	path = store_path

func save_game(data: Dictionary) -> bool:
	# Do not let this session replace a save it could not load.
	if status == State.UNREADABLE or status == State.UNSUPPORTED:
		return false
	var file := ConfigFile.new()
	# Also check at write time: another file may have appeared since startup.
	status = _inspect_file(file)
	if status != State.MISSING and status != State.READY:
		return false
	file.set_value("meta", "schema", SCHEMA)
	file.set_value("settings", "moth_style", Styles.normalize(data.get("moth_style")))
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
	var saved := file.save(path) == OK
	status = State.READY if saved else State.WRITE_FAILED
	return saved

func load_game() -> Dictionary:
	var file := ConfigFile.new()
	status = _inspect_file(file)
	if status != State.READY:
		return {}
	return {
		"moth_style": Styles.normalize(file.get_value("settings", "moth_style", Styles.DEFAULT)),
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

func _inspect_file(file: ConfigFile) -> State:
	var error := file.load(path)
	if error == ERR_FILE_NOT_FOUND:
		return State.MISSING
	if error != OK:
		return State.UNREADABLE
	var schema: Variant = file.get_value("meta", "schema", 0)
	if not schema is int or schema <= 0:
		return State.UNREADABLE
	if schema != SCHEMA:
		return State.UNSUPPORTED
	for key: String in ["reduced_motion", "audio_enabled", "haptics_enabled"]:
		if not file.get_value("settings", key, false) is bool:
			return State.UNREADABLE
	for key: String in ["spool_open", "pencil_open", "tie_released", "fan_redirected", "finished"]:
		if not file.get_value("progress", key, false) is bool:
			return State.UNREADABLE
	for key: String in ["rescued", "recruited", "encounters", "pollen"]:
		var values: Variant = file.get_value("progress", key, [])
		if not values is Array:
			return State.UNREADABLE
		var item_type := TYPE_INT if key == "pollen" else TYPE_STRING
		for value: Variant in values:
			if typeof(value) != item_type:
				return State.UNREADABLE
	var phase: Variant = file.get_value("progress", "phase", "Rescue")
	if not phase is String or not phase in PHASES:
		return State.UNREADABLE
	return State.READY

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
