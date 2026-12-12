extends SceneTree
## Integration tests use the real world, physics and Input.parse_input_event.
const Game = preload("res://scripts/main.gd")
const Session = preload("res://scripts/game_session.gd")
const Bedroom = preload("res://scripts/bedroom.gd")
const Styles = preload("res://scripts/moth_styles.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const Controller = preload("res://scripts/controller.gd")
var game: Node3D
var passed := 0
var failed := 0
var route_trace: Array = []
var test_save_paths: Array[String] = []
var test_save_id := "%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]

func _initialize() -> void:
	# Synthetic engine input drives the owned test window. Keep native keyboard
	# and focus changes from interfering with the route while the user works.
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.mouse_passthrough = true
	call_deferred("_run")
	create_timer(150.0,true,false,true).timeout.connect(func():
		print("DUSTWING_TEST_RESULT passed=%d failed=%d watchdog=true" % [passed,failed+1])
		quit(1))

func check(condition: bool, name: String) -> void:
	if condition:
		passed += 1
		print("PASS "+name)
	else:
		failed += 1
		print("FAIL "+name)

func touch(index: int, point: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func drag(index: int, point: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	event.relative = relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(point: Vector2, index := 3) -> void:
	touch(index,point,true)
	touch(index,point,false)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	root.size = Vector2i(1600,720)
	# Start through the real scene with an isolated newer save.
	var future := "[meta]\nschema = 99\n\n[other]\nkeep = true\n"
	var future_store := SaveStore.new(_save_path("future"))
	_save_fixture(future_store.path,future)
	game = Game.new()
	game.save_store = future_store
	root.add_child(game)
	_newer_save_checks(future_store,future.to_utf8_buffer())
	game.save_store = SaveStore.new(_save_path("route"))
	game.restart()
	await frames(5)
	if game.paused:
		game.toggle_pause()
	if game.reduced_motion:
		game.toggle_reduced_motion()
	await frames(4)
	var state := Session.new()
	check(not state.recruit("Wisp"),"closed route rejects Wisp recruitment")
	check(not state.recruit("Unknown"),"unknown rescue ID rejected")
	check(state.recruit("Lumen") and not state.recruit("Lumen"),"unique recruitment")
	check(state.rescued.is_empty(),"recruitment does not rescue")
	check(state.arrive("Lumen") and not state.arrive("Lumen"),"arrival counted once")
	check(state.collect(0) and not state.collect(0),"pollen counted once")
	state.reset()
	check(state.rescued.is_empty() and state.pollen.is_empty() and not state.spool_open,"session reset")
	check(game.bedroom.moths.size()==3 and game.bedroom.pollen.size()==15,"three distinct moths and fifteen pollen")
	check(not state.collect(15) and not state.listen("Unknown"),"optional IDs are bounded")
	check(not state.keep_exploring(),"free exploration requires completed rescue outcome")
	check(game.player.mode==0,"spawn perched on bedside table")
	check(game.bedroom.clear_line(Vector3(-8,8,5),Vector3(-13,12,12)),"bedroom flight extends beyond the old walls and ceiling")
	check(not game.bedroom.clear_line(Vector3(-13,12,12),Vector3(-16,12,12)),"expanded bedroom west wall is solid")
	check(not game.bedroom.clear_line(Vector3(-13,12,12),Vector3(-13,12,16)),"expanded bedroom rear wall is solid")
	check(not game.bedroom.clear_line(Vector3(-13,12,12),Vector3(-13,15,12)),"expanded bedroom ceiling is solid")
	check(not game.bedroom.clear_line(Vector3(-13,1,12),Vector3(-13,-1,12)),"expanded bedroom floor is solid")
	check(game.bedroom.get_node("HallDoor").position.y > Bedroom.START.y,"human door towers above the starting perch")
	check(not game.bedroom.clear_line(Vector3(-6,3.3,4.2),Vector3(-6,3.3,2)),"closed spool blocks physical route")
	# Real dispatch: independent fingers steer, orbit and activate Takeoff together.
	var origin := Vector2(160,580)
	touch(0,origin,true)
	drag(0,origin+Vector2(0,-78),Vector2(0,-78))
	check(game.controls.move.y < -0.95,"floating joystick dispatch")
	touch(1,Vector2(900,380),true)
	var yaw_before: float = game.player.yaw
	drag(1,Vector2(960,380),Vector2(60,0))
	check(game.player.yaw < yaw_before,"simultaneous camera gesture dispatch")
	tap(game.controls.primary_center,2)
	check(game.player.mode==1,"Takeoff dispatch while joystick and camera held")
	check(game.controls.move_finger==0 and game.controls.look_finger==1,"action does not steal gesture owners")
	touch(7,Vector2(10,10),false)
	check(game.controls.move_finger==0,"unrelated release preserves joystick")
	touch(0,origin,false,true)
	check(game.controls.move==Vector2.ZERO and game.controls.move_finger==-1,"cancellation retires steering")
	touch(1,Vector2(960,380),false)
	check(game.controls.look_finger==-1,"camera release retires camera")
	touch(0,origin,true)
	drag(0,origin+Vector2(50,0),Vector2(50,0))
	drag(0,origin,Vector2(-50,0))
	check(game.controls.move==Vector2.ZERO,"joystick deadzone clears direction")
	game.toggle_pause()
	var pause_point: Vector3 = game.player.position
	await frames(10)
	check(game.player.position==pause_point and game.controls.move_finger==-1,"pause freezes simulation and retires contacts")
	game.toggle_pause()
	await frames(2)
	check(not game.paused and game.controls.move==Vector2.ZERO,"resume neutral")
	# Isolated boundary fixtures may reposition the actor. The route below does not.
	game.player.position = Vector3(-7.5,3.3,3.9)
	check(game.context_target().get("kind","")!="push","Push rejected from displacement side")
	game.player.position = Vector3(-4,8,0)
	check(not game.player.can_land(),"Land absent without support")
	game.player.position = Vector3(-3.2,3.3,4.2)
	check(game.context_target().get("kind","")=="guide","nearby moth exposes Guide")
	game.player.position = Vector3(0,8,0)
	game._context()
	check(game.session.recruited.is_empty(),"stale context revalidated at activation")
	game.player.position = game.bedroom.pollen[8].position
	game._update_hud()
	check(game.context_target().get("kind","")=="collect","pollen exposes Collect in range")
	tap(game.controls.context_center)
	check(game.session.pollen.has(8) and not game.bedroom.pollen[8].visible,"contextual Collect gathers unique pollen")
	game.player.position = Vector3(-4.5,3.55,5.6)
	game.player.velocity = Vector3.ZERO
	check(game.player.can_land(),"Land validates nearby support")
	game.player.takeoff_or_land()
	await frames(35)
	check(game.player.mode==0 and game.player.is_on_floor(),"Land settles on support without passing through table")
	touch(0,origin,true)
	drag(0,origin+Vector2(30,0),Vector2(30,0))
	game.controls._layout()
	check(game.controls.move_finger==-1 and game.controls.move==Vector2.ZERO,"layout change retires gesture ownership")
	touch(0,origin,true)
	game._focus_lost()
	check(game.paused and game.controls.move_finger==-1,"focus loss pauses and retires gestures")
	game.toggle_pause()
	await frames(2)
	# Isolated under-roof fixture: legal leader centers must remain legal breadcrumbs.
	game.bedroom.open_spool()
	game.session.spool_open = true
	await frames(2)
	game.player.position = Vector3(-6,4.07,2.8)
	game.player.velocity = Vector3.ZERO
	game.player.mode = 1
	game._context()
	check(game.session.recruited.has("Wisp"),"under-roof fixture recruits Wisp")
	check(game.follower_paths.Wisp[0]==game.player.position,"recruitment breadcrumb uses collision-safe center")
	check(await fly_to(Vector3(-6,4.03,4.2)),"navigated beneath nook roof then out")
	await frames(100)
	check(game.bedroom.moths.Wisp.position.z > 3.2,"Wisp follows legal path beneath overhang")
	game.player.position = Vector3(-4,Bedroom.CEILING_HEIGHT - 0.16,0)
	game.player.velocity = Vector3.ZERO
	game.player.pitch = 0
	await frames(3)
	check(game.player.camera.global_position.y < Bedroom.CEILING_HEIGHT,"camera remains inside room near ceiling")
	check(game.bedroom.clear_line(game.player.position,game.player.camera.global_position),"camera obstruction ray begins at collision-safe center")
	game.player.position = Vector3(Bedroom.LEFT_WALL_X + 0.16,4,0)
	game.player.clear_motion()
	game.player.yaw = -PI/2
	game.player.pitch = 0
	await frames(3)
	check(not game.player.model.visible,"local moth mesh hides when wall pinches camera")
	game.toggle_pause()
	await frames(3)
	check(not game.player.model.visible,"pause preserves near-camera visibility state")
	game.toggle_pause()
	game.player.set_reduced_motion(true)
	await frames(3)
	check(not game.player.model.visible,"Reduced Motion does not bypass near-camera hiding")
	game.player.position = Vector3(Bedroom.LEFT_WALL_X + 0.9,4,0)
	game.player.clear_motion()
	await frames(3)
	check(not game.player.model.visible,"camera hide hysteresis retains hidden state in threshold band")
	game.player.position = Vector3(Bedroom.LEFT_WALL_X + 1.2,4,0)
	game.player.clear_motion()
	await frames(3)
	check(game.player.model.visible,"camera restores player beyond show threshold")
	game.player.position = Vector3(Bedroom.LEFT_WALL_X + 0.9,4,0)
	game.player.clear_motion()
	await frames(3)
	check(game.player.model.visible,"camera hide hysteresis retains visible state in threshold band")
	game.player.position = Vector3(-4,4,0)
	game.player.clear_motion()
	await frames(3)
	check(game.player.model.visible,"local moth mesh returns in open camera space")
	game.player.set_reduced_motion(false)
	# Restart establishes the real route starting point. No teleport follows.
	game.restart()
	await frames(4)
	check(game.player.position.distance_to(Bedroom.START)<0.2,"restart restores bedroom spawn")
	tap(game.controls.primary_center)
	await frames(12)
	check(await fly_to(Vector3(-3.3,3.6,4.4)),"navigated to Lumen using dispatched touch")
	tap(game.controls.context_center)
	check(game.session.recruited.has("Lumen"),"Guide recruits Lumen via contextual input")
	check(await fly_to(Vector3(-6,3.5,4.5)),"navigated to spool front")
	check(game.context_target().get("kind","")=="push","front approach exposes Push")
	tap(game.controls.context_center)
	check(game.session.spool_open,"contextual Push opens route")
	await frames(3)
	check(game.bedroom.clear_line(Vector3(-6,3.3,4.2),Vector3(-6,3.3,2)),"spool route physically clear after Push")
	check(await fly_to(Vector3(-6,3.3,3.2)),"navigated to nook doorway")
	print("WISP_CONTEXT %s player=%s" % [game.context_target(),game.player.position])
	tap(game.controls.context_center)
	check(game.session.recruited.has("Wisp"),"Guide recruits Wisp through open doorway")
	check(await fly_to(Vector3(-6,3.35,4.6)),"navigated out from nook")
	await frames(100)
	check(game.bedroom.moths.Wisp.position.z > 3.2,"Wisp physically exits nook before climbing")
	check(await fly_to(Vector3(-4.5,4.8,4.6)),"navigated above storage nook")
	check(await fly_to(Vector3(-4.5,4.8,1.0)),"navigated to fan approach")
	check(await fly_to(Vector3(-5,4.2,-0.1)),"navigated into draft")
	touch(10,Vector2(170,580),false)
	var draft_start: float = game.player.position.y
	await frames(65)
	check(game.player.position.y > draft_start+1.0,"neutral flight rises in fan draft")
	check(await fly_to(Vector3(-5.2,6.8,-2.85)),"navigated from draft to high shelf")
	check(game.context_target().get("id","")=="Thimble","Thimble Guide available at shelf")
	tap(game.controls.context_center)
	check(game.session.recruited.has("Thimble"),"Guide recruits Thimble")
	await capture("dustwing-0.2-flight.png")
	check(await fly_to(Vector3(-2.5,6.9,-3.1)),"navigated around shelf book obstruction")
	check(await fly_to(Vector3(-1.8,6.0,-5.6)),"navigated toward window")
	check(await fly_to(Vector3(0,4.2,-8.2)),"navigated into moonlit haven")
	for i in range(1200):
		if game.session.finished:
			break
		await physics_frame
	check(game.session.rescued.size()==3,"all three followers physically reached safe zone")
	check(game.session.finished and game.controls.won,"three unique rescues show completion")
	await capture("dustwing-0.2-rescued.png")
	await upgrade_checks()
	game._checkpoint_return()
	check(game.session.rescued.size()==3,"checkpoint return preserves completed rescues")
	print("ROUTE_END player=%s followers=%s" % [game.player.position,game.session.rescued.keys()])
	game.restart()
	await frames(3)
	check(not game.session.finished and game.session.rescued.is_empty() and not game.session.spool_open,"Replay resets rescue and puzzle state")
	check(game.follower_paths.is_empty(),"Replay clears follower paths")
	check(not game.bedroom.pencil_open and not game.bedroom.tie_released and not game.bedroom.fan_redirected and game.session.encounters.is_empty() and game.session.phase=="Rescue","restart restores all optional puzzle state")
	check(game.reduced_motion and game.player.reduced_motion and game.bedroom.reduced_motion,"restart retains Reduced Motion preference")
	# Collision and frame-rate contracts use real physics at each requested tick rate.
	for hz in [30,60,120]:
		Engine.physics_ticks_per_second = hz
		game.player.reset_at(Vector3(Bedroom.LEFT_WALL_X + 0.4,1,7.8))
		game.player.mode = 1
		game.player.yaw = PI/2.0
		game.player.pitch = 0
		game.neutral_required = false
		touch(10,Vector2(170,580),true)
		drag(10,Vector2(170,502),Vector2(0,-78))
		await frames(hz)
		check(game.player.position.x > Bedroom.LEFT_WALL_X and game.player.position.x < Bedroom.LEFT_WALL_X + 0.5,"wall collision bounds at %d Hz" % hz)
		touch(10,Vector2(170,580),false)
	Engine.physics_ticks_per_second = 60
	await flight_checks()
	await feature_checks()
	game.controls.clear_input()
	game.queue_free()
	await process_frame
	await process_frame
	await moth_selection_checks()
	for path in test_save_paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("DUSTWING_TEST_RESULT passed=%d failed=%d" % [passed,failed])
	quit(0 if failed==0 else 1)

func moth_selection_checks() -> void:
	var store := SaveStore.new(_save_path("moth-picker"))
	game = Game.new()
	game.save_store = store
	root.add_child(game)
	await frames(4)
	check(game.paused and game.controls.choosing_moth,"fresh game offers the moth picker before flight")
	check(not FileAccess.file_exists(store.path),"opening the picker does not create a save")
	check(Styles.IDS.size()==3,"exactly three moth choices")
	var previous_index := 0
	for key: String in Styles.IDS:
		var candidate: Dictionary = Styles.FORMS[key]
		check(not Geometry2D.triangulate_polygon(PackedVector2Array(candidate.wing)).is_empty(),"valid wing outline "+key)
		check(not Geometry2D.triangulate_polygon(PackedVector2Array(candidate.mark)).is_empty(),"valid wing accent "+key)
		if previous_index > 0:
			check(candidate.wing != Styles.FORMS[Styles.IDS[previous_index-1]].wing,"distinct silhouette "+key)
		previous_index += 1
	var maple_card: Rect2 = game.controls.moth_cards[1]
	var hawk_card: Rect2 = game.controls.moth_cards[2]
	touch(20,maple_card.get_center(),true)
	touch(20,hawk_card.get_center(),false)
	check(game.paused and not FileAccess.file_exists(store.path),"release on a different card does not choose")
	tap(maple_card.get_center())
	await frames(3)
	check(not game.paused and not game.controls.choosing_moth,"first pick starts play")
	check(game.player.model.player_style=="rosy_maple" and game.player.model.wings.size()==2,"Maple installs the in-world wing model")
	check(store.load_game().get("moth_style")=="rosy_maple","Maple choice persists")
	var shape: CollisionShape3D = game.player.get_child(0)
	var radius: float = shape.shape.radius
	var point: Vector3 = game.player.position
	game.toggle_pause()
	tap(game.controls.moth_menu_button.get_center())
	check(game.controls.choosing_moth,"pause button opens existing choice")
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_3
	Input.parse_input_event(key)
	await frames(2)
	check(game.paused and not game.controls.choosing_moth and game.player.model.player_style=="hawk_moth","keyboard chooses Hawk and returns to pause")
	check(game.player.position.is_equal_approx(point) and is_equal_approx(shape.shape.radius,radius),"moth choice preserves the player position and collision")
	check(store.load_game().get("moth_style")=="hawk_moth","Hawk choice persists")
	game.restart()
	check(game.player.model.player_style=="hawk_moth","restart keeps the selected moth")
	game.queue_free()
	await process_frame
	await process_frame

	game = Game.new()
	game.save_store = SaveStore.new(store.path)
	root.add_child(game)
	await frames(4)
	check(not game.controls.choosing_moth and game.player.model.player_style=="hawk_moth","relaunch restores the selected moth")
	game.toggle_pause()
	tap(game.controls.moth_menu_button.get_center())
	tap(game.controls.moth_cards[0].get_center())
	check(game.player.model.player_style=="luna" and game.player.model.wings.size()==2,"Luna installs the in-world wing model")
	check(store.load_game().get("moth_style")=="luna","Luna choice persists")
	game.queue_free()
	await process_frame
	await process_frame

	var legacy := SaveStore.new(_save_path("before-moth-choices"))
	_save_fixture(legacy.path,"[meta]\nschema = 1\n")
	check(legacy.load_game().get("moth_style")=="luna" and legacy.status==SaveStore.State.READY,"existing save without a moth defaults to Luna")
	_save_fixture(legacy.path,'[meta]\nschema = 1\n[settings]\nmoth_style = "unavailable"\n')
	check(legacy.load_game().get("moth_style")=="luna" and legacy.status==SaveStore.State.READY,"unknown cosmetic does not lock out an otherwise valid save")

func upgrade_checks() -> void:
	var count: int = game.completion_count
	var frozen_time: float = game.bedroom.time
	await frames(12)
	check(game.bedroom.time==frozen_time,"completion freezes household animation")
	touch(7,Vector2(200,500),true)
	tap(game.controls.continue_center)
	check(game.session.phase=="FreeExplore" and game.session.finished and game.session.rescued.size()==3,"Keep Exploring preserves three-rescue outcome")
	check(game.controls.move_finger==-1 and game.controls.button_fingers.is_empty(),"Keep Exploring retires held contacts")
	await frames(3)
	check(game.bedroom.time>frozen_time and not game.controls.won,"free exploration resumes household simulation")
	check(not game.session.keep_exploring() and game.completion_count==count,"completion transition occurs once")
	check(not game.bedroom.pollen[14].visible and not game.bedroom.pollen_available(14),"curtain pollen starts hidden and unavailable")
	check(not game.bedroom.activate_interaction("tie",Vector3.ZERO),"optional action revalidates range")
	# Optional prop fixtures remain separate from the preceding no-teleport rescue route.
	game.player.reset_at(Vector3(-2.3,3.13,6.15))
	await frames(3)
	check(game.context_target().get("kind","")=="pencil","safe pencil anchor exposes contextual action")
	game.toggle_pause()
	var pencil_position: Vector3 = game.bedroom.pencil.position
	game._context()
	check(not game.bedroom.pencil_open and game.bedroom.pencil.position==pencil_position,"paused action cannot move pencil")
	tap(game.controls.motion_center)
	check(game.reduced_motion and game.player.reduced_motion,"Reduced Motion toggles through touch menu")
	game.toggle_pause()
	await frames(3)
	# Temporary opaque fixture verifies LOS, then retires before normal play.
	var anchor: Vector3 = Bedroom.PENCIL_ANCHOR
	var old_point: Vector3 = game.player.position
	game.player.position = anchor+Vector3(0,0,0.9)
	var blocker: Node3D = game.bedroom.box("TestOccluder",anchor+Vector3(0,0,0.45),Vector3(0.7,0.7,0.12),"000000")
	await frames(2)
	check(game.bedroom.interaction_target(game.player.position).get("kind","")!="pencil","pencil context rejects occluded anchor")
	blocker.queue_free()
	await frames(2)
	game.player.position = old_point
	# Both actor layers are included in conservative swept/destination checks.
	var lumen: CharacterBody3D = game.bedroom.moths.Lumen
	var lumen_position: Vector3 = lumen.position
	lumen.position = Bedroom.PENCIL_END
	await frames(2)
	check(not game.bedroom.activate_interaction("pencil",anchor),"pencil sweep rejects occupied follower destination")
	lumen.position = lumen_position
	game.player.position = Bedroom.PENCIL_END
	await frames(2)
	check(not game.bedroom.activate_interaction("pencil",anchor),"pencil sweep rejects occupied player destination")
	game.player.position = old_point
	await frames(2)
	game._update_hud()
	tap(game.controls.context_center)
	check(game.bedroom.pencil_open,"Roll Pencil places fixed shortcut")
	check(not game.bedroom.activate_interaction("pencil",anchor),"pencil action applies once")
	# Walk the real sloped collider from the table edge onto the bed.
	game.player.reset_at(Vector3(-2.35,3.14,4))
	game.player.yaw = -PI/2
	game.player.pitch = 0
	game.neutral_required = false
	await frames(3)
	touch(10,Vector2(170,580),true)
	drag(10,Vector2(170,502),Vector2(0,-78))
	var stayed_perched := true
	for i in range(185):
		await physics_frame
		stayed_perched = stayed_perched and game.player.mode==0
	touch(10,Vector2(170,580),false)
	check(game.player.position.x > 1.3 and stayed_perched,"physically walked pencil bridge from table to bed")
	await capture("dustwing-0.2-bridge.png")
	# The original upward fan is retained until explicitly redirected.
	check(game.bedroom.draft_velocity_at(Vector3(-5,4,0)).is_equal_approx(Vector3.UP*2.2),"default fan preserves upward rescue route")
	game.player.reset_at(Vector3(-5,3.1,0.8))
	game.player.mode = 1
	await frames(3)
	game._update_hud()
	tap(game.controls.context_center)
	check(game.bedroom.fan_redirected,"Redirect Fan contextual touch")
	var before: Vector3 = game.bedroom.draft_direction
	game.toggle_pause()
	await frames(15)
	check(game.bedroom.draft_direction==before,"pause freezes fan direction blend")
	game.toggle_pause()
	await frames(35)
	var wind: Vector3 = game.bedroom.draft_velocity_at(Vector3(-5,4,0))
	check(wind.is_finite() and absf(wind.length()-2.2)<0.01 and wind.z < -1.0 and wind.y>0,"redirected draft is finite bounded and windowward")
	game.player.reset_at(Vector3(-5,4.0,0))
	game.player.mode = 1
	await frames(20)
	check(game.player.position.z < -0.1 and game.player.position.y>4.1,"redirected fan changes actual neutral flight trajectory")
	game.player.position = Bedroom.FAN_ANCHOR
	game.player.clear_motion()
	check(game.bedroom.activate_interaction("fan",game.player.position),"fan can restore upward mode")
	await frames(35)
	check(not game.bedroom.fan_redirected and game.bedroom.draft_direction.is_equal_approx(Vector3.UP),"restored fan converges to upward direction")
	game.player.position = Bedroom.FAN_ANCHOR
	game.player.clear_motion()
	check(game.bedroom.activate_interaction("fan",game.player.position),"fan redirect remains explicitly repeatable")
	# Actual touch flight and collision-resolved landing on all new perches.
	game.player.reset_at(Vector3(-5,4.5,3.5))
	game.player.mode = 1
	for name in ["Lampshade","Picture Frame","Curtain Ledge"]:
		var perch: Vector3 = game.bedroom.perch_points[name]
		var approach: Vector3 = perch+Vector3(0,1.2,0)
		if name=="Picture Frame":
			check(await fly_to(Vector3(0,7.4,3.5)),"flew across room above bed")
			check(await fly_to(Vector3(7.5,7.4,3.5)),"flew toward picture-frame perch")
		elif name=="Curtain Ledge":
			check(await fly_to(Vector3(7.8,7.4,-3.5)),"flew around wardrobe toward curtain")
			check(await fly_to(Vector3(3.9,7.4,-6.5)),"flew toward window curtain perch")
		check(await fly_to(approach),"flew above "+name+" perch")
		check(await fly_to(perch+Vector3.UP*0.54),"descended within landing range at "+name)
		await frames(30)
		game._update_hud()
		check(game.player.can_land(),name+" exposes valid landing support")
		tap(game.controls.primary_center)
		await frames(35)
		check(game.player.mode==0 and game.player.is_on_floor() and game.bedroom.perch_name_at(game.player.position)==name,"physically landed on "+name+" perch")
		if name!="Curtain Ledge":
			tap(game.controls.primary_center)
			await frames(10)
	# Hidden pocket opens only through the revalidated tie action.
	game.player.position = game.bedroom.pollen[14].position
	check(game.context_target().get("kind","")!="collect","hidden curtain pollen cannot expose Collect")
	game.player.position = game.bedroom.curtain_panel.position
	await frames(2)
	check(not game.bedroom.activate_interaction("tie",Bedroom.TIE_ANCHOR),"curtain sweep rejects occupied player volume")
	game.player.position = Bedroom.TIE_ANCHOR+Vector3(0,0,0.4)
	game.player.clear_motion()
	game.player.mode = 1
	await frames(2)
	game._update_hud()
	check(game.context_target().get("kind","")=="tie","curtain tie exposes contextual action")
	tap(game.controls.context_center)
	check(game.bedroom.tie_released and game.bedroom.pollen_available(14) and game.bedroom.pollen[14].visible,"Release Tie reveals optional pollen pocket")
	check(game.bedroom.curtain_camera_panel.position==game.bedroom.curtain_panel.position,"curtain camera bounds follow opened cover")
	check(not game.bedroom.activate_interaction("tie",Bedroom.TIE_ANCHOR),"curtain tie applies once")
	game.player.position = game.bedroom.pollen[14].position+Vector3(0,0,0.25)
	await frames(2)
	game._update_hud()
	tap(game.controls.context_center)
	check(game.session.pollen.has(14) and game.session.finished,"collect hidden pollen after completion preserves rescue outcome")
	await capture("dustwing-0.2-camera-tight.png")
	# Keep the tight-wall visibility proof, then swipe back toward the bedroom
	# for a readable free-exploration delivery view without moving the actor.
	touch(11,Vector2(1000,340),true)
	drag(11,Vector2(1000,340),Vector2(-angle_difference(game.player.yaw,PI)/0.004,-(-0.05-game.player.pitch)/0.0035))
	touch(11,Vector2(1000,340),false)
	await frames(3)
	check(game.player.camera.global_position.z > -9.3,"camera stays in front of curtain cloth when looking into room")
	var camera_ray := PhysicsRayQueryParameters3D.create(game.player.global_position,game.player.global_position+Vector3(0,0,-2),8)
	var cloth_hit: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(camera_ray)
	check(not cloth_hit.is_empty() and cloth_hit.position.distance_to(game.player.global_position)>0.15,"legal curtain perch origin lies outside camera-only cloth bounds")
	check(game.player.collision_mask==1 and game.bedroom.curtain_camera_panel.collision_layer==8,"curtain camera geometry does not enter character movement mask")
	await capture("dustwing-0.2-curtain.png")
	# Meet exactly the same rescued moths; no fourth rescue is created.
	game.player.position = game.bedroom.moths.Lumen.position+Vector3(0,0,0.7)
	await frames(2)
	game._update_hud()
	tap(game.controls.context_center)
	check(game.session.encounters.size()==1 and not game.session.listen("Lumen") and not game.session.listen("Unknown"),"Listen records one known rescued-moth encounter")
	game.toggle_pause()
	var world_time: float = game.bedroom.time
	await frames(12)
	check(game.paused and game.bedroom.time==world_time,"free exploration retains pause semantics")
	game.toggle_pause()
	await frames(2)
	check(game.session.rescued.size()==3 and game.completion_count==count,"free exploration never repeats rescue completion")

func _save_path(label: String) -> String:
	var path := "user://dustwing-test-%s-%s.cfg" % [test_save_id,label]
	test_save_paths.append(path)
	return path

func _save_fixture(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	check(file != null,"save fixture opens")
	if file != null:
		file.store_string(text)
		file.close()

func _newer_save_checks(store: SaveStore, original: PackedByteArray) -> void:
	check(store.status == SaveStore.State.UNSUPPORTED and "different game version" in game.controls.save_notice,
		"newer save shows a warning on startup")
	game.toggle_pause()
	check(game.paused and FileAccess.get_file_as_bytes(store.path) == original,"pausing preserves newer save bytes")
	game.toggle_sound()
	check(not game.sound.enabled and FileAccess.get_file_as_bytes(store.path) == original,"changing settings preserves newer save bytes")
	game.toggle_sound()
	game.restart()
	check(FileAccess.get_file_as_bytes(store.path) == original,"restart preserves newer save bytes")

func _save_protection_checks() -> void:
	var corrupt := "[meta]\nschema = [\n"
	var corrupt_store := SaveStore.new(_save_path("malformed"))
	_save_fixture(corrupt_store.path,corrupt)
	# Suppress only this expected engine parser diagnostic, not the test run.
	var print_errors := Engine.print_error_messages
	Engine.print_error_messages = false
	var unreadable := corrupt_store.load_game()
	Engine.print_error_messages = print_errors
	check(unreadable.is_empty() and corrupt_store.status == SaveStore.State.UNREADABLE,"malformed save is not missing")
	check(not corrupt_store.save_game({}) and FileAccess.get_file_as_bytes(corrupt_store.path) == corrupt.to_utf8_buffer(),
		"ordinary save preserves malformed save bytes")
	var backup := _save_path("backup")
	check(DirAccess.rename_absolute(ProjectSettings.globalize_path(corrupt_store.path),ProjectSettings.globalize_path(backup)) == OK,
		"test moves unreadable fixture to a backup")
	check(not corrupt_store.save_game({}) and not FileAccess.file_exists(corrupt_store.path),"blocked session does not start saving after a file move")
	var new_store := SaveStore.new(corrupt_store.path)
	check(new_store.save_game({"pollen":[2]}) and new_store.load_game().get("pollen") == [2],
		"new session can create a save after the original is moved")
	check(FileAccess.get_file_as_bytes(backup) == corrupt.to_utf8_buffer(),"new save leaves the backup unchanged")

	var invalid := "[meta]\nschema = 1\n\n[progress]\npollen = [{}]\n"
	var changed_store := SaveStore.new(_save_path("changed"))
	check(changed_store.load_game().is_empty() and changed_store.status == SaveStore.State.MISSING,"changed fixture is missing at startup")
	_save_fixture(changed_store.path,invalid)
	check(not changed_store.save_game({}) and changed_store.status == SaveStore.State.UNREADABLE,
		"write checks the latest file and rejects invalid current-version fields")
	check(FileAccess.get_file_as_bytes(changed_store.path) == invalid.to_utf8_buffer(),"ordinary save preserves invalid current-version bytes")

func feature_checks() -> void:
	# flight_checks stops both physics processes. Restart them here.
	game.set_physics_process(true)
	game.player.set_physics_process(true)
	game.neutral_required = false
	# Persistence: a full round trip through a test file.
	var route_store = game.save_store
	var store := SaveStore.new(_save_path("valid"))
	check(store.load_game().is_empty() and store.status == SaveStore.State.MISSING,"missing save file starts a writable session")
	var saved := {
		"reduced_motion": true, "audio_enabled": false, "haptics_enabled": false,
		"rescued": ["Lumen"], "recruited": ["Wisp"], "encounters": ["Lumen"],
		"pollen": [3, 14], "spool_open": true, "pencil_open": true,
		"tie_released": true, "fan_redirected": true, "finished": false, "phase": "Rescue",
	}
	check(store.save_game(saved),"save writes to disk")
	var loaded := store.load_game()
	check(loaded.rescued == ["Lumen"] and loaded.pollen == [3, 14] and loaded.spool_open and loaded.tie_released and not loaded.audio_enabled,"save round trip keeps settings and progress")
	var config := ConfigFile.new()
	check(config.load(store.path) == OK,"compatible fixture can be inspected")
	config.set_value("unrelated","keep","my extra value")
	check(config.save(store.path) == OK,"compatible fixture receives an extra field")
	saved.haptics_enabled = true
	check(store.save_game(saved) and store.load_game().get("haptics_enabled"),"compatible save can be updated")
	check(config.load(store.path) == OK and config.get_value("unrelated","keep","") == "my extra value","compatible save keeps extra fields")
	_save_protection_checks()
	# Restore applies the loaded state to the live session and room.
	game.session.reset()
	game._restore_progress(loaded)
	check(game.session.rescued.has("Lumen") and game.session.recruited.has("Wisp") and game.session.pollen.has(3),"restore fills session state")
	check(game.bedroom.spool_open and game.bedroom.pencil_open and game.bedroom.tie_released and game.bedroom.fan_redirected,"restore applies room prop state")
	check(not game.bedroom.pollen[3].visible and not game.bedroom.pollen[14].visible,"restore hides all collected pollen, including the curtain mote")
	check(game.bedroom.moths.Lumen.position.distance_to(Bedroom.SAFE_ZONE) < 1.0,"restored rescued moth waits in the haven")
	game.save_store = store
	game.save_progress()
	check(store.load_game().rescued == ["Lumen"],"game saves its live state through the store")
	game.save_store = route_store
	game.restart()
	await frames(4)
	game.neutral_required = false
	# Audio: every stream is generated, and the bank gates playback.
	var bank = game.sound
	var streams_ok := true
	for sound_name in ["click","takeoff","land","guide","collect","listen","prop","push","warning","checkpoint","rescue","complete","ambient"]:
		streams_ok = streams_ok and bank.streams.has(sound_name) and bank.streams[sound_name].data.size() > 1000
	check(streams_ok,"sound bank generates every event stream")
	check(bank.play("collect"),"enabled bank plays an event")
	bank.set_enabled(false)
	check(not bank.play("collect") and not bank.ambient_player.playing,"disabled bank is silent")
	bank.set_enabled(true)
	check(bank.ambient_player.playing,"re-enabled bank restarts the ambient loop")
	# Haptics: the enabled flag gates every hook.
	var hooks = game.haptics
	hooks.enabled = false
	check(not hooks.tap() and not hooks.success() and not hooks.warning(),"disabled haptics fire no hook")
	hooks.enabled = true
	check(hooks.tap() and hooks.success() and hooks.land(),"enabled haptics fire hooks without a device")
	# Controller: deadzone math is pure and stable.
	check(Controller.apply_deadzone(Vector2(0.1,0)) == Vector2.ZERO,"controller deadzone swallows small drift")
	check(Controller.apply_deadzone(Vector2(1,0)).is_equal_approx(Vector2.RIGHT),"controller deadzone passes full deflection")
	# Controller: the override drives steering. Buttons use the same
	# entry point as real joypad button events.
	game.player.reset_at(Bedroom.START)
	game.player.mode = 0
	game.controller.set_override(Vector2(0,-1), Vector2.ZERO, {})
	await frames(4)
	check(game.player.steer.y < -0.9,"controller stick steers the moth")
	game.controller.clear_override()
	game.press_controller_button("primary")
	check(game.player.mode == 1,"controller A button takes off")
	game.press_controller_button("pause")
	check(game.paused,"controller Start button pauses")
	game.press_controller_button("pause")
	await frames(2)
	check(not game.paused,"controller Start button resumes")
	game.player.reset_at(Bedroom.START)
	# Multiple rooms: the nursery is a real second room with a doorway.
	check(game.bedroom.room_name_at(Vector3(13,3,1.5)) == "Nursery" and game.bedroom.room_name_at(Bedroom.START) == "Bedroom","room query names both rooms")
	check(game.bedroom.clear_line(Vector3(8.0,3.0,1.5),Vector3(10.5,3.0,1.5)),"doorway between rooms is open")
	check(not game.bedroom.clear_line(Vector3(13.0,3.0,1.5),Vector3(19.0,3.0,1.5)),"nursery outer wall is solid")
	check(game.bedroom.perch_points.has("Nursery Perch"),"nursery has its own perch")
	game.player.reset_at(Vector3(16.6,4.74,1.5))
	game.player.mode = 1
	await frames(10)
	check(game.player.can_land(),"nursery perch exposes valid landing support")
	game.player.takeoff_or_land()
	await frames(35)
	check(game.player.mode == 0 and game.bedroom.perch_name_at(game.player.position) == "Nursery Perch","physically landed on the nursery perch")
	game.message_time = 0
	game._update_hud()
	check(game.controls.hint.begins_with("The Nursery"),"HUD names the nursery while inside it")

func capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("res://work/"+filename)
	check(result==OK,"rendered route capture "+filename)
	print("DUSTWING_ROUTE_RENDER %s size=%s" % [filename,image.get_size()])

func flight_checks() -> void:
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	for hz in [30,60,120]:
		Engine.physics_ticks_per_second = hz
		var wind_before: Vector3 = game.bedroom.draft_direction
		var fan_changed: bool = game.bedroom.activate_interaction("fan",Bedroom.FAN_ANCHOR)
		var continuous_start: bool = game.bedroom.draft_direction==wind_before
		for i in range(int(ceil(hz*0.4))):
			game.bedroom.advance(1.0/hz)
		check(fan_changed and continuous_start and game.bedroom.draft_direction.is_equal_approx(game.bedroom.draft_target),"fan blend reaches target in four-tenths second at %d Hz" % hz)
		var normal = load("res://scripts/moth_controller.gd").new()
		var reduced = load("res://scripts/moth_controller.gd").new()
		game.add_child(normal)
		game.add_child(reduced)
		normal.reset_at(Vector3(-3,8,7.0))
		reduced.reset_at(Vector3(-3,8,7.0))
		normal.mode = 1
		reduced.mode = 1
		normal.pitch = 0
		reduced.pitch = 0
		reduced.set_reduced_motion(true)
		normal.steer = Vector2(0.65,-0.4)
		reduced.steer = normal.steer
		var finite_bounded := true
		var bank_bounded := true
		for i in range(int(ceil(hz*0.4))):
			await physics_frame
			finite_bounded = finite_bounded and normal.velocity.is_finite() and normal.velocity.length()<=normal.MAX_TOTAL_SPEED+0.001
			bank_bounded = bank_bounded and absf(normal.bank_angle)<=normal.MAX_BANK_ANGLE+0.001
		check(finite_bounded and bank_bounded,"bounded flight and twelve-degree bank at %d Hz" % hz)
		check(reduced.bank_angle==0 and normal.position.is_equal_approx(reduced.position) and normal.velocity.is_equal_approx(reduced.velocity),"Reduced Motion preserves flight physics at %d Hz" % hz)
		check(absf(normal.camera.rotation.z)<0.001,"camera remains level during banking at %d Hz" % hz)
		var released: Vector3 = normal.position
		normal.steer = Vector2.ZERO
		reduced.steer = Vector2.ZERO
		await frames(1)
		check(normal.velocity.length()>0,"short glide retains initial momentum at %d Hz" % hz)
		await frames(int(ceil(hz*0.6))-1)
		# physics_frame fires before node integration; retire that final step before
		# inspecting its result without adding another physics step.
		await process_frame
		check(normal.velocity.length()<0.0001 and normal.neutral_elapsed<=0.6,"neutral hover settles within six-tenths second at %d Hz" % hz)
		check(normal.position.distance_to(released)<1.8 and normal.position.is_equal_approx(reduced.position),"coast distance bounded with visual parity at %d Hz" % hz)
		normal.reset_at(Vector3(-3,8,7))
		normal.mode = 1
		normal.steer = Vector2(0,-1)
		normal.draft_velocity = Vector3(0,4,-4)
		var combined_bounded := true
		for i in range(int(ceil(hz*0.4))):
			await physics_frame
			combined_bounded = combined_bounded and normal.velocity.is_finite() and normal.velocity.length()<=normal.MAX_TOTAL_SPEED+0.001
		check(combined_bounded,"powered flight plus draft respects speed cap at %d Hz" % hz)
		normal.steer = Vector2.ZERO
		normal.draft_velocity = Vector3(0,1,-1)
		await frames(int(ceil(hz*0.6)))
		await process_frame
		check(normal.velocity.is_equal_approx(normal.draft_velocity),"neutral flight preserves environmental draft at %d Hz" % hz)
		var body_position: Vector3 = normal.position
		normal.model.landing_feedback()
		reduced.model.landing_feedback()
		normal.model.animate(0.05,false)
		reduced.model.animate(0.05,false)
		check(normal.model.pose_root.scale!=Vector3.ONE and reduced.model.pose_root.scale==Vector3.ONE and normal.position==body_position,"landing feedback is visual only at %d Hz" % hz)
		normal.velocity = Vector3(4,2,0)
		normal.steer = Vector2.ONE
		normal.clear_motion()
		check(normal.velocity==Vector3.ZERO and normal.steer==Vector2.ZERO and normal.bank_angle==0,"transition clears glide and bank at %d Hz" % hz)
		var prior_yaw: float = normal.yaw
		normal.look(Vector2(INF,0))
		check(normal.yaw==prior_yaw,"nonfinite camera gesture rejected at %d Hz" % hz)
		normal.queue_free()
		reduced.queue_free()
		await process_frame
	Engine.physics_ticks_per_second = 60

func fly_to(destination: Vector3, limit := 800) -> bool:
	game.neutral_required = false
	touch(10,Vector2(170,580),true)
	touch(11,Vector2(1000,340),true)
	for i in limit:
		# Native focus can change while a CI/host render runs. Pause semantics were
		# checked separately; the route pilot explicitly resumes its owned game.
		if game.paused:
			print("ROUTE_FOCUS_RESUME")
			game.toggle_pause()
			touch(10,Vector2(170,580),true)
			touch(11,Vector2(1000,340),true)
		var vector: Vector3 = destination-game.player.position
		if vector.length() < 0.16:
			touch(10,Vector2(170,580),false)
			touch(11,Vector2(1000,340),false)
			route_trace.append({"target":str(destination),"actual":str(game.player.position)})
			return true
		var yaw := atan2(-vector.x,-vector.z)
		var pitch := clampf(atan2(vector.y,Vector2(vector.x,vector.z).length()),-1.05,1.0)
		var relative := Vector2(-angle_difference(game.player.yaw,yaw)/0.004,-(pitch-game.player.pitch)/0.0035)
		drag(11,Vector2(1000,340),relative)
		drag(10,Vector2(170,502),Vector2.ZERO)
		await physics_frame
	print("ROUTE_BLOCKED target=%s actual=%s mode=%s paused=%s steer=%s velocity=%s" % [destination,game.player.position,game.player.mode,game.paused,game.player.steer,game.player.velocity])
	touch(10,Vector2(170,580),false)
	touch(11,Vector2(1000,340),false)
	return false
