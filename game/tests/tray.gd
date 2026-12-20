extends SceneTree
const Game=preload("res://core/battle.gd")
const Book=preload("res://core/checkpoint.gd")
const Plan=preload("res://core/construction.gd")
const Tray=preload("res://ui/merge_tray.gd")
var app
var checks:=0
var failed:=0

func expect(ok:bool,note:String):
	checks+=1
	if not ok:
		if failed<12:
			push_error(note)
		failed+=1

func _initialize():
	run.call_deferred()

func geometry():
	var plan:=Plan.new()
	var tray:=Tray.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=193
	# Exhaust every legal height vector. Populate each with a seeded mix,
	# then independently compare to all legal manual drag destinations.
	for code in range(4096):
		var g=Game.new(85,0,0,0,Game.C.DEFAULT_LINEUP,Game.Deployment.FRONT,true)
		g.mana=900
		var heights:=[]
		for col in range(6):
			heights.append(1+((code>>(col*2))&3))
		plan.begin(g)
		plan.stage(heights)
		plan.apply(g)
		expect(g.ramp.heights==heights,"shape")
		for i in range(g.board.size()):
			g.board[i]=null if rng.randi_range(0,8)==0 else g.new_unit(rng.randi_range(0,8),rng.randi_range(1,5))
		var mask:=Tray.available(g)
		for lane in range(3):
			var valid:=[]
			for i in range(g.board.size()):
				if g.ramp.lane(i)==lane:
					for j in range(g.board.size()):
						if g.pair(j,i):
							valid.append(i)
							break
			tray.begin(g,lane)
			expect(bool(mask&(1<<lane))==not valid.is_empty(),"arrow forecast")
			expect(tray.choices.size()==valid.size() and valid.size()<=8,"one card per legal target")
			var taken:=[]
			var order:=-1
			for c in tray.choices:
				expect(g.pair(c.src,c.dst) and c.dst in valid and not c.dst in taken,"valid pair")
				expect(c.kind==g.board[c.src].kind and c.star<5,"rank and type")
				var next:int=c.b.y*6+c.b.x
				expect(next>order,"row order")
				order=next
				taken.append(c.dst)
	# Hit areas at three heights, including every card count and offset.
	for lane in range(3):
		tray.lane=lane
		for n in range(1,9):
			tray.choices.resize(n)
			for base in [928.0,1056.0,1426.0]:
				for i in range(n):
					var r:=tray.rect(i,base)
					expect(r.position.x>=12 and r.end.x<=708 and r.position.y>=500 and r.end.y<base-32,"card bounds")
					for p in [r.get_center(),r.position+Vector2.ONE,r.end-Vector2.ONE]:
						expect(tray.at(p,base)==i,"card hit target")
					for j in range(i):
						expect(not r.intersects(tray.rect(j,base)),"separate cards")

func priorities():
	var tray:=Tray.new()
	var g=Game.new(63)
	g.board.fill(null)
	for i in [0,1,2,4]:
		g.board[i]=g.new_unit(4,3)
	tray.begin(g,0)
	expect(tray.choices[0].src==4 and not tray.choices[0].loses_lane,"spare rear first")
	g.board[9]=g.new_unit(4,3)
	tray.begin(g,0)
	expect(tray.choices[0].src==9,"local pair takes precedence")
	g.board[3]=g.new_unit(4,3)
	tray.begin(g,0)
	expect(tray.choices[0].src==3,"local back row first")
	g.board[3]=null
	g.board[9]=null
	g.board[4]=null
	g.board[2]=null
	tray.begin(g,0)
	expect(tray.choices[0].src==1 and tray.choices[0].loses_lane,"warn about deserted lane")
	var release:=tray.rect(0,928).get_center()
	expect(not tray.release(g,release,928),"reject without drawing")
	tray.shown=0
	g.board[1]=g.new_unit(4,3)
	expect(not tray.release(g,release,928),"same values but different source")
	tray.begin(g,0)
	tray.shown=0
	g.state="won"
	expect(not tray.release(g,release,928) and Tray.available(g)==0,"late release after end")
	g.state="ready"
	g.board[0].star=5
	g.board[1].star=5
	tray.begin(g,0)
	expect(tray.choices.is_empty() and Tray.available(g)==0,"maximum rank")
	tray.begin(g,3)
	expect(tray.lane==-1 and tray.shown==-1,"invalid lane")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func pull(lane:int):
	var start:=Vector2(app.lane_x(lane),app.board_y+41)
	app.pointer_action(start,1,1)
	app.pointer_action(start-Vector2(0,58),1,0)
	expect(app.merge_tray.lane==lane,"lane locked")

func drag_card(index:int) -> Vector2:
	var p:Vector2=app.merge_tray.rect(index,app.board_y).get_center()
	app.pointer_action(p,1,0)
	await paint()
	expect(app.merge_tray.shown==index,"card revealed")
	return p

func duel(seed_id:int,hero:int):
	var g:=Game.new(seed_id,0,hero,0)
	g.start()
	g.cast_lane=0
	g.cast_left=2.8
	g.blocked[0]=3.0
	g.spawn(6,0,370)
	g.spawn(1,0,507)
	g.spawn(4,1,680)
	g.tactics.earned.append(4)
	return g

func interaction():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	root.add_child(app)
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	app.new_battle()
	app.dispatch("fold")
	await paint()
	for hero in range(3):
		var g=duel(4,hero)
		var other=duel(4,hero)
		app.game=g
		await paint()
		var snapshot:=Book.snapshot(g).duplicate(true)
		var frames:Array=g.events.duplicate(true)
		pull(0)
		var p:=await drag_card(0)
		var preview:Dictionary=app.placement_sight()
		expect(preview.merging and preview.hits==2 and preview.star==2,"hit count")
		expect(Book.snapshot(g)==snapshot and g.events==frames,"read-only")
		app.pointer_action(p,2,-1)
		expect(app.merge_tray.lane==0 and g.merges==0,"second finger ignored")
		app.pointer_action(app.pin,1,-1)
		expect(g.merges==0 and app.folded and app.merge_tray.lane==-1,"slide back cancels")
		pull(0)
		p=await drag_card(0)
		app.pointer_action(p,1,-1)
		expect(app.folded and g.merges==1 and g.interrupted==1 and g.blocked[0]==0.0,"cast and lock")
		other.move(4,0)
		expect(Book.snapshot(g)==Book.snapshot(other) and g.foes==other.foes and g.events==other.events,"matches manual merge")
		for i in range(64):
			g.tick()
			other.tick()
		expect(Book.snapshot(g)==Book.snapshot(other) and g.foes==other.foes and g.events==other.events,"RNG and future attacks unchanged")
	var raid:=Game.new(42,3,0,4)
	app.game=raid
	raid.start()
	for i in range(Game.Ambush.DELAY):
		raid.tick()
	await paint()
	pull(0)
	var p:=await drag_card(0)
	var before:int=raid.mana
	app.pointer_action(p,1,-1)
	expect(raid.ambush.sealed==1 and raid.mana==before+12 and app.folded,"sand gate reward")
	var g:=Game.new(83)
	g.mana=890
	for i in range(12):
		g.expand(i%6)
	for i in range(24):
		g.board[i]=g.new_unit(6,2)
	app.game=g
	app.fit_space(Rect2(0,128,720,1152))
	await paint()
	expect(app.merge_routes==7,"all routes")
	pull(1)
	expect(app.merge_tray.choices.size()==8,"all eight cells")
	p=await drag_card(0)
	app.pointer_action(app.merge_tray.rect(1,app.board_y).get_center(),1,-1)
	expect(g.merges==0 and app.folded,"release cannot jump to an unseen card")
	for reason in ["canceled","resize","focus","menu"]:
		pull(2)
		p=await drag_card(7)
		match reason:
			"canceled":
				var event:=InputEventScreenTouch.new()
				event.index=1
				event.canceled=true
				app._input(event)
			"resize": app.fit_space(Rect2(32,0,682,1270))
			"focus": app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			"menu":
				app.go_back()
				app.go_back()
		app.pointer_action(p,1,-1)
		expect(g.merges==0 and app.folded and app.merge_tray.lane==-1,"no merge after "+reason)
		await paint()
	pull(2)
	p=await drag_card(7)
	var dst:int=app.merge_tray.choices[7].dst
	app.pointer_action(p,1,-1)
	expect(g.board[dst].star==3 and g.merges==1 and app.folded,"last right card")
	await paint()
	g.board.fill(null)
	pull(2)
	await paint()
	app.pointer_action(app.pin,1,-1)
	expect(app.folded and app.merge_tray.lane<0 and g.merges==1,"empty list")
	var bar:Vector2=app.hot.open_front.get_center()
	app.pointer_action(bar,1,1)
	app.pointer_action(bar-Vector2(0,9),1,-1)
	expect(not app.folded,"tap still unfolds")
	app.queue_free()

func run():
	geometry()
	priorities()
	await interaction()
	print("TRAY ",checks," checks, ",failed," failures")
	quit(int(failed>0))
