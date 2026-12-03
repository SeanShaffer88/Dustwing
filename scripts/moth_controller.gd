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
const WALK_SPEED := 1.4
const FLIGHT_SPEED := 3.1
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
	camera = Camera3D.new()
	camera.fov = 73
	camera.near = 0.06
	add_child(camera)
	camera.current = true
	floor_snap_length = 0.15

func look(delta: Vector2) -> void:
	yaw -= delta.x * 0.004
	pitch = clampf(pitch-delta.y*0.0035,-1.1,1.05)

func forward_vector() -> Vector3:
	return Vector3(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))

func takeoff_or_land() -> bool:
	if input_blocked:
		return false
	if mode == Mode.PERCHED:
		landing_requested = false
		mode = Mode.FLYING
		velocity = Vector3.UP*1.5
		return true
	if can_land():
		mode = Mode.PERCHED
		landing_requested = true
		velocity = Vector3.ZERO
		return true
	return false

func can_land() -> bool:
	var hit := _ray(global_position,global_position-Vector3.UP*0.68)
	if hit.is_empty() or hit.normal.y < 0.8:
		return false
	landing_height = hit.position.y + RADIUS
	return true

func _ray(from: Vector3,to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from,to,1,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func _physics_process(delta: float) -> void:
	var axis := Vector2.ZERO if input_blocked else steer
	var right := Vector3(cos(yaw),0,-sin(yaw))
	if mode == Mode.FLYING:
		var desired := (right*axis.x + forward_vector()*-axis.y).limit_length(1.0)*FLIGHT_SPEED + draft_velocity
		velocity = velocity.move_toward(desired,delta*7.0)
	else:
		var flat := Vector3(-sin(yaw),0,-cos(yaw))
		var desired := (right*axis.x+flat*-axis.y).limit_length(1.0)*WALK_SPEED
		velocity.x = move_toward(velocity.x,desired.x,delta*8.0)
		velocity.z = move_toward(velocity.z,desired.z,delta*8.0)
		velocity.y -= 9.8*delta
	move_and_slide()
	if is_on_floor():
		landing_requested = false
	if mode == Mode.PERCHED and not landing_requested and not is_on_floor() and velocity.y < -2.0:
		mode = Mode.FLYING
	if velocity.length_squared() > 0.02 and axis.length_squared() > 0.01:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(-velocity.x,-velocity.z),1.0-exp(-delta*10.0))
	model.animate(delta,mode == Mode.FLYING)
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	# Ray origin stays inside the collision-safe player sphere, even under roofs.
	var target := global_position
	var desired := target-forward_vector()*1.85+Vector3.UP*0.35
	var hit := _ray(target,desired)
	if not hit.is_empty():
		desired = hit.position + hit.normal*0.12
	camera.global_position = desired
	# Camera look target follows the desired pitch, enabling intuitive climb/dive.
	camera.look_at(target+forward_vector()*2.6,Vector3.UP)

func reset_at(point: Vector3) -> void:
	global_position = point
	velocity = Vector3.ZERO
	steer = Vector2.ZERO
	draft_velocity = Vector3.ZERO
	mode = Mode.PERCHED
	landing_requested = true
