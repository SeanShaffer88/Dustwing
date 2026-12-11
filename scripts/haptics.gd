extends RefCounted
## Haptics hooks. Each event calls the phone vibration motor and any
## connected controller. Both calls are safe no-ops on desktop.
## set_enabled(false) blocks every hook. Methods return true when a
## hook fires, so tests and callers can confirm the path ran.

var enabled := true

func tap() -> bool:
	return _fire(0.03, 0.3)

func success() -> bool:
	return _fire(0.12, 0.6)

func warning() -> bool:
	return _fire(0.2, 0.85)

func land() -> bool:
	return _fire(0.05, 0.4)

func _fire(duration: float, strength: float) -> bool:
	if not enabled:
		return false
	Input.vibrate_handheld(duration, strength)
	for device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, strength * 0.5, strength, duration)
	return true
