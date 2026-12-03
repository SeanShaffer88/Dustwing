extends Node3D
## Original procedural moth. Visuals do not own movement or rescue state.
var wings: Array[Node3D] = []
var phase := 0.0
var flying := false
var reduced_motion := false
var pose_root: Node3D
var landing_remaining := 0.0
const LANDING_DURATION := 0.18

func _ready() -> void:
	pose_root = Node3D.new()
	add_child(pose_root)
	var cream := StandardMaterial3D.new()
	cream.albedo_color = Color("e1d1a7")
	cream.roughness = 0.92
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("705e4b")
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.095
	body_mesh.height = 0.36
	body.mesh = body_mesh
	body.material_override = cream
	body.rotation.x = PI / 2.0
	pose_root.add_child(body)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pose_root.add_child(pivot)
		wings.append(pivot)
		var wing := MeshInstance3D.new()
		var vertices := PackedVector3Array([Vector3(0,0,-0.12),Vector3(side*0.43,0,0.11),Vector3(side*0.22,0,0.3),Vector3(side*0.05,0,0.12)])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2,0,2,3])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		wing.mesh = mesh
		var wing_mat := cream.duplicate() as StandardMaterial3D
		wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		wing.material_override = wing_mat
		pivot.add_child(wing)
		for mark in range(2):
			var eye := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.035
			sphere.height = 0.025
			eye.mesh = sphere
			eye.position = Vector3(side*(0.2+mark*0.07),0.012,0.09+mark*0.06)
			eye.material_override = dark
			pivot.add_child(eye)
		var antenna := MeshInstance3D.new()
		var antenna_mesh := CylinderMesh.new()
		antenna_mesh.top_radius = 0.007
		antenna_mesh.bottom_radius = 0.007
		antenna_mesh.height = 0.17
		antenna.mesh = antenna_mesh
		antenna.position = Vector3(side*0.075,0.09,-0.2)
		antenna.rotation.z = -side*0.45
		antenna.material_override = cream
		pose_root.add_child(antenna)

func animate(delta: float, active: bool) -> void:
	flying = active
	phase += delta * (28.0 if active else 1.7)
	for i in wings.size():
		var amplitude := (0.16 if reduced_motion else 0.52) if active else 0.045
		wings[i].rotation.z = sin(phase) * amplitude * (-1.0 if i == 0 else 1.0)
	landing_remaining = maxf(0.0,landing_remaining-delta)
	if reduced_motion or landing_remaining <= 0.0:
		pose_root.scale = Vector3.ONE
	else:
		# A short mesh-only settling pulse never moves the collision body or camera.
		var settle := sin((1.0-landing_remaining/LANDING_DURATION)*PI)
		pose_root.scale = Vector3(1.0+settle*0.06,1.0-settle*0.09,1.0+settle*0.03)

func landing_feedback() -> void:
	if not reduced_motion:
		landing_remaining = LANDING_DURATION

func clear_feedback() -> void:
	landing_remaining = 0.0
	if is_instance_valid(pose_root):
		pose_root.scale = Vector3.ONE

func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	if enabled:
		clear_feedback()
