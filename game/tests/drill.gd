extends SceneTree
const Game=preload("res://core/battle.gd")
const Drill=Game.Trials.Drill
const Save=preload("res://core/profile.gd")
const Growth=preload("res://core/growth.gd")
const Market=preload("res://core/market.gd")
const Book=preload("res://core/checkpoint.gd")
var checks:=0
var failed:=0
var app

func _initialize():
	run.call_deferred()

func expect(ok:bool,detail:String):
	checks+=1
	if not ok:
		if failed<10:
			push_error(detail)
		failed+=1

func layouts():
	var preview:=Drill.new()
	var sizes:={}
	expect(preview.count()==24,"immediate 24-player exercise")
	for code in range(4096):
		var party:int=code%3
		var roster:Array=Growth.DEFAULTS[party]
		var b:=Game.new(code+1,0,party,0,roster)
		for col in range(6):
			preview.heights[col]=1+((code>>(2*col))&3)
		preview.place(b)
		sizes[b.board.size()]=true
		expect(b.ramp.heights==preview.heights and b.board.size()==preview.count(),"matches setup")
		expect(not b.board.has(null) and b.mana==700 and b.summons==0,"garrison template")
		expect(b.ramp.valid(b.ramp.extra,b.ramp.withdrawn),"valid wall")
		expect(b.pair(b.ramp.cells.find(Vector2i(0,0)),b.ramp.cells.find(Vector2i(3,0))),"guaranteed opening pair")
		for i in range(b.board.size()):
			var p:Vector2i=b.ramp.cells[i]
			expect(b.board[i].kind==Drill.member(roster,p.x,p.y) and b.board[i].star==1,"correct station and roster")
		if b.board.size()==24:
			for k in roster:
				var n:=0
				for unit in b.board:
					n+=int(unit.kind==k)
				expect(n==4,"equal distribution")
	expect(sizes.size()==19 and sizes.has(6) and sizes.has(24),"all capacities")
	for i in range(6):
		for j in range(6):
			preview.adjust("shorter"+str(i))
		expect(preview.heights[i]==1,"cannot remove front")
		for j in range(6):
			preview.adjust("deeper"+str(i))
		expect(preview.heights[i]==4,"no fifth row")

func exercise(scene:int,pressure:int,rows:int):
	var b=Game.new(5561+scene,scene,0,4 if scene==3 else 0)
	var settings:=Drill.new()
	settings.scene=scene
	settings.pressure=pressure
	settings.heights.fill(rows)
	settings.place(b)
	return b

func sandbox():
	var s:=Save.new("")
	var live:=Game.new(776)
	live.start()
	var original:=Book.capture(live)
	expect(original!="" and s.update({"items":[1,1,1],"equipped":1,"checkpoint":original}),"real checkpoint")
	var before:=s.p.duplicate(true)
	for scene in range(4):
		for tier in range(4):
			var b=exercise(scene,tier,4)
			expect(Market.launch(s,b)==Market.Start.DRILL and b.state=="live","confirm launch")
			expect(b.mana==700 and b.total==1 and b.kind==Game.Trials.Kind.DRILL,"no supply")
			expect(b.boss_wave()==(scene==2) and (b.ambush.ticks>0)==(scene==3),"special rules")
			expect(b.queue==Drill.WAVES[scene] and is_equal_approx(b.rate,Drill.FORCE[scene]*Drill.MULTIPLIER[scene][tier]),"correct pressure")
			expect(Book.capture(b)=="" and not Book.valid(Book.snapshot(b)),"no exercise checkpoint")
			expect(s.p==before and not b.withdraw(),"no persistence")
			for i in range(3300):
				if b.state!="live":
					break
				b.tick()
			expect(b.state in ["won","lost"],"single round terminates")
			expect(s.settle(b).is_empty() and s.p==before,"no reward or overwritten profile")
	s.readonly=true
	var x=exercise(1,1,1)
	expect(Market.launch(s,x)==Market.Start.DRILL and s.p==before,"read-only profile still playable")
	expect(Book.restore(s.p.checkpoint)!=null,"old story untouched")

func consistent_spawns():
	for scene in range(4):
		var a=exercise(scene,2,1)
		var b=exercise(scene,2,4)
		for i in range(32):
			a.refill()
		a.start()
		b.start()
		# Keep all attacks on cooldown so kills cannot change the comparison.
		for g in [a,b]:
			g.gate=1000
			for unit in g.board:
				unit.cd=500
		for tick in range(1800):
			a.tick()
			b.tick()
			if tick%15==0:
				expect(a.foes==b.foes and a.spawned==b.spawned and a.gate==b.gate,"formation-independent enemy schedule")
			if a.state!="live" and b.state!="live":
				break

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame
	for key in app.hot:
		var box:Rect2=app.hot[key]
		expect(Rect2(0,0,720,app.h).encloses(box),"clipped "+key)
		expect(app.query(box.get_center())==key,"unreachable "+key)
		for other in app.hot:
			if key<other:
				expect(not box.intersects(app.hot[other]),"adjacent controls "+key+" and "+other)

func tap(key:String):
	if not app.hot.has(key):
		expect(false,"missing "+key)
		return
	var p:Vector2=app.hot[key].get_center()
	app.pointer_action(p,3,1)
	app.pointer_action(p,3,-1)
	await paint()

func complete():
	for i in range(1200):
		if app.modal=="outcome":
			break
		app._process(.1)
	expect(app.modal=="outcome","drill finished")
	await paint()

func player_flow():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.clock_test=1800000000
	root.add_child(app)
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	app.fit_space(Rect2(0,128,720,1152))
	app.profile.update({"items":[0,1,1],"equipped":2,"party":2,"leaders":[3,4,5]})
	var original:Dictionary=app.profile.p.duplicate(true)
	app.hero=1
	await paint()
	await tap("trials")
	await tap("drill_menu")
	await tap("back")
	expect(app.modal=="trials","back to launch menu")
	await tap("drill_menu")
	await tap("ranks1")
	for col in range(6):
		await tap("deeper"+str(col))
	await tap("shorter3")
	await tap("course1")
	await tap("pressure2")
	await tap("rehearse")
	expect(app.game.board.size()==11 and app.game.region==1 and app.game.drill_pressure==2,"custom formation played")
	expect(app.game.lineup==original.lineup_c and app.game.tactics.level==4,"hero and third roster")
	await tap("start")
	app.checkpoint()
	await tap("pause")
	await tap("drill_menu")
	expect(app.training.records.is_empty() and app.profile.p==original,"abandon is not a result")
	await tap("ranks4")
	await tap("course0")
	await tap("pressure0")
	await tap("rehearse")
	await tap("start")
	await complete()
	expect(app.training.previous.is_empty() and app.training.latest.won and app.training.latest.count==24,"first result")
	await tap("report")
	await tap("report_tab3")
	expect(not app.hot.has("post_team"),"practice does not edit real lineup")
	await tap("back")
	await tap("drill_menu")
	await tap("ranks3")
	await tap("rehearse")
	await tap("start")
	await complete()
	expect(app.training.previous.count==24 and app.training.latest.count==18,"compare same encounter")
	var result:Dictionary=app.training.latest.duplicate()
	await tap("battle")
	await tap("start")
	await complete()
	expect(app.training.latest==result and app.training.previous==result,"retry identical encounter")
	await tap("drill_menu")
	await tap("ranks1")
	await tap("course3")
	await tap("pressure3")
	await tap("rehearse")
	await tap("start")
	await complete()
	expect(app.training.previous.is_empty() and not app.training.latest.won,"loss separated by course and tier")
	await tap("home")
	expect(app.mode=="home" and app.trial==0 and app.profile.p==original,"isolated session")
	await tap("battle")
	expect(app.game.kind==0 and app.game.board.size()==12,"original roster and size")
	await tap("start")
	expect(app.profile.p.equipped==0 and app.profile.p.items[1]==0 and app.profile.p.checkpoint!="","normal launch still consumes supply")
	app.queue_free()

func run():
	layouts()
	sandbox()
	consistent_spawns()
	await player_flow()
	print("DRILL ",checks," checks, ",failed," failures")
	quit(int(failed>0))
