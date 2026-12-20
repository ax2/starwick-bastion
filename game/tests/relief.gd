extends SceneTree
const Game=preload("res://core/battle.gd")
const Plan=preload("res://core/construction.gd")
const Save=preload("res://core/profile.gd")
const Book=preload("res://core/checkpoint.gd")
var app
var checks:=0
var failed:=0

func expect(ok:bool,msg:String):
	checks+=1
	if not ok:
		if failed<10:
			push_error(msg)
		failed+=1

func _initialize():
	run.call_deferred()

func opening():
	return Game.new(97,0,0,0,Game.C.DEFAULT_LINEUP,Game.Deployment.FRONT,true)

func geometry():
	var plan:=Plan.new()
	for code in range(4096):
		var b=opening()
		app.game=b
		b.mana=800
		var heights:=[]
		for col in range(6):
			heights.append(1+((code>>(col*2))&3))
		plan.begin(b)
		plan.stage(heights)
		plan.apply(b)
		for i in range(b.board.size()):
			b.board[i]=b.new_unit(1)
		var free:bool=b.board.size()<12
		var col:int=b.ramp.free_column()
		expect((col>=0)==free,"free limit")
		for lane in range(3):
			app.folded=false
			var x:int=lane*2
			var best:int=x if heights[x]<=heights[x+1] else x+1
			if not free or heights[best]>=4:
				best=-1
			var area:=Rect2(app.relief_zone(lane))
			var order:Dictionary=app.summon_target(area.get_center())
			expect(order.allowed==(best>=0) and order.column==best and order.slot==-1,"expanded lane priority")
			expect(not app.summon_target(Vector2(area.get_center().x,area.position.y-1)).allowed,"outside strip")
			for c in [x,x+1]:
				var r:Rect2=app.gap_area(c)
				if heights[c]<heights[c^1]:
					var at:Dictionary=app.summon_target(r.get_center())
					expect(r.has_area() and at.allowed==free and (not free or at.gap and at.column==c),"precise gap")
				else:
					expect(not r.has_area(),"no hidden shortcuts")
			app.folded=true
			var bar:Vector2=app.receive_zone(lane).get_center()
			order=app.summon_target(bar)
			expect(order.allowed==(best>=0) and order.column==best and order.lane==lane,"folded lane priority")
			var slot:int=b.ramp.cells.find(Vector2i(x,0))
			b.board[slot]=null
			order=app.summon_target(bar)
			expect(order.allowed and order.slot==slot and order.column==-1,"existing vacancy first")
			app.folded=false
			expect(not app.summon_target(area.get_center()).allowed,"no strip if vacancy")
			b.board[slot]=b.new_unit(1)
		var count:int=b.board.size()
		var cash:int=b.mana
		var fee:int=b.price()
		expect(b.summon()==free and b.mana==cash-int(free)*fee and b.board.size()==count+int(free),"one summon fee or no effect")
		if free:
			expect(b.ramp.cells[-1].x==col and b.board[-1]!=null,"automatic site")
			b.start()
			var copy=Book.restore(Book.capture(b))
			expect(copy!=null and copy.ramp.cells==b.ramp.cells and copy.board==b.board and copy.mana==b.mana,"resume free extension")

func economy():
	var b=opening()
	var before:=Book.snapshot(b).duplicate(true)
	for col in [-3,6,90]:
		expect(not b.summon(-1,col) and not b.summon(2,col) and b.ramp.free_column(col)==-1,"invalid requests")
	expect(not b.summon(3,1) and not b.summon(-2,1) and before==Book.snapshot(b),"no side effects")
	b.mana=800
	for i in range(8):
		var balance:int=b.mana
		var price:int=b.price()
		var recruit:int=b.bag[0]
		var vacancy:int=b.ramp.vacancy(b.board)
		var n:int=b.board.size()
		expect(b.summon() and b.mana==balance-price and b.summons==i+1,"price charged once")
		expect(b.board[vacancy].kind==recruit and b.board.size()==n+int(vacancy<0),"vacancy first")
	expect(b.ramp.heights==[2,2,2,2,2,2] and b.ramp.price()==12,"stop at 12")
	before=Book.snapshot(b).duplicate(true)
	expect(not b.summon() and not b.summon(-1,0) and Book.snapshot(b)==before,"never buy automatically")
	expect(b.expand(2) and b.summon() and b.board.size()==13,"manual paid extension")
	b=opening()
	b.mana=20
	b.summon()
	b.summon()
	before=Book.snapshot(b).duplicate(true)
	expect(not b.summon() and not b.summon(-1,5) and Book.snapshot(b)==before,"no empty extension if broke")
	b.mana=12
	b.state="lost"
	expect(not b.summon(-1,4) and b.board.size()==6,"no result edits")
	b=opening()
	b.expand(5)
	expect(b.ramp.free_column()==4,"prioritize an existing height gap")
	b.mana=110
	b.summon()
	expect(b.board[6]!=null and b.board.size()==7,"use newest vacancy even on reduced wall")

func profiles():
	var s=Save.new("")
	var first=s.fresh()
	expect(first.compact_start==[1,0,0] and Game.Deployment.extract(first.deployments,0)==Game.Deployment.FRONT,"first launch single")
	var old=s.defaults()
	old.erase("deployments")
	old.erase("compact_start")
	var migrated:=s.validate(old)
	expect(migrated.compact_start==[0,0,0] and Game.Deployment.extract(migrated.deployments,0)==Game.Deployment.DEFAULT,"legacy original")
	var wide=s.defaults()
	wide.deployments[3]=10
	wide.erase("compact_start")
	migrated=s.validate(wide)
	expect(migrated.compact_start==[0,0,0] and migrated.deployments==wide.deployments,"legacy customized")
	expect(s.validate(first)==first and first!=s.defaults(),"new profile roundtrip")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func tap(key:String):
	await paint()
	if not app.hot.has(key):
		expect(false,"missing control "+key)
		return
	var point:Vector2=app.hot[key].get_center()
	app.pointer_action(point,1,1)
	app.pointer_action(point,1,-1)

func pull(dest:Vector2):
	var source:Vector2=app.hot.summon.get_center()
	app.pointer_action(source,1,1)
	app.pointer_action(dest,1,0)

func gestures():
	app.home()
	for key in ["formation","enter_layout","wide_start","keep_layout","default_roster"]:
		await tap(key)
	expect(app.size_drafts[0]==1 and app.deploy_drafts[0]==Game.Deployment.FRONT,"reset restores single row")
	await tap("save_roster")
	await tap("battle")
	var b=app.game
	expect(app.wall_height==103 and b.board.size()==6 and b.mana==36 and b.opening_pair().size()==2,"real single start")
	await tap("summon")
	await tap("summon")
	expect(b.mana==16 and b.board.size()==6 and not b.board.has(null),"full at six")
	await paint()
	var target:Vector2=app.relief_zone(2).get_center()
	var old:=Book.snapshot(b).duplicate(true)
	pull(target)
	await paint()
	expect(app.deploying and app.summon_target(target).allowed and old==Book.snapshot(b),"preview only")
	app.pointer_action(app.hot.summon.get_center(),1,-1)
	expect(Book.snapshot(b)==old,"drag back cancels")
	pull(target)
	var cancelled:=InputEventScreenTouch.new()
	cancelled.index=1
	cancelled.canceled=true
	app._input(cancelled)
	app.pointer_action(target,1,-1)
	expect(Book.snapshot(b)==old and not app.deploying,"system cancellation")
	pull(target)
	b.mana=8
	app.pointer_action(target,1,-1)
	expect(b.mana==8 and b.board.size()==6 and b.summons==2,"re-check on release")
	b.mana=16
	pull(target)
	app.pointer_action(target,1,-1)
	app.pointer_action(target,1,-1)
	expect(b.board.size()==7 and b.mana==6 and b.summons==3 and b.ramp.cells[-1]==Vector2i(4,1),"right relief exactly once")
	await tap("summon")
	expect(b.mana==6 and b.board.size()==7 and app.modal=="" and app.tip.contains("晶石不足"),"poor cannot build")
	b.mana=43
	await paint()
	target=app.gap_area(5).get_center()
	pull(target)
	app.pointer_action(target,1,-1)
	expect(b.board.size()==8 and b.mana==32 and b.ramp.cells[-1]==Vector2i(5,1),"drop on free shortcut")
	await tap("fold")
	await paint()
	target=app.receive_zone(1).get_center()
	pull(target)
	app.pointer_action(target,1,-1)
	expect(b.board.size()==9 and b.mana==21 and b.ramp.lane(8)==1 and app.folded,"folded relief")
	await tap("summon")
	expect(b.board.size()==10 and b.mana==10 and b.ramp.lane(9)==1 and app.folded and app.modal=="","quick fill uneven middle")
	b.mana=79
	await tap("open_front")
	await tap("start")
	await tap("summon")
	await tap("summon")
	expect(b.board.size()==12 and b.mana==55 and b.summons==8,"fill to twelve")
	await tap("summon")
	expect(app.modal=="rampart" and b.board.size()==12 and b.mana==55,"confirmation before paid capacity")
	await tap("back")
	expect(app.modal=="" and b.board.size()==12 and b.mana==55,"cancel paid growth")

func run():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=3231
	root.add_child(app)
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	geometry()
	economy()
	profiles()
	await gestures()
	app.queue_free()
	print("RELIEF ",checks," checks, ",failed," failures")
	quit(int(failed>0))
