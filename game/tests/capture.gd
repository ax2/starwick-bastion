extends SceneTree
var app
var target: String

func _initialize():
	check.call_deferred()

func save_frame(id: String):
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic = root.get_texture().get_image()
	var code = pic.save_png(target.path_join(id+".png"))
	if code != OK:
		push_error("Capture failed: "+id)
	print("FRAME ",id," ",pic.get_size())

func check():
	target = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(target)
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.ui_seed = 8
	app.set_process(false)
	app.audio.enabled = false
	app.audio.music_on = false
	app.audio.score("dawn")
	await save_frame("home")
	app.dispatch("battle")
	await save_frame("ready")
	app.dispatch("start")
	for i in range(115):
		app._process(1.0/30)
	await save_frame("fight")
	app.game.move(4,0)
	app._process(.02)
	for i in range(5):
		app._process(.03)
	await save_frame("merge")
	app.dispatch("pause")
	app.dispatch("guide")
	await save_frame("guide")
	app.dispatch("back")
	app.dispatch("resume")
	for i in range(3000):
		if i%75==0:
			if not app.game.summon():
				for a in range(9):
					for b in range(9):
						if app.game.pair(a,b):
							app.game.move(a,b)
		app._process(1.0/30)
		if app.modal=="outcome":
			break
	await save_frame("outcome")
	quit()
