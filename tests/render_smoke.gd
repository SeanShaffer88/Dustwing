extends SceneTree
const Game = preload("res://scripts/main.gd")
var game: Node3D

func _initialize() -> void:
	root.unfocusable = true
	root.mouse_passthrough = true
	call_deferred("_run")
	create_timer(20,true,false,true).timeout.connect(func():quit(1))

func _run() -> void:
	root.size = Vector2i(1600,720)
	game = Game.new()
	root.add_child(game)
	for i in range(15):
		await process_frame
	if game.paused:
		game.toggle_pause()
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("res://work/dustwing-0.2-bedroom.png")
	print("DUSTWING_RENDER size=%s save_exit=%d" % [image.get_size(),result])
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if result==OK else 1)
