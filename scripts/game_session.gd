extends RefCounted
## Pure rescue state: recruitment never counts as a completed rescue.

const MOTH_IDS: Array[String] = ["Lumen", "Thimble", "Wisp"]
var recruited: Dictionary = {}
var rescued: Dictionary = {}
var pollen: Dictionary = {}
var spool_open := false
var finished := false
var phase := "Rescue"
var encounters: Dictionary = {}
const POLLEN_COUNT := 15

func recruit(id: String) -> bool:
	if not id in MOTH_IDS or rescued.has(id) or recruited.has(id):
		return false
	if id == "Wisp" and not spool_open:
		return false
	recruited[id] = true
	return true

func arrive(id: String) -> bool:
	if not recruited.has(id) or rescued.has(id):
		return false
	rescued[id] = true
	recruited.erase(id)
	finished = rescued.size() == MOTH_IDS.size()
	if finished:
		phase = "Completion"
	return true

func collect(id: int) -> bool:
	if id < 0 or id >= POLLEN_COUNT or pollen.has(id):
		return false
	pollen[id] = true
	return true

func keep_exploring() -> bool:
	if not finished or phase != "Completion":
		return false
	phase = "FreeExplore"
	return true

func listen(id: String) -> bool:
	if not id in MOTH_IDS or not rescued.has(id) or encounters.has(id):
		return false
	encounters[id] = true
	return true

func reset() -> void:
	recruited.clear()
	rescued.clear()
	pollen.clear()
	spool_open = false
	finished = false
	phase = "Rescue"
	encounters.clear()
