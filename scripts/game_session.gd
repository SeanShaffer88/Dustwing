extends RefCounted
## Pure rescue state: recruitment never counts as a completed rescue.

const MOTH_IDS: Array[String] = ["Lumen", "Thimble", "Wisp"]
var recruited: Dictionary = {}
var rescued: Dictionary = {}
var pollen: Dictionary = {}
var spool_open := false
var finished := false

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
	return true

func collect(id: int) -> bool:
	if id < 0 or pollen.has(id):
		return false
	pollen[id] = true
	return true

func reset() -> void:
	recruited.clear()
	rescued.clear()
	pollen.clear()
	spool_open = false
	finished = false
