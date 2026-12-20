extends SceneTree
# Rendered synthetic load: three lanes, 36 foes, 12 or 24 elite defenders. Excluded from exports.
var app

func _initialize():
	run.call_deferred()

func run():
	var flags:=OS.get_cmdline_user_args()
	app = load("res://main.tscn").instantiate()
	app.save_file=""
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.set_process(false)
	app.audio.music_on=false
	app.audio.enabled=false
	app.ui_seed=432
	app.new_battle()
	app.dispatch("start")
	app.quality=0 if flags.has("--light") else 2
	app.apply_quality()
	if flags.has("--profile"):
		Engine.max_fps=0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	app.folded=flags.has("--folded")
	var g = app.game
	if flags.has("--no-effects"):
		g.record_fx=false
		app.theme_fx=false
	if flags.has("--expanded"):
		g.mana=1000
		for i in range(12):
			g.expand(i%6)
	for i in range(g.board.size()):
		g.board[i]=g.new_unit(i%6,3)
	if flags.has("--inspect"):
		app.selected=0
	g.queue.clear()
	g.rate=150.0
	for i in range(36):
		var f = g.spawn(i%6,i%3,70+floori(i/3.0)*74)
		f.speed=0
		f.full=1000000.0
		f.hp=f.full
	var times := []
	var peak := 0
	var calls:=0
	var max_calls:=0
	var direct:=0
	for frame in range(390):
		if frame%92==0:
			g.tactics.hero = int(frame/92.0)%3
			g.tactics.energy = 100
			g.skill()
		var begin := Time.get_ticks_usec()
		app._process(1.0/60.0)
		if frame>=30:
			direct+=Time.get_ticks_usec()-begin
		app.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		if frame>=30:
			times.append((Time.get_ticks_usec()-begin)/1000.0)
			peak=maxi(peak,app.fx.size())
			var n:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			calls+=n
			max_calls=maxi(max_calls,n)
	times.sort()
	var mean := 0.0
	for ms in times:
		mean += ms
	mean /= times.size()
	print("LOAD ",flags," rate_limit=",Engine.max_fps," calls_mean=%.1f calls_max=%d logic_and_fx_ms=%.2f"%[calls/float(times.size()),max_calls,direct/(1000.0*times.size())])
	print("STRESS ",root.size," frames=",times.size()," mean_ms=%.2f p95_ms=%.2f p99_ms=%.2f rate=%.1f"%[mean,times[342],times[356],1000.0/mean]," peak_fx=",peak," foes=",g.foes.size())
	quit()
