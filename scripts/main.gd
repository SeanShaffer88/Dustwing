extends Node3D
## Composition root. Session rules, movement, world and input remain independent.
const Session = preload("res://scripts/game_session.gd")
const Bedroom = preload("res://scripts/bedroom.gd")
const Styles = preload("res://scripts/moth_styles.gd")
const Moth = preload("res://scripts/moth_controller.gd")
const Controls = preload("res://scripts/touch_controls.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const SoundBank = preload("res://scripts/sound_bank.gd")
const Haptics = preload("res://scripts/haptics.gd")
const Controller = preload("res://scripts/controller.gd")
var session := Session.new()
var save_store
var sound
var haptics
var controller
var joy_move := Vector2.ZERO
var exposure_warned := false
var bedroom: Node3D
var player: CharacterBody3D
var controls: Control
var paused := false
var choosing_first_moth := false
var exposure := 0.0
var message := "Scout The Bedroom. Bring Lost Moths To The Window."
var message_time := 9.0
var last_safe := Bedroom.START
var neutral_required := false
var follower_paths: Dictionary = {}
var reduced_motion := false
var completion_count := 0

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
	controls.keep_exploring_pressed.connect(keep_exploring)
	controls.reduced_motion_pressed.connect(toggle_reduced_motion)
	controls.sound_pressed.connect(toggle_sound)
	controls.haptics_pressed.connect(toggle_haptics)
	controls.look_changed.connect(_look)
	controls.choose_moth_pressed.connect(_open_moth_picker)
	controls.moth_selected.connect(_moth_picked)
	get_tree().root.focus_exited.connect(_focus_lost)
	sound = SoundBank.new()
	add_child(sound)
	haptics = Haptics.new()
	controller = Controller.new()
	if save_store == null:
		save_store = SaveStore.new()
	var data: Dictionary = save_store.load_game()
	_update_save_notice()
	_set_moth_style(data.get("moth_style",Styles.DEFAULT))
	if not data.is_empty():
		sound.set_enabled(data.audio_enabled)
		controls.sound_on = data.audio_enabled
		haptics.enabled = data.haptics_enabled
		controls.haptics_on = data.haptics_enabled
		if data.reduced_motion:
			_apply_reduced_motion(true)
		_restore_progress(data)
	elif save_store.status == SaveStore.State.MISSING:
		choosing_first_moth = true
		_set_paused(true,false)
		_open_moth_picker()
	_update_hud()

func _focus_lost() -> void:
	if not paused:
		toggle_pause()

func toggle_pause() -> void:
	if controls.choosing_moth:
		var first_choice := choosing_first_moth
		_finish_moth_picker()
		if first_choice:
			save_progress()
		return
	if session.phase == "Completion":
		return
	_set_paused(not paused)

func _set_paused(value: bool, save_on_pause := true) -> void:
	paused = value
	sound.play("click")
	if paused and save_on_pause:
		save_progress()
	controls.paused = paused
	controls.clear_input()
	player.clear_motion()
	player.input_blocked = paused
	neutral_required = true
	# Root remains alive to resume. World and character are explicitly stopped.
	player.set_physics_process(not paused)
	set_physics_process(not paused)
	controls.queue_redraw()

func _set_moth_style(key: Variant) -> void:
	var chosen := Styles.normalize(key)
	player.model.set_player_style(chosen)
	controls.moth_style = chosen

func _open_moth_picker() -> void:
	if paused and session.phase != "Completion":
		controls.moth_back_text = "Use Luna" if choosing_first_moth else "Back"
		controls.open_moth_picker()

func _finish_moth_picker() -> void:
	controls.close_moth_picker()
	if choosing_first_moth:
		choosing_first_moth = false
		_set_paused(false,false)

func _moth_picked(key: String) -> void:
	if not controls.choosing_moth or key not in Styles.IDS:
		return
	_set_moth_style(key)
	_finish_moth_picker()
	save_progress()

func _look(delta: Vector2) -> void:
	if not paused and session.phase != "Completion":
		player.look(delta)

func _keyboard_axis() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))

func _poll_controller(delta: float) -> void:
	joy_move = Vector2.ZERO
	if paused or session.phase == "Completion":
		return
	joy_move = controller.move_axis()
	var joy_look: Vector2 = controller.look_axis()
	if not joy_look.is_zero_approx():
		player.look(joy_look*480.0*delta)

func _input(event: InputEvent) -> void:
	# Buttons use events, not polling. Pause stops physics polling,
	# but events still arrive, so Start can resume the game.
	if event is InputEventJoypadButton and event.pressed:
		if controls.choosing_moth:
			match event.button_index:
				JOY_BUTTON_DPAD_LEFT:
					controls.step_moth_focus(-1)
				JOY_BUTTON_DPAD_RIGHT:
					controls.step_moth_focus(1)
				JOY_BUTTON_A:
					controls.pick_focused_moth()
				JOY_BUTTON_B, JOY_BUTTON_START:
					toggle_pause()
			return
		if paused and event.button_index == JOY_BUTTON_Y:
			_open_moth_picker()
			return
		match event.button_index:
			JOY_BUTTON_A:
				press_controller_button("primary")
			JOY_BUTTON_X, JOY_BUTTON_B:
				press_controller_button("context")
			JOY_BUTTON_START:
				press_controller_button("pause")

func press_controller_button(button: String) -> void:
	match button:
		"primary":
			_primary()
		"context":
			_context()
		"pause":
			toggle_pause()

func _physics_process(delta: float) -> void:
	_poll_controller(delta)
	if paused or session.phase == "Completion":
		return
	var keyboard := _keyboard_axis()
	if neutral_required:
		if not Input.is_physical_key_pressed(KEY_W) and not Input.is_physical_key_pressed(KEY_A) and not Input.is_physical_key_pressed(KEY_S) and not Input.is_physical_key_pressed(KEY_D) and not Input.is_physical_key_pressed(KEY_SPACE) and not Input.is_physical_key_pressed(KEY_E) and controller.is_neutral():
			neutral_required = false
		keyboard = Vector2.ZERO
		joy_move = Vector2.ZERO
	player.steer = (controls.move+keyboard+joy_move).limit_length(1.0)
	player.draft_velocity = bedroom.draft_velocity_at(player.position) if player.mode == Moth.Mode.FLYING else Vector3.ZERO
	bedroom.advance(delta)
	_update_followers(delta)
	if bedroom.light_exposure(player.position):
		exposure += delta
	else:
		exposure = maxf(0,exposure-delta*1.5)
	if exposure > 1.2 and not exposure_warned:
		exposure_warned = true
		sound.play("warning")
		haptics.warning()
	if exposure == 0:
		exposure_warned = false
	if exposure >= 2.5:
		_checkpoint_return()
	if player.position.y < -0.5 or absf(player.position.x) > 18.5 or absf(player.position.z) > 12:
		_checkpoint_return()
	message_time = maxf(0,message_time-delta)
	_update_hud()

func _checkpoint_return() -> void:
	player.reset_at(last_safe)
	controls.clear_input()
	sound.play("checkpoint")
	exposure = 0
	exposure_warned = false
	neutral_required = true
	_show_message("Back In Cover. Rescued Moths Are Still Safe.",5)
	# Followers stay where they are; no teleport bypasses a closed route.

func _primary() -> void:
	if paused or session.phase == "Completion" or neutral_required:
		return
	if player.takeoff_or_land():
		_show_message("Look Up And Steer Forward To Climb. Release To Hover." if player.mode == Moth.Mode.FLYING else "Perched. Scout A Route Before Taking Off.",4)
		if player.mode == Moth.Mode.FLYING:
			sound.play("takeoff")
			haptics.tap()
		else:
			sound.play("land")
			haptics.land()
			last_safe = player.position

func context_target() -> Dictionary:
	if paused or session.phase == "Completion":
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
	var prop: Dictionary = bedroom.interaction_target(player.position)
	if not prop.is_empty():
		return prop
	for id in Session.MOTH_IDS:
		var moth: CharacterBody3D = bedroom.moths[id]
		if session.rescued.has(id) and not session.encounters.has(id) and player.position.distance_to(moth.position)<1.5 and bedroom.clear_line(player.position,moth.position):
			return {"kind":"listen","label":"Listen","id":id}
	var pollen_distance := 1.05
	var pollen_id := -1
	for i in bedroom.pollen.size():
		if session.pollen.has(i) or not bedroom.pollen_available(i):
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
	if neutral_required or paused or session.phase == "Completion":
		return
	# Always re-query at activation; a stale visible button grants no authority.
	var target := context_target()
	match target.get("kind",""):
		"pencil","tie","fan":
			if bedroom.activate_interaction(target.kind,player.position):
				var text: String = {"pencil":"The Pencil Makes A Bridge To The Bed.","tie":"The Curtain Opens A Quiet Pollen Pocket.","fan":"The Fan Now Blows Toward The Window." if bedroom.fan_redirected else "The Fan Lifts You Toward The Shelf."}[target.kind]
				_show_message(text,5)
				sound.play("prop")
				haptics.tap()
				save_progress()
			else:
				_show_message("Give The Object Some Room, Then Try Again.",4)
		"push":
			if bedroom.open_spool():
				session.spool_open = true
				_show_message("The Route Is Open. Guide Wisp Out Of The Nook.",5)
				sound.play("push")
				haptics.success()
				save_progress()
		"guide":
			if session.recruit(target.id):
				# The first point is the recruitment contact, outside any blocking nook.
				follower_paths[target.id] = [player.position]
				_show_message(target.id+" Is Following. Lead Them To The Moonlit Window.",5)
				sound.play("guide")
				haptics.tap()
				save_progress()
		"collect":
			if session.collect(target.id):
				bedroom.pollen[target.id].visible = false
				_show_message("Moonlit Pollen Gathered",2)
				sound.play("collect")
				haptics.tap()
				save_progress()
		"listen":
			if session.listen(target.id):
				var line: String = {"Lumen":"Lumen: The Lampshade Looks Like A Tiny Mountain.","Thimble":"Thimble: I Found A Quiet Perch Above The Picture.","Wisp":"Wisp: Thank You. I Can See The Moon Again."}[target.id]
				_show_message(line,6)
				sound.play("listen")
				save_progress()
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
					sound.play("rescue")
					haptics.success()
					save_progress()
		elif safe:
			moth.velocity = Vector3.ZERO
		if session.phase == "Completion" and not controls.won:
			_finish()
			return

func _finish() -> void:
	completion_count += 1
	sound.play("complete")
	haptics.success()
	save_progress()
	controls.won = true
	controls.clear_input()
	player.clear_motion()
	player.set_physics_process(false)
	_update_hud()

func keep_exploring() -> void:
	if paused or not session.keep_exploring():
		return
	controls.won = false
	controls.clear_input()
	player.clear_motion()
	player.input_blocked = false
	player.set_physics_process(true)
	neutral_required = true
	_show_message("Everyone Is Safe. Explore Perches And Gather The Remaining Pollen.",7)
	save_progress()
	_update_hud()

func toggle_reduced_motion() -> void:
	_apply_reduced_motion(not reduced_motion)
	sound.play("click")
	save_progress()

func _apply_reduced_motion(value: bool) -> void:
	reduced_motion = value
	controls.reduced_motion = reduced_motion
	controls.clear_input()
	player.set_reduced_motion(reduced_motion)
	bedroom.reduced_motion = reduced_motion
	for moth in bedroom.moths.values():
		moth.get_child(1).set_reduced_motion(reduced_motion)
	controls.queue_redraw()

func toggle_sound() -> void:
	sound.set_enabled(not sound.enabled)
	controls.sound_on = sound.enabled
	sound.play("click")
	save_progress()
	controls.queue_redraw()

func toggle_haptics() -> void:
	haptics.enabled = not haptics.enabled
	controls.haptics_on = haptics.enabled
	haptics.tap()
	save_progress()
	controls.queue_redraw()

func _save_data() -> Dictionary:
	return {
		"reduced_motion": reduced_motion,
		"audio_enabled": sound.enabled,
		"haptics_enabled": haptics.enabled,
		"moth_style": controls.moth_style,
		"rescued": session.rescued.keys(),
		"recruited": session.recruited.keys(),
		"encounters": session.encounters.keys(),
		"pollen": session.pollen.keys(),
		"spool_open": session.spool_open,
		"pencil_open": bedroom.pencil_open,
		"tie_released": bedroom.tie_released,
		"fan_redirected": bedroom.fan_redirected,
		"finished": session.finished,
		"phase": "FreeExplore" if session.phase == "Completion" else session.phase,
	}

func save_progress() -> void:
	if save_store != null:
		save_store.save_game(_save_data())
		_update_save_notice()

func _update_save_notice() -> void:
	match save_store.status:
		SaveStore.State.UNREADABLE:
			controls.save_notice = "Cannot read your save. Progress is not saved."
		SaveStore.State.UNSUPPORTED:
			controls.save_notice = "This save needs a different game version. Progress is not saved."
		SaveStore.State.WRITE_FAILED:
			controls.save_notice = "Cannot save your progress. The game will try again."
		_:
			controls.save_notice = ""

func _restore_progress(data: Dictionary) -> void:
	for id in data.rescued:
		if id in Session.MOTH_IDS:
			session.rescued[id] = true
	for id in data.recruited:
		if id in Session.MOTH_IDS and not session.rescued.has(id):
			session.recruited[id] = true
			follower_paths[id] = [player.position]
	for id in data.encounters:
		if id in Session.MOTH_IDS:
			session.encounters[id] = true
	if data.spool_open:
		session.spool_open = true
		bedroom.open_spool()
	if data.pencil_open:
		bedroom.apply_pencil_open()
	if data.tie_released:
		bedroom.apply_tie_released()
	if data.fan_redirected:
		bedroom.apply_fan_redirected(true)
	# Pollen hides last. The tie reveal must not unhide a gathered mote.
	for raw_id in data.pollen:
		var id := int(raw_id)
		if session.collect(id):
			bedroom.pollen[id].visible = false
	session.finished = session.rescued.size() == Session.MOTH_IDS.size()
	session.phase = "FreeExplore" if session.finished else "Rescue"
	for id in session.rescued:
		var moth: CharacterBody3D = bedroom.moths[id]
		moth.position = Bedroom.SAFE_ZONE+Vector3((Session.MOTH_IDS.find(id)-1)*0.45,0,0)

func _show_message(text: String, seconds: float) -> void:
	message = text
	message_time = seconds

func _update_hud() -> void:
	controls.detail = "%d / 3 Safe  ·  Pollen %d / %d" % [session.rescued.size(),session.pollen.size(),bedroom.pollen.size()]
	controls.objective = "All Moths Safe — Keep Exploring" if session.phase == "FreeExplore" else ("Lead Followers To The Window" if not session.recruited.is_empty() else "Find The Lost Moths")
	controls.primary_text = "Takeoff" if player.mode == Moth.Mode.PERCHED else ("Land" if player.can_land() else "")
	controls.context_text = context_target().get("label","")
	controls.warning = clampf(exposure/2.5,0,1)
	if message_time > 0:
		controls.hint = message
	elif bedroom.room_name_at(player.position) == "Nursery":
		controls.hint = "The Nursery — A Quiet Room. The Doorway Leads Back To The Bedroom"
	elif bedroom.in_draft(player.position):
		controls.hint = "The Draft Blows Toward The Window" if bedroom.fan_redirected else "The Draft Lifts You Toward The High Shelf"
	elif player.mode == Moth.Mode.PERCHED and not bedroom.perch_name_at(player.position).is_empty():
		controls.hint = bedroom.perch_name_at(player.position)+": A Quiet Place To Scout"
	else:
		controls.hint = "Left: Move  ·  Right: Look  ·  Follow The Pollen To The Window"

func restart() -> void:
	choosing_first_moth = false
	controls.close_moth_picker()
	paused = false
	controls.paused = false
	controls.won = false
	session.reset()
	follower_paths.clear()
	bedroom.queue_free()
	remove_child(bedroom)
	bedroom = Bedroom.new()
	add_child(bedroom)
	bedroom.reduced_motion = reduced_motion
	for moth in bedroom.moths.values():
		moth.get_child(1).set_reduced_motion(reduced_motion)
	player.reset_at(Bedroom.START)
	player.yaw = -0.08
	player.pitch = -0.12
	player.input_blocked = false
	player.set_physics_process(true)
	set_physics_process(true)
	last_safe = Bedroom.START
	exposure = 0
	completion_count = 0
	neutral_required = true
	_show_message("A New Night. Three Lost Moths Need Your Help.",6)
	save_progress()
	_update_hud()
