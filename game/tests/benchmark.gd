extends SceneTree
# Rendered synthetic load: three lanes, 36 foes, 12 or 24 elite defenders. Excluded from exports.
var app

func _initialize():
	run.call_deferred()

func run():
	app = load("res://main.tscn").instantiate()
	app.save_file=""
	root.add_child(app)
	app.set_process(false)
	app.audio.music_on=false
	app.audio.enabled=false
	app.ui_seed=432
	app.new_battle()
	app.dispatch("start")
	app.quality=2
	app.apply_quality()
	var g = app.game
	if "--expanded" in OS.get_cmdline_user_args():
		g.mana=1000
		for i in range(12):
			g.expand(i%6)
	for i in range(g.board.size()):
		g.board[i]=g.new_unit(i%6,3)
	g.queue.clear()
	g.rate=150.0
	for i in range(36):
		var f = g.spawn(i%6,i%3,70+floori(i/3.0)*74)
		f.speed=0
		f.full=1000000.0
		f.hp=f.full
	var times := []
	var peak := 0
	for frame in range(390):
		if frame%92==0:
			g.tactics.hero = int(frame/92.0)%3
			g.tactics.energy = 100
			g.skill()
		var begin := Time.get_ticks_usec()
		app._process(1.0/60.0)
		app.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		if frame>=30:
			times.append((Time.get_ticks_usec()-begin)/1000.0)
			peak=maxi(peak,app.fx.size())
	times.sort()
	var mean := 0.0
	for ms in times:
		mean += ms
	mean /= times.size()
	print("STRESS ",root.size," frames=",times.size()," mean_ms=%.2f p95_ms=%.2f p99_ms=%.2f rate=%.1f"%[mean,times[342],times[356],1000.0/mean]," peak_fx=",peak," foes=",g.foes.size())
	quit()
