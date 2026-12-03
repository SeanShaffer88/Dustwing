extends CharacterBody3D
## Flight movement is driven by explicit input. Imports have no side effects.
const Visual = preload("res://scripts/moth_visual.gd")
enum Mode { PERCHED, FLYING }
var mode := Mode.PERCHED
var steer := Vector2.ZERO
var yaw := 0.0
var pitch := -0.12
var camera: Camera3D
var model: Node3D
var draft_velocity := Vector3.ZERO
var landing_height := 0.0
var input_blocked := false
var landing_requested := false
var reduced_motion := false
var bank_angle := 0.0
var neutral_elapsed := 0.6
var model_hidden_for_camera := false
const WALK_SPEED := 1.4
const FLIGHT_SPEED := 3.1
const FLIGHT_ACCELERATION := 7.0
const GLIDE_DRAG := 2.0
const FLIGHT_BRAKING := 12.0
const GLIDE_DURATION := 0.12
const MAX_NEUTRAL_COAST := 0.6
const MAX_TOTAL_SPEED := 5.5
const MAX_BANK_ANGLE := PI / 15.0
const BANK_RESPONSE := 9.0
const MODEL_HIDE_DISTANCE := 0.7
const MODEL_SHOW_DISTANCE := 0.9
const RADIUS := 0.15

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)
	model = Visual.new()
	add_child(model)
	model.set_reduced_motion(reduced_motion)
	camera = Camera3D.new()
	camera.fov = 73
	camera.near = 0.06
	add_child(camera)
	camera.current = true
	floor_snap_length = 0.15

func look(delta: Vector2) -> void:
	if not delta.is_finite():
		return
	yaw = wrapf(yaw-delta.x*0.004,-PI,PI)
	pitch = clampf(pitch-delta.y*0.0035,-1.1,1.05)

func forward_vector() -> Vector3:
	return Vector3(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))

func takeoff_or_land() -> bool:
	if input_blocked:
		return false
	if mode == Mode.PERCHED:
		landing_requested = false
		mode = Mode.FLYING
		neutral_elapsed = 0.0
		velocity = Vector3.UP*1.5
		return true
	if can_land():
		mode = Mode.PERCHED
		landing_requested = true
		clear_motion()
		return true
	return false

func can_land() -> bool:
	var hit := _ray(global_position,global_position-Vector3.UP*0.68)
	if hit.is_empty() or hit.normal.y < 0.8:
		return false
	landing_height = hit.position.y + RADIUS
	return true

func _ray(from: Vector3,to: Vector3,mask: int = 1) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from,to,mask,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func _physics_process(delta: float) -> void:
	var axis := Vector2.ZERO if input_blocked else steer
	if not axis.is_finite():
		axis = Vector2.ZERO
	axis = axis.limit_length(1.0)
	if not velocity.is_finite():
		velocity = Vector3.ZERO
	var right := Vector3(cos(yaw),0,-sin(yaw))
	if mode == Mode.FLYING:
		var draft := draft_velocity if draft_velocity.is_finite() else Vector3.ZERO
		draft = draft.limit_length(MAX_TOTAL_SPEED)
		if input_blocked:
			clear_motion()
		elif axis.length_squared() > 0.0001:
			neutral_elapsed = 0.0
			var desired := ((right*axis.x + forward_vector()*-axis.y).limit_length(1.0)*FLIGHT_SPEED + draft).limit_length(MAX_TOTAL_SPEED)
			velocity = velocity.move_toward(desired,delta*FLIGHT_ACCELERATION)
		else:
			# A brief coast preserves momentum, then braking guarantees neutral hover.
			# Drafts remain environmental motion rather than retained steering input.
			neutral_elapsed = minf(neutral_elapsed+delta,MAX_NEUTRAL_COAST)
			var braking := GLIDE_DRAG if neutral_elapsed < GLIDE_DURATION else FLIGHT_BRAKING
			velocity = velocity.move_toward(draft,delta*braking)
			if neutral_elapsed >= MAX_NEUTRAL_COAST:
				velocity = draft
		velocity = velocity.limit_length(MAX_TOTAL_SPEED)
	else:
		var flat := Vector3(-sin(yaw),0,-cos(yaw))
		var desired := (right*axis.x+flat*-axis.y).limit_length(1.0)*WALK_SPEED
		velocity.x = move_toward(velocity.x,desired.x,delta*8.0)
		velocity.z = move_toward(velocity.z,desired.z,delta*8.0)
		velocity.y -= 9.8*delta
	var was_on_floor := is_on_floor()
	move_and_slide()
	if is_on_floor():
		if not was_on_floor and landing_requested:
			model.landing_feedback()
		landing_requested = false
	if mode == Mode.PERCHED and not landing_requested and not is_on_floor() and velocity.y < -2.0:
		mode = Mode.FLYING
	var desired_bank := 0.0
	if velocity.length_squared() > 0.02 and axis.length_squared() > 0.01:
		var heading := atan2(-velocity.x,-velocity.z)
		var turn := angle_difference(model.rotation.y,heading)
		model.rotation.y = lerp_angle(model.rotation.y,heading,1.0-exp(-delta*10.0))
		if mode == Mode.FLYING:
			desired_bank = clampf(-axis.x*MAX_BANK_ANGLE-turn*0.22,-MAX_BANK_ANGLE,MAX_BANK_ANGLE)
	bank_angle = 0.0 if reduced_motion else lerpf(bank_angle,desired_bank,1.0-exp(-delta*BANK_RESPONSE))
	model.rotation.z = bank_angle
	model.animate(delta,mode == Mode.FLYING)
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	# Ray origin stays inside the collision-safe player sphere, even under roofs.
	var target := global_position
	var desired := target-forward_vector()*1.85+Vector3.UP*0.35
	# Camera-only cloth uses mask 8 without becoming a landing surface.
	var hit := _ray(target,desired,9)
	if not hit.is_empty():
		desired = hit.position + hit.normal*0.12
	camera.global_position = desired
	# Camera look target follows the desired pitch, enabling intuitive climb/dive.
	camera.look_at(target+forward_vector()*2.6,Vector3.UP)
	# Obstruction shortening may place the camera inside our own wing/body mesh.
	# Hysteresis changes only this player's presentation, never collision or motion.
	var camera_distance := camera.global_position.distance_to(target)
	if model_hidden_for_camera:
		if camera_distance > MODEL_SHOW_DISTANCE:
			model_hidden_for_camera = false
	elif camera_distance < MODEL_HIDE_DISTANCE:
		model_hidden_for_camera = true
	model.visible = not model_hidden_for_camera

func reset_at(point: Vector3) -> void:
	global_position = point
	clear_motion()
	mode = Mode.PERCHED
	landing_requested = true
	model_hidden_for_camera = false
	if is_instance_valid(model):
		model.visible = true
	if is_instance_valid(camera) and is_inside_tree():
		_update_camera(0.0)

func clear_motion() -> void:
	# Session pause, checkpoint and restart use the same neutral input boundary.
	velocity = Vector3.ZERO
	steer = Vector2.ZERO
	draft_velocity = Vector3.ZERO
	neutral_elapsed = MAX_NEUTRAL_COAST
	bank_angle = 0.0
	if is_instance_valid(model):
		model.rotation.z = 0.0
		model.clear_feedback()

func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	if enabled:
		bank_angle = 0.0
	if is_instance_valid(model):
		model.set_reduced_motion(enabled)
		if enabled:
			model.rotation.z = 0.0
