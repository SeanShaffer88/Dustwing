extends Node3D
## Original bedroom geometry and query-only environment interface.
const Visual = preload("res://scripts/moth_visual.gd")
# Expand around the rescue route, not between its stops. The window and
# nursery threshold stay in place so existing paths and saves retain meaning.
const LEFT_WALL_X := -15.0
const RIGHT_WALL_X := 9.0
const WINDOW_WALL_Z := -10.0
const BACK_WALL_Z := 15.0
const CEILING_HEIGHT := 14.0
const START := Vector3(-4.5,3.08,5.6)
const SAFE_ZONE := Vector3(0,4.0,-8.25)
const FAN_CENTER := Vector3(-5,3.7,-0.1)
const MOTH_POSITIONS := {
	"Lumen": Vector3(-3.2,3.13,4.2),
	"Thimble": Vector3(-5.2,6.48,-4.0),
	"Wisp": Vector3(-6,3.14,2.0)
}
var moths: Dictionary = {}
var pollen: Array[Node3D] = []
var spool: StaticBody3D
var fan_rotor: Node3D
var beam: SpotLight3D
var beam_visual: MeshInstance3D
var time := 0.0
var materials: Dictionary = {}
var spool_open := false
var reduced_motion := false
var pencil_open := false
var tie_released := false
var fan_redirected := false
var pencil: StaticBody3D
var curtain_panel: Node3D
var curtain_camera_panel: StaticBody3D
var curtain_folds: Array[Node3D] = []
var draft_direction := Vector3.UP
var draft_target := Vector3.UP
var draft_blend_start := Vector3.UP
var draft_blend_elapsed := 0.4
const DRAFT_BLEND_DURATION := 0.4
var draft_motes: Array[Node3D] = []
var perch_points: Dictionary = {
	"Lampshade":Vector3(-7,6.2,5.6),
	"Picture Frame":Vector3(8.6,5.3,3),
	"Curtain Ledge":Vector3(3.9,4.1,-9.1),
	"Nursery Perch":Vector3(16.6,4.2,1.5)
}
const PENCIL_ANCHOR := Vector3(-2.3,3.3,6.15)
const TIE_ANCHOR := Vector3(3.5,4.4,-8.75)
const FAN_ANCHOR := Vector3(-5,2.9,0.8)
const PENCIL_START := Vector3(-3.65,3.04,5.0)
const PENCIL_END := Vector3(-0.375,2.55,4.0)
const PENCIL_SIZE := Vector3(3.35,0.12,0.68)
const PENCIL_ANGLE := 0.2397

func _ready() -> void:
	_build_lighting()
	_build_room()
	_build_nursery()
	_build_furniture()
	_build_exploration()
	_build_objectives()

func mat(color: String, emission := false) -> StandardMaterial3D:
	var key := color+str(emission)
	if materials.has(key):
		return materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	material.roughness = 0.88
	if emission:
		material.emission_enabled = true
		material.emission = Color(color)
		material.emission_energy_multiplier = 1.4
	materials[key] = material
	return material

func box(label: String, point: Vector3, size: Vector3, color: String, solid := true, parent: Node3D = self) -> Node3D:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.name = label
	parent.add_child(node)
	node.position = point
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = mat(color)
	node.add_child(mesh)
	if solid:
		node.collision_layer = 1
		node.collision_mask = 2
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		node.add_child(collider)
	return node

func cylinder(point: Vector3, radius: float, height: float, color: String, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	node.mesh = mesh
	node.material_override = mat(color)
	parent.add_child(node)
	node.position = point
	return node

func label_at(text: String, point: Vector3, color := Color("d6e9de"), scale_factor := 0.006) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = scale_factor
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 5
	label.no_depth_test = false
	# Nearby world text must not grow across the camera or cover touch/HUD hints.
	label.visibility_range_begin = 3.0
	label.visibility_range_end = 14.0
	add_child(label)
	label.position = point
	return label

func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("101c31")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("7895bd")
	settings.ambient_light_energy = 0.65
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = settings
	add_child(environment)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("aecfff")
	moon.light_energy = 0.8
	moon.rotation_degrees = Vector3(-37,-26,0)
	moon.shadow_enabled = true
	add_child(moon)
	var warm := OmniLight3D.new()
	warm.position = Vector3(-7,5,5)
	warm.light_color = Color("ffc982")
	warm.light_energy = 2.0
	warm.omni_range = 12
	add_child(warm)
	var cool := OmniLight3D.new()
	cool.position = Vector3(0,5,-7)
	cool.light_color = Color("b8e3ff")
	cool.light_energy = 2.4
	cool.omni_range = 13
	add_child(cool)

func _build_room() -> void:
	var width := RIGHT_WALL_X - LEFT_WALL_X
	var depth := BACK_WALL_Z - WINDOW_WALL_Z
	var center_x := (LEFT_WALL_X + RIGHT_WALL_X) * 0.5
	var center_z := (WINDOW_WALL_Z + BACK_WALL_Z) * 0.5
	var middle_y := CEILING_HEIGHT * 0.5
	box("Floor",Vector3(center_x,-0.15,center_z),Vector3(width,0.3,depth),"5a4436")
	# Keep the seams running across the expanded floor to show the distance
	# from the moth-sized route to the room's walls.
	for x in range(int(LEFT_WALL_X) + 1, int(RIGHT_WALL_X)):
		box("FloorboardSeam",Vector3(x,0.005,center_z),Vector3(0.018,0.008,depth),"302d2c",false)
	for z in [-7,-2,3,8,13]:
		box("FloorboardEnd",Vector3(center_x,0.008,z),Vector3(width,0.008,0.015),"3e302b",false)
	box("LeftWall",Vector3(LEFT_WALL_X - 0.1,middle_y,center_z),Vector3(0.2,CEILING_HEIGHT,depth),"424958")
	# Keep the nursery opening and sill at the original height and location.
	var south_depth := 0.5 - WINDOW_WALL_Z
	var north_depth := BACK_WALL_Z - 2.5
	box("RightWallSouth",Vector3(RIGHT_WALL_X + 0.1,middle_y,0.5 - south_depth * 0.5),Vector3(0.2,CEILING_HEIGHT,south_depth),"424958")
	box("RightWallNorth",Vector3(RIGHT_WALL_X + 0.1,middle_y,2.5 + north_depth * 0.5),Vector3(0.2,CEILING_HEIGHT,north_depth),"424958")
	var door_top := 5.5
	box("DoorLintel",Vector3(RIGHT_WALL_X + 0.1,(CEILING_HEIGHT + door_top) * 0.5,1.5),Vector3(0.2,CEILING_HEIGHT - door_top,2.0),"424958")
	box("BackWall",Vector3(center_x,middle_y,BACK_WALL_Z),Vector3(width,CEILING_HEIGHT,0.3),"4b4651")
	var west_span := -3.2 - LEFT_WALL_X
	var east_span := RIGHT_WALL_X - 3.2
	box("WindowWallLeft",Vector3(LEFT_WALL_X + west_span * 0.5,middle_y,WINDOW_WALL_Z),Vector3(west_span,CEILING_HEIGHT,0.3),"424958")
	box("WindowWallRight",Vector3(RIGHT_WALL_X - east_span * 0.5,middle_y,WINDOW_WALL_Z),Vector3(east_span,CEILING_HEIGHT,0.3),"424958")
	box("WindowWallBottom",Vector3(0,1.4,WINDOW_WALL_Z),Vector3(6.4,2.8,0.3),"424958")
	var window_top := 7.6
	box("WindowWallTop",Vector3(0,(CEILING_HEIGHT + window_top) * 0.5,WINDOW_WALL_Z),Vector3(6.4,CEILING_HEIGHT - window_top,0.3),"424958")
	box("WindowGlass",Vector3(0,5.15,-10.12),Vector3(6.4,4.7,0.1),"243f64")
	box("Ceiling",Vector3(center_x,CEILING_HEIGHT + 0.05,center_z),Vector3(width,0.1,depth),"343a4a")
	_build_scale_landmarks(center_x,center_z,width,depth)
	box("WindowSill",Vector3(0,3.3,-8.8),Vector3(6.5,0.5,2.4),"9cabb9")
	for x in [-3.3,3.3]:
		box("WindowFrame",Vector3(x,5.2,-9.8),Vector3(0.16,5.2,0.3),"b1b8bc")
	box("WindowCross",Vector3(0,5.2,-9.7),Vector3(6.5,0.15,0.3),"b1b8bc")
	box("WindowMullion",Vector3(0,5.2,-9.7),Vector3(0.13,5.0,0.3),"b1b8bc")
	var moon := MeshInstance3D.new()
	var disc := SphereMesh.new()
	disc.radius = 0.65
	disc.height = 1.3
	moon.mesh = disc
	moon.material_override = mat("e6edce",true)
	moon.position = Vector3(1.4,6.6,-9.72)
	add_child(moon)
	for side in [-1,1]:
		for fold in range(5):
			var curtain := box("Curtain",Vector3(side*(3.4+fold*0.16),5.2,-9.45),Vector3(0.2,5.3,0.28),"536f88",false)
			curtain_folds.append(curtain)
			# Camera-only bounds conservatively include decorative sway. Character
			# movement/landing and all fixed supports continue to use layer 1.
			camera_blocker(curtain.position,Vector3(0.36,5.45,0.42))
	for i in range(9):
		var x := -2.9+i*0.68
		var tower := box("DistantBuilding",Vector3(x,3.9+(i%3)*0.3,-9.79),Vector3(0.45,1.5+(i%3)*0.6,0.05),"13253c",false)
		for row in range(3):
			box("CityWindow",Vector3(0,0.1+row*0.25,0.04),Vector3(0.08,0.08,0.01),"bca270",false,tower)
	label_at("MOONLIT HAVEN",Vector3(0,4.6,-8.6),Color("bce7ef"),0.009)

func _build_scale_landmarks(center_x: float, center_z: float, width: float, depth: float) -> void:
	# A closed human-sized door and its brass knob give the moth a familiar
	# object for comparison. The existing wall provides collision.
	var door_x := -11.25
	var door_z := WINDOW_WALL_Z + 0.18
	box("HallDoorFrame",Vector3(door_x,4.85,door_z),Vector3(5.0,9.7,0.15),"92836b",false)
	box("HallDoor",Vector3(door_x,4.63,door_z + 0.07),Vector3(4.45,9.24,0.16),"63566a",false)
	for y in [2.35,6.8]:
		box("HallDoorPanel",Vector3(door_x,y,door_z + 0.17),Vector3(3.55,3.68,0.08),"776576",false)
	var knob := cylinder(Vector3(door_x + 1.66,4.53,door_z + 0.29),0.31,0.24,"c4a26d")
	knob.name = "HallDoorknob"
	knob.rotation.x = PI * 0.5
	box("WestBaseboard",Vector3(LEFT_WALL_X + 0.12,0.24,center_z),Vector3(0.22,0.48,depth),"736058",false)
	box("RearBaseboard",Vector3(center_x,0.24,BACK_WALL_Z - 0.19),Vector3(width,0.48,0.15),"736058",false)

func _build_nursery() -> void:
	# A second, smaller room past the bedroom doorway. It is a quiet
	# place to scout. It holds no rescue and no pollen.
	box("NurseryFloor",Vector3(13.2,-0.15,1.5),Vector3(8.4,0.3,9.0),"5a4436")
	box("NurseryCeiling",Vector3(13.2,10.05,1.5),Vector3(8.4,0.1,9.0),"343a4a")
	box("NurseryRightWall",Vector3(17.5,5,1.5),Vector3(0.2,10,9.0),"4b4651")
	box("NurseryBackWall",Vector3(13.2,5,-3.1),Vector3(8.6,10,0.2),"424958")
	box("NurseryFrontWall",Vector3(13.2,5,6.1),Vector3(8.6,10,0.2),"424958")
	box("NurseryRug",Vector3(13.2,0.02,1.5),Vector3(4.2,0.04,3.4),"746052",false)
	# A crib stands against the back wall. Its rails are simple boxes.
	for x in [11.6,14.4]:
		box("CribEnd",Vector3(x,0.85,-1.6),Vector3(0.14,1.7,2.2),"765139")
	for i in range(6):
		box("CribRail",Vector3(11.7+i*0.5,0.95,-0.55),Vector3(0.07,1.5,0.07),"9b7250")
	box("CribMattress",Vector3(13,0.45,-1.6),Vector3(2.9,0.25,2.1),"9b9e9d")
	box("CribBlanket",Vector3(13,0.62,-1.9),Vector3(2.9,0.1,1.4),"415f79",false)
	# A rocking chair faces the small round window.
	box("ChairSeat",Vector3(15.6,0.75,4.2),Vector3(1.5,0.14,1.4),"674635")
	box("ChairBack",Vector3(15.6,1.7,4.85),Vector3(1.5,1.9,0.14),"674635")
	for x in [15.0,16.2]:
		for z in [3.7,4.7]:
			box("ChairLeg",Vector3(x,0.35,z),Vector3(0.12,0.7,0.12),"4f3d39")
	box("NurseryWindow",Vector3(17.38,5.4,1.5),Vector3(0.06,2.2,2.2),"243f64",false)
	var moon := MeshInstance3D.new()
	var disc := SphereMesh.new()
	disc.radius = 0.4
	disc.height = 0.8
	moon.mesh = disc
	moon.material_override = mat("e6edce",true)
	moon.position = Vector3(17.3,5.9,1.2)
	add_child(moon)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(13.2,4.5,1.5)
	lamp.light_color = Color("ffd9a0")
	lamp.light_energy = 1.2
	lamp.omni_range = 7
	add_child(lamp)
	label_at("THE NURSERY",Vector3(13.2,3.4,1.5),Color("dbcba0"),0.006)

func room_name_at(point: Vector3) -> String:
	return "Nursery" if point.x > 9.2 else "Bedroom"

func _build_furniture() -> void:
	box("BedsideTable",Vector3(-5,1.45,4),Vector3(6,2.9,6),"765139")
	box("TableTop",Vector3(-5,2.91,4),Vector3(6.3,0.12,6.2),"9b7250")
	for z in [2.3,3.7,5.1]:
		box("Drawer",Vector3(-1.98,1.5,z),Vector3(0.06,1.0,1.25),"674635",false)
		cylinder(Vector3(-1.85,1.5,z),0.17,0.20,"c0a46c").rotation.z = PI/2
	box("BedBase",Vector3(4,0.7,2.0),Vector3(5.8,1.4,9),"604438")
	box("Mattress",Vector3(4,1.65,2),Vector3(5.8,0.6,9),"9b9e9d")
	box("Duvet",Vector3(4,2.02,3.0),Vector3(5.9,0.24,6.9),"415f79")
	for z in range(0,7):
		box("QuiltStitch",Vector3(4,2.15,z),Vector3(5.8,0.012,0.025),"637b8b",false)
	for x in [2.7,5.3]:
		box("Pillow",Vector3(x,2.13,-1.25),Vector3(2.3,0.4,1.5),"c2bca9")
	box("Headboard",Vector3(4,2.0,-2.7),Vector3(6.4,4,0.35),"4f3d39")
	box("Shelf",Vector3(-5.2,6.15,-4),Vector3(4.5,0.35,2.3),"967453")
	for x in [-7.1,-3.3]:
		box("ShelfBracket",Vector3(x,5.8,-4.7),Vector3(0.12,0.65,0.8),"363d49")
	for i in range(5):
		var book := box("ShelfBook",Vector3(-6.7+i*0.5,6.85,-4.6),Vector3(0.38,1.1,0.9),["795348","566c74","8b7850","4e6371","65536c"][i])
		box("BookBand",Vector3(0,0.25,0.46),Vector3(0.35,0.06,0.02),"c3a366",false,book)
	for i in range(3):
		box("BookCover",Vector3(-3.5,3.08+i*0.29,1.9),Vector3(2.3,0.08,1.7),["674f69","647c73","9b7151"][i])
		box("BookPages",Vector3(-3.5,3.21+i*0.29,1.9),Vector3(2.1,0.18,1.58),"d8cbb0")
	# A tiny lamp becomes a towering landmark without an expensive transparent shade.
	cylinder(Vector3(-7,3.05,5.6),0.58,0.12,"a98b5c")
	cylinder(Vector3(-7,4.3,5.6),0.06,2.5,"a98b5c")
	var shade := cylinder(Vector3(-7,5.6,5.6),1.1,1.1,"dcb77a")
	shade.mesh = shade.mesh.duplicate()
	shade.mesh.top_radius = 0.62
	for i in range(8):
		var theta := i*TAU/8.0
		cylinder(Vector3(-7+cos(theta)*0.9,5.6,5.6+sin(theta)*0.9),0.025,0.8,"9f825a")
	# Desk fan points upward. The visible motes show its climb route to the shelf.
	box("FanBase",Vector3(-5,0.16,-0.1),Vector3(1.7,0.3,1.4),"727f83")
	cylinder(Vector3(-5,1.2,-0.1),0.09,2.0,"a9ada6")
	fan_rotor = Node3D.new()
	add_child(fan_rotor)
	fan_rotor.position = Vector3(-5,2.3,-0.1)
	for i in range(4):
		var blade := box("FanBlade",Vector3.ZERO,Vector3(0.25,0.06,1.5),"7e989d",false,fan_rotor)
		blade.rotation.y = i*PI/2.0
		blade.position = Vector3(sin(i*PI/2.0)*0.5,0,cos(i*PI/2.0)*0.5)
	cylinder(Vector3(-5,2.36,-0.1),0.22,0.18,"d3c7a7")
	for i in range(20):
		var ring := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.025
		sphere.height = 0.05
		ring.mesh = sphere
		ring.material_override = mat("a9d7df",true)
		ring.position = Vector3(-5+sin(i*2.4)*0.65,2.7+i*0.17,-0.1+cos(i*2.4)*0.65)
		ring.add_to_group("draft_motes")
		add_child(ring)
		draft_motes.append(ring)
	label_at("RIDE THE DRAFT",Vector3(-5,3.3,0),Color("acdbe1"),0.006)
	# A small storage nook has one opening; moving the spool opens that opening.
	box("NookLeft",Vector3(-6.85,3.6,2),Vector3(0.16,1.3,2.0),"5d6877")
	box("NookRight",Vector3(-5.15,3.6,2),Vector3(0.16,1.3,2.0),"5d6877")
	box("NookBack",Vector3(-6,3.6,1.0),Vector3(1.85,1.3,0.16),"5d6877")
	box("NookRoof",Vector3(-6,4.3,2),Vector3(1.85,0.15,2.2),"6e7b84")
	spool = StaticBody3D.new()
	spool.name = "MovableSpool"
	spool.collision_layer = 1
	spool.collision_mask = 2
	spool.position = Vector3(-6,3.52,3.1)
	add_child(spool)
	var shape := CollisionShape3D.new()
	var cylinder_shape := CylinderShape3D.new()
	cylinder_shape.radius = 0.82
	cylinder_shape.height = 1.2
	shape.shape = cylinder_shape
	spool.add_child(shape)
	cylinder(Vector3.ZERO,0.76,1.04,"9d6f55",spool)
	cylinder(Vector3(0,0.56,0),0.85,0.12,"c3a47b",spool)
	cylinder(Vector3(0,-0.56,0),0.85,0.12,"c3a47b",spool)
	for i in range(10):
		cylinder(Vector3(0,-0.45+i*0.1,0),0.78,0.025,"c09375",spool)
	label_at("A MOTH IS TRAPPED INSIDE",Vector3(-6,4.65,2),Color("e5c896"),0.005)
	# Ground clutter gives hiding places between landmarks.
	box("Rug",Vector3(0,0.02,4),Vector3(3.1,0.04,5.0),"746052",false)
	box("SlipperLeft",Vector3(0,0.25,6),Vector3(0.9,0.5,2),"62717b")
	box("SlipperRight",Vector3(1,0.25,6.7),Vector3(0.9,0.5,2),"62717b")
	for i in range(4):
		box("FloorBooks",Vector3(-2.6,0.15+i*0.25,-5),Vector3(2.4,0.24,1.6),["65756b","7d6158","566d7d","8e7b5c"][i])
	box("Wardrobe",Vector3(7.4,3.1,-7.4),Vector3(2.8,6.2,4.6),"59483c")
	box("WardrobeSeam",Vector3(5.98,3.1,-7.4),Vector3(0.02,5.6,0.04),"302c2c",false)
	beam = SpotLight3D.new()
	beam.position = Vector3(6,7,6)
	beam.light_color = Color("ffe6ad")
	beam.light_energy = 4.0
	beam.spot_range = 16
	beam.spot_angle = 17
	beam.shadow_enabled = true
	add_child(beam)
	label_at("KEEP OUT OF THE MOVING LIGHT",Vector3(2.0,3.4,5.0),Color("d6b982"),0.005)

func _build_objectives() -> void:
	for id in MOTH_POSITIONS:
		var body := CharacterBody3D.new()
		body.name = id
		body.position = MOTH_POSITIONS[id]
		body.collision_layer = 4
		body.collision_mask = 1
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.14
		shape.shape = sphere
		body.add_child(shape)
		var visual := Visual.new()
		body.add_child(visual)
		add_child(body)
		moths[id] = body
		var title := Label3D.new()
		title.text = id
		title.font_size = 34
		title.pixel_size = 0.005
		title.position.y = 0.52
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		body.add_child(title)
	var route: Array[Vector3] = [Vector3(-3.8,3.4,4.7),Vector3(-3.2,3.5,3.0),Vector3(-3.2,3.8,0.8),Vector3(-5,4.6,-0.1),Vector3(-5,5.7,-0.1),Vector3(-5.2,6.6,-2.7),Vector3(-4,6.7,-4),Vector3(-3,5.8,-5),Vector3(-2,5,-6),Vector3(-1,4.3,-7),Vector3(0.5,4,-8),Vector3(-6,3.5,4.5),Vector3(-7,6.5,5.6),Vector3(8.6,5.6,3),Vector3(3.9,4.4,-9.1)]
	for i in route.size():
		var root := Node3D.new()
		root.position = route[i]
		var sphere := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.07
		mesh.height = 0.14
		sphere.mesh = mesh
		sphere.material_override = mat("e9dc9c",true)
		root.add_child(sphere)
		add_child(root)
		pollen.append(root)
		if i == 14:
			root.visible = false

func open_spool() -> bool:
	if spool_open:
		return false
	spool_open = true
	spool.position.x -= 1.8
	return true

func _build_exploration() -> void:
	# Only the horizontal supports collide; curtain motion remains presentation.
	for name in perch_points:
		var point: Vector3 = perch_points[name]
		var size := Vector3(1.4,0.14,0.8)
		if name == "Lampshade":
			size = Vector3(1.5,0.14,1.2)
		box(name+"Perch",point,size,"bda578")
		label_at(name+" Perch",point+Vector3.UP*0.65,Color("dbcba0"),0.004)
	# Frame contents use original geometric artwork and are fixed to the room wall.
	box("PictureFrame",Vector3(8.98,4.65,3),Vector3(0.12,1.3,1.9),"ad8e61",false)
	box("PictureArt",Vector3(8.9,4.65,3),Vector3(0.02,1.0,1.6),"456574",false)
	cylinder(Vector3(8.86,4.9,2.65),0.16,0.03,"e3cb91").rotation.z = PI/2
	# Closed pencil rests entirely on the table. Open pencil is a fixed safe ramp.
	pencil = box("PencilBridge",PENCIL_START,PENCIL_SIZE,"c69a48") as StaticBody3D
	box("PencilEraser",Vector3(-1.45,0,0),Vector3(0.35,0.13,0.7),"bd7877",false,pencil)
	box("PencilBand",Vector3(-1.2,0,0),Vector3(0.14,0.14,0.71),"a4aaa7",false,pencil)
	box("PencilLead",Vector3(1.58,0,0),Vector3(0.18,0.12,0.65),"554639",false,pencil)
	label_at("Roll A Pencil Into A Shortcut",PENCIL_ANCHOR+Vector3.UP*0.55,Color("dbcba0"),0.0045)
	curtain_panel = box("CurtainPocketCover",Vector3(3.9,5.35,-9.55),Vector3(1.0,2.5,0.08),"8ca4b0",false)
	curtain_camera_panel = camera_blocker(curtain_panel.position,Vector3(1.0,2.5,0.08))
	var tie := cylinder(TIE_ANCHOR,0.13,0.04,"d5b97c")
	tie.rotation.z = PI/2
	label_at("A Tied Curtain Hides A Pocket",TIE_ANCHOR+Vector3.UP*0.5,Color("c0dbe4"),0.004)
	label_at("Redirect Fan",FAN_ANCHOR+Vector3(0,0.3,0.5),Color("b9dbe0"),0.004)

func camera_blocker(point: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "CurtainCameraOnly"
	body.collision_layer = 8
	body.collision_mask = 0
	body.position = point
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	body.add_child(shape)
	add_child(body)
	return body

func pollen_available(id: int) -> bool:
	return id >= 0 and id < pollen.size() and (id != 14 or tie_released)

func _actor_volume_clear(center: Vector3, size: Vector3) -> bool:
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,center)
	query.collision_mask = 6
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _pencil_clear() -> bool:
	# Conservative authored sweep includes the ramp's slope and both endpoints.
	var low := Vector3(-5.4,2.0,3.6)
	var high := Vector3(1.4,3.12,5.8)
	return _actor_volume_clear((low+high)/2.0,high-low)

func _tie_clear() -> bool:
	# The visual cover shifts toward +X, with fixed perch support untouched.
	return _actor_volume_clear(Vector3(4.25,5.35,-9.55),Vector3(1.7,2.5,0.08))

func interaction_target(point: Vector3) -> Dictionary:
	var candidates: Array[Dictionary] = []
	if not pencil_open:
		candidates.append({"kind":"pencil","label":"Roll Pencil","point":PENCIL_ANCHOR})
	if not tie_released:
		candidates.append({"kind":"tie","label":"Release Tie","point":TIE_ANCHOR})
	candidates.append({"kind":"fan","label":"Restore Fan" if fan_redirected else "Redirect Fan","point":FAN_ANCHOR})
	var nearest: Dictionary = {}
	var distance := 1.35
	for candidate in candidates:
		var gap := point.distance_to(candidate.point)
		if gap < distance and clear_line(point,candidate.point):
			nearest = candidate
			distance = gap
	return nearest

func activate_interaction(kind: String, point: Vector3) -> bool:
	# Re-query ownership, state, distance and LOS immediately before applying.
	var current := interaction_target(point)
	if current.get("kind","") != kind:
		return false
	match kind:
		"pencil":
			if not _pencil_clear():
				return false
			apply_pencil_open()
		"tie":
			if not _tie_clear():
				return false
			apply_tie_released()
		"fan":
			fan_redirected = not fan_redirected
			draft_blend_start = draft_direction
			draft_blend_elapsed = 0.0
			draft_target = Vector3(0,0.65,-0.76).normalized() if fan_redirected else Vector3.UP
		_:
			return false
	return true

## State application without occupancy checks. Activation uses these
## after its checks. Save restore uses them on a fresh room.
func apply_pencil_open() -> void:
	pencil.position = PENCIL_END
	pencil.rotation.z = -PENCIL_ANGLE
	pencil_open = true

func apply_tie_released() -> void:
	if tie_released:
		return
	tie_released = true
	curtain_panel.position.x += 0.7
	curtain_camera_panel.position.x += 0.7
	pollen[14].visible = true

func apply_fan_redirected(redirected: bool) -> void:
	fan_redirected = redirected
	draft_target = Vector3(0,0.65,-0.76).normalized() if redirected else Vector3.UP
	draft_direction = draft_target
	draft_blend_start = draft_target
	draft_blend_elapsed = DRAFT_BLEND_DURATION

func clear_line(from: Vector3,to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from,to,1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func in_draft(point: Vector3) -> bool:
	return Vector2(point.x+5,point.z+0.1).length() < 1.0 and point.y > 2.4 and point.y < 6.7

func draft_velocity_at(point: Vector3) -> Vector3:
	if not in_draft(point):
		return Vector3.ZERO
	return draft_direction*2.2

func perch_name_at(point: Vector3) -> String:
	for name in perch_points:
		var origin: Vector3 = perch_points[name]
		if absf(point.y-origin.y-0.23)<0.24 and Vector2(point.x-origin.x,point.z-origin.z).length()<0.65:
			return name
	if absf(point.y-6.48)<0.3 and point.x>-7.4 and point.x < -3.0 and point.z > -5.2 and point.z < -2.8:
		return "High Shelf"
	return ""

func light_exposure(point: Vector3) -> bool:
	var direction := -beam.global_basis.z
	var vector := point-beam.global_position
	return vector.length() < 15.0 and vector.normalized().dot(direction) > cos(deg_to_rad(15.0)) and clear_line(beam.global_position,point)

func advance(delta: float) -> void:
	time += delta
	draft_blend_elapsed = minf(DRAFT_BLEND_DURATION,draft_blend_elapsed+delta)
	draft_direction = draft_blend_start.slerp(draft_target,draft_blend_elapsed/DRAFT_BLEND_DURATION).normalized()
	if not reduced_motion:
		fan_rotor.rotation.y += delta*8.0
	fan_rotor.rotation.x = atan2(draft_direction.z,draft_direction.y)
	var target := Vector3(1+sin(time*0.45)*4.0,0,3+cos(time*0.45)*2)
	beam.look_at(target,Vector3.UP)
	for i in curtain_folds.size():
		curtain_folds[i].rotation.z = 0.0 if reduced_motion else sin(time*0.65+i*0.45)*0.025
		curtain_folds[i].rotation.x = 0.0 if reduced_motion else sin(time*0.5+i*0.3)*0.018
	for mote in draft_motes:
		if not reduced_motion:
			mote.position += draft_direction*delta*1.5
		if mote.position.y > 6.5:
			mote.position.y = 2.7
			mote.position.x = -5+sin(time)*0.5
			mote.position.z = -0.1+cos(time)*0.5
		if mote.position.z < -2.0:
			mote.position = Vector3(-5,2.7,-0.1)
