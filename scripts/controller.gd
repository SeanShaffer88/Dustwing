extends RefCounted
## Game controller input. The left stick and D-pad move. The right stick
## looks. A is the primary action. X or B is the context action.
## Start pauses. A test override can replace the real device, so the
## headless tests drive the same code path as a real controller.

const DEADZONE := 0.2

var override_enabled := false
var override_move := Vector2.ZERO
var override_look := Vector2.ZERO
var override_buttons: Dictionary = {}

func set_override(move: Vector2, look: Vector2, buttons: Dictionary) -> void:
	override_enabled = true
	override_move = move
	override_look = look
	override_buttons = buttons.duplicate()

func clear_override() -> void:
	override_enabled = false
	override_move = Vector2.ZERO
	override_look = Vector2.ZERO
	override_buttons.clear()

func move_axis() -> Vector2:
	if override_enabled:
		return apply_deadzone(override_move)
	var axis := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		axis.x -= 1.0
	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		axis.x += 1.0
	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
		axis.y -= 1.0
	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
		axis.y += 1.0
	return apply_deadzone(axis.limit_length(1.0))

func look_axis() -> Vector2:
	if override_enabled:
		return apply_deadzone(override_look)
	return apply_deadzone(Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)))

func buttons() -> Dictionary:
	if override_enabled:
		return {
			"primary": bool(override_buttons.get("primary", false)),
			"context": bool(override_buttons.get("context", false)),
			"pause": bool(override_buttons.get("pause", false)),
		}
	return {
		"primary": Input.is_joy_button_pressed(0, JOY_BUTTON_A),
		"context": Input.is_joy_button_pressed(0, JOY_BUTTON_X) or Input.is_joy_button_pressed(0, JOY_BUTTON_B),
		"pause": Input.is_joy_button_pressed(0, JOY_BUTTON_START),
	}

func is_neutral() -> bool:
	var state := buttons()
	return move_axis().length() < 0.05 and look_axis().length() < 0.05 and not state.primary and not state.context and not state.pause

static func apply_deadzone(axis: Vector2) -> Vector2:
	var length := axis.length()
	if length < DEADZONE:
		return Vector2.ZERO
	return axis.normalized() * minf(1.0, (length - DEADZONE) / (1.0 - DEADZONE))
