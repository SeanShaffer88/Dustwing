extends Node3D
## Composition root. Session rules, movement, world and input remain independent.
const Session = preload("res://scripts/game_session.gd")
const Bedroom = preload("res://scripts/bedroom.gd")
const Moth = preload("res://scripts/moth_controller.gd")
const Controls = preload("res://scripts/touch_controls.gd")
var session := Session.new()
var bedroom: Node3D
var player: CharacterBody3D
var controls: Control
var paused := false
var exposure := 0.0
var message := "Scout The Bedroom. Bring Lost Moths To The Window."
var message_time := 9.0
var last_safe := Bedroom.START
var neutral_required := false
var follower_paths: Dictionary = {}

func _ready() -> void:
	bedroom = Bedroom.new()
	add_child(bedroom)
	player = Moth.new()
	add_child(player)
	player.position = Bedroom.START
	player.yaw = -0.08
	var layer := CanvasLayer.new()
	add_child(layer)
	controls = Controls.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(controls)
	controls.primary_pressed.connect(_primary)
	controls.context_pressed.connect(_context)
	controls.pause_pressed.connect(toggle_pause)
	controls.restart_pressed.connect(restart)
	controls.look_changed.connect(_look)
	get_tree().root.focus_exited.connect(_focus_lost)
	_update_hud()

func _focus_lost() -> void:
	if not paused:
		toggle_pause()

func toggle_pause() -> void:
	if session.finished:
		return
	paused = not paused
	controls.paused = paused
	controls.clear_input()
	player.steer = Vector2.ZERO
	player.velocity = Vector3.ZERO
	player.input_blocked = paused
	neutral_required = true
	# Root remains alive to resume. World and character are explicitly stopped.
	player.set_physics_process(not paused)
	set_physics_process(not paused)
	controls.queue_redraw()

func _look(delta: Vector2) -> void:
	if not paused and not session.finished:
		player.look(delta)

func _keyboard_axis() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))

func _physics_process(delta: float) -> void:
	if paused or session.finished:
		return
	var keyboard := _keyboard_axis()
	if neutral_required:
		if not Input.is_physical_key_pressed(KEY_W) and not Input.is_physical_key_pressed(KEY_A) and not Input.is_physical_key_pressed(KEY_S) and not Input.is_physical_key_pressed(KEY_D) and not Input.is_physical_key_pressed(KEY_SPACE) and not Input.is_physical_key_pressed(KEY_E):
			neutral_required = false
		keyboard = Vector2.ZERO
	player.steer = (controls.move+keyboard).limit_length(1.0)
	player.draft_velocity = Vector3.UP*2.2 if bedroom.in_draft(player.position) and player.mode == Moth.Mode.FLYING else Vector3.ZERO
	bedroom.advance(delta)
	_update_followers(delta)
	if bedroom.light_exposure(player.position):
		exposure += delta
	else:
		exposure = maxf(0,exposure-delta*1.5)
	if exposure >= 2.5:
		_checkpoint_return()
	if player.position.y < -0.5 or absf(player.position.x) > 11 or absf(player.position.z) > 12:
		_checkpoint_return()
	message_time = maxf(0,message_time-delta)
	_update_hud()

func _checkpoint_return() -> void:
	player.reset_at(last_safe)
	controls.clear_input()
	exposure = 0
	neutral_required = true
	_show_message("Back In Cover. Rescued Moths Are Still Safe.",5)
	# Followers stay where they are; no teleport bypasses a closed route.

func _primary() -> void:
	if paused or session.finished or neutral_required:
		return
	if player.takeoff_or_land():
		_show_message("Look Up And Steer Forward To Climb. Release To Hover." if player.mode == Moth.Mode.FLYING else "Perched. Scout A Route Before Taking Off.",4)
		if player.mode == Moth.Mode.PERCHED:
			last_safe = player.position

func context_target() -> Dictionary:
	if paused or session.finished:
		return {}
	# Priority is stable: free the route, recruit, then collect pollen.
	var spool_point: Vector3 = bedroom.spool.global_position+Vector3(0,0,0.85)
	var front_approach: bool = player.position.z > bedroom.spool.position.z+0.9 and absf(player.position.x-bedroom.spool.position.x) < 0.8
	if not session.spool_open and front_approach and player.position.distance_to(spool_point) < 1.45 and bedroom.clear_line(player.position,spool_point):
		return {"kind":"push","label":"Push","point":spool_point}
	var best_distance := 1.5
	var nearest := ""
	for id in Session.MOTH_IDS:
		if session.rescued.has(id) or session.recruited.has(id) or (id == "Wisp" and not session.spool_open):
			continue
		var moth: CharacterBody3D = bedroom.moths[id]
		var distance := player.position.distance_to(moth.position)
		if distance < best_distance and bedroom.clear_line(player.position,moth.position):
			best_distance = distance
			nearest = id
	if not nearest.is_empty():
		return {"kind":"guide","label":"Guide","id":nearest}
	var pollen_distance := 1.05
	var pollen_id := -1
	for i in bedroom.pollen.size():
		if session.pollen.has(i):
			continue
		var point: Vector3 = bedroom.pollen[i].position
		var distance := player.position.distance_to(point)
		if distance < pollen_distance and bedroom.clear_line(player.position,point):
			pollen_id = i
			pollen_distance = distance
	if pollen_id >= 0:
		return {"kind":"collect","label":"Collect","id":pollen_id}
	return {}

func _context() -> void:
	if neutral_required:
		return
	# Always re-query at activation; a stale visible button grants no authority.
	var target := context_target()
	match target.get("kind",""):
		"push":
			if bedroom.open_spool():
				session.spool_open = true
				_show_message("The Route Is Open. Guide Wisp Out Of The Nook.",5)
		"guide":
			if session.recruit(target.id):
				# The first point is the recruitment contact, outside any blocking nook.
				follower_paths[target.id] = [player.position]
				_show_message(target.id+" Is Following. Lead Them To The Moonlit Window.",5)
		"collect":
			if session.collect(target.id):
				bedroom.pollen[target.id].visible = false
				_show_message("Moonlit Pollen Gathered",2)
	_update_hud()

func _update_followers(delta: float) -> void:
	for id in Session.MOTH_IDS:
		var moth: CharacterBody3D = bedroom.moths[id]
		var following := session.recruited.has(id)
		var safe := session.rescued.has(id)
		moth.get_child(1).animate(delta,following or safe)
		if following:
			var destination: Vector3 = player.position
			var path: Array = follower_paths.get(id,[])
			if path.is_empty() or Vector3(path.back()).distance_to(destination) > 0.4:
				if path.size() < 512:
					path.append(destination)
			# Retain the leader's actual traversed route around furniture and the nook.
			while path.size() > 1 and moth.position.distance_to(path[0]) < 0.38:
				path.pop_front()
			if not path.is_empty():
				destination = path[0]
			follower_paths[id] = path
			var distance := moth.position.distance_to(destination)
			# Near the haven, fly directly into the safe volume only along an open ray.
			if player.position.distance_to(Bedroom.SAFE_ZONE) < 1.8 and bedroom.clear_line(moth.position,Bedroom.SAFE_ZONE):
				destination = Bedroom.SAFE_ZONE+Vector3((Session.MOTH_IDS.find(id)-1)*0.45,0,0)
				distance = moth.position.distance_to(destination)
			if bedroom.clear_line(moth.position,destination):
				moth.velocity = (destination-moth.position).normalized()*minf(3.5,distance*2.0)
			else:
				# Stop at an obstructed breadcrumb. No closed-route teleport is permitted.
				moth.velocity = Vector3.ZERO
			moth.move_and_slide()
			if moth.velocity.length_squared()>0.01:
				moth.rotation.y = atan2(-moth.velocity.x,-moth.velocity.z)
			if moth.position.distance_to(Bedroom.SAFE_ZONE) < 1.35:
				if session.arrive(id):
					_show_message(id+" Reached The Haven",4)
		elif safe:
			moth.velocity = Vector3.ZERO
		if session.finished:
			_finish()
			return

func _finish() -> void:
	controls.won = true
	controls.clear_input()
	player.steer = Vector2.ZERO
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	_update_hud()

func _show_message(text: String, seconds: float) -> void:
	message = text
	message_time = seconds

func _update_hud() -> void:
	controls.detail = "%d / 3 Safe  ·  Pollen %d / 12" % [session.rescued.size(),session.pollen.size()]
	controls.objective = "Lead Followers To The Window" if not session.recruited.is_empty() else "Find The Lost Moths"
	controls.primary_text = "Takeoff" if player.mode == Moth.Mode.PERCHED else ("Land" if player.can_land() else "")
	controls.context_text = context_target().get("label","")
	controls.warning = clampf(exposure/2.5,0,1)
	if message_time > 0:
		controls.hint = message
	elif bedroom.in_draft(player.position):
		controls.hint = "The Draft Lifts You Toward The High Shelf"
	else:
		controls.hint = "Left: Move  ·  Right: Look  ·  Follow The Pollen To The Window"

func restart() -> void:
	controls.clear_input()
	paused = false
	controls.paused = false
	controls.won = false
	session.reset()
	follower_paths.clear()
	bedroom.queue_free()
	remove_child(bedroom)
	bedroom = Bedroom.new()
	add_child(bedroom)
	player.reset_at(Bedroom.START)
	player.yaw = -0.08
	player.pitch = -0.12
	player.input_blocked = false
	player.set_physics_process(true)
	set_physics_process(true)
	last_safe = Bedroom.START
	exposure = 0
	neutral_required = true
	_show_message("A New Night. Three Lost Moths Need Your Help.",6)
	_update_hud()
