extends SceneTree
## Integration tests use the real world, physics and Input.parse_input_event.
const Game = preload("res://scripts/main.gd")
const Session = preload("res://scripts/game_session.gd")
const Bedroom = preload("res://scripts/bedroom.gd")
var game: Node3D
var passed := 0
var failed := 0
var route_trace: Array = []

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
	game = Game.new()
	root.add_child(game)
	await frames(5)
	if game.paused:
		game.toggle_pause()
	var state := Session.new()
	check(not state.recruit("Wisp"),"closed route rejects Wisp recruitment")
	check(not state.recruit("Unknown"),"unknown rescue ID rejected")
	check(state.recruit("Lumen") and not state.recruit("Lumen"),"unique recruitment")
	check(state.rescued.is_empty(),"recruitment does not rescue")
	check(state.arrive("Lumen") and not state.arrive("Lumen"),"arrival counted once")
	check(state.collect(0) and not state.collect(0),"pollen counted once")
	state.reset()
	check(state.rescued.is_empty() and state.pollen.is_empty() and not state.spool_open,"session reset")
	check(game.bedroom.moths.size()==3 and game.bedroom.pollen.size()==12,"three distinct moths and twelve pollen")
	check(game.player.mode==0,"spawn perched on bedside table")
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
	game.player.position = Vector3(-4,9.84,0)
	game.player.velocity = Vector3.ZERO
	game.player.pitch = 0
	await frames(3)
	check(game.player.camera.global_position.y < 10.0,"camera remains inside room near ceiling")
	check(game.bedroom.clear_line(game.player.position,game.player.camera.global_position),"camera obstruction ray begins at collision-safe center")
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
	await capture("dustwing-flight.png")
	check(await fly_to(Vector3(-2.5,6.9,-3.1)),"navigated around shelf book obstruction")
	check(await fly_to(Vector3(-1.8,6.0,-5.6)),"navigated toward window")
	check(await fly_to(Vector3(0,4.2,-8.2)),"navigated into moonlit haven")
	for i in range(1200):
		if game.session.finished:
			break
		await physics_frame
	check(game.session.rescued.size()==3,"all three followers physically reached safe zone")
	check(game.session.finished and game.controls.won,"three unique rescues show completion")
	await capture("dustwing-rescued.png")
	game._checkpoint_return()
	check(game.session.rescued.size()==3,"checkpoint return preserves completed rescues")
	print("ROUTE_END player=%s followers=%s" % [game.player.position,game.session.rescued.keys()])
	game.restart()
	await frames(3)
	check(not game.session.finished and game.session.rescued.is_empty() and not game.session.spool_open,"Replay resets rescue and puzzle state")
	check(game.follower_paths.is_empty(),"Replay clears follower paths")
	# Collision and frame-rate contracts use real physics at each requested tick rate.
	for hz in [30,60,120]:
		Engine.physics_ticks_per_second = hz
		game.player.reset_at(Vector3(-8.6,1,7.8))
		game.player.mode = 1
		game.player.yaw = PI/2.0
		game.player.pitch = 0
		game.neutral_required = false
		touch(10,Vector2(170,580),true)
		drag(10,Vector2(170,502),Vector2(0,-78))
		await frames(hz)
		check(game.player.position.x > -9.0 and game.player.position.x < -8.5,"wall collision bounds at %d Hz" % hz)
		touch(10,Vector2(170,580),false)
	Engine.physics_ticks_per_second = 60
	game.controls.clear_input()
	game.queue_free()
	await process_frame
	await process_frame
	print("DUSTWING_TEST_RESULT passed=%d failed=%d" % [passed,failed])
	quit(0 if failed==0 else 1)

func capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("res://work/"+filename)
	check(result==OK,"rendered route capture "+filename)
	print("DUSTWING_ROUTE_RENDER %s size=%s" % [filename,image.get_size()])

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
