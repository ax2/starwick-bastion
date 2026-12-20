extends SceneTree
const Game=preload("res://core/battle.gd")
const Plan=preload("res://core/construction.gd")
const Book=preload("res://core/checkpoint.gd")
var checks:=0
var failed:=0
var app

func expect(ok:bool,msg:String):
	checks+=1
	if not ok:
		if failed<12:
			push_error(msg)
		failed+=1

func _initialize():
	run.call_deferred()

func pattern(code:int) -> Array:
	var result:=[]
	for col in range(6):
		result.append(code%3+2)
		code=int(code/3.0)
	return result

func cost(heights:Array) -> int:
	var n:=-12
	for count in heights:
		n+=count
	var total:=0
	for i in range(n):
		total+=12+4*i
	return total

func shapes():
	var plan:=Plan.new()
	for code in range(729):
		var b=Game.new(411)
		var original:Array=b.board.duplicate(true)
		b.mana=408
		b.start()
		var first:=pattern(code)
		var flipped:Array=first.duplicate()
		flipped.reverse()
		# Exercise new builds, rearrangements, complementary shapes and refunds.
		for target in [first,flipped,pattern(728-code),pattern(0)]:
			plan.begin(b)
			var was:=Book.snapshot(b).duplicate(true)
			var moved:bool=target!=b.ramp.heights
			expect(plan.stage(target)==moved and plan.quote()==cost(target)-cost(b.ramp.heights),"price difference")
			expect(was==Book.snapshot(b),"preview is non-mutating")
			expect(plan.apply(b)==moved and not plan.apply(b),"commit once")
			expect(b.ramp.heights==target and b.mana==408-cost(target),"target and wallet")
			expect(b.board.slice(0,12)==original and b.board.size()==b.ramp.cells.size(),"opening retained")
			var second=Book.restore(Book.capture(b))
			expect(second!=null and second.ramp.cells==b.ramp.cells and second.board==b.board and second.mana==b.mana,"resume")
		expect(b.mana==408 and b.ramp.extra.is_empty(),"round trip refund")
	var g=Game.new(7)
	plan.begin(g)
	for balance in range(410):
		var optimal:=plan.balanced(balance)
		var n:=plan.capacity(optimal)-12
		expect(cost(optimal)<=balance and (n==12 or cost(optimal)+12+4*n>balance),"max affordable")
		expect(optimal.max()-optimal.min()<=1 and abs(optimal[0]+optimal[1]-optimal[4]-optimal[5])<=1,"balance lanes")
		expect(plan.proposal==[2,2,2,2,2,2],"no auto purchase")

func protection():
	var b=Game.new(55)
	var plan:=Plan.new()
	plan.begin(b)
	var original:=Book.snapshot(b).duplicate(true)
	for bad in [[],[3,4,4,0,3,2],[3,4,2,3,3,5],[2,2,2.0,3,2,2],[4,3,2],[4,3,"3",2,2,2]]:
		expect(not plan.stage(bad) and not plan.apply(b) and Book.snapshot(b)==original,"reject bad changes")
	expect(not plan.resize_column(-1,1) and not plan.resize_column(6,1),"bounds")
	plan.stage([4,3,2,2,2,2])
	expect(plan.quote()==48 and not plan.apply(b) and Book.snapshot(b)==original,"no partial spend")
	b.mana=800
	b.state="lost"
	expect(not plan.apply(b) and b.ramp.extra.is_empty(),"cannot edit outcome")
	b.state="live"
	b.expand(0)
	expect(not plan.apply(b) and b.ramp.extra==[0],"reject outdated plan")
	for col in [2,0,1,3,5]:
		b.expand(col)
	var a=b.new_unit(1,3)
	a.cd=.55
	a.casts=41
	b.board[14]=a
	b.board[17]=b.new_unit(4)
	b.events=[{"type":"shot","slot":12},{"type":"shot","slot":13},{"type":"inspire","slot":17,"other":14},{"type":"inspire","slot":14,"other":16},{"type":"merge","slot":15}]
	var ui:Array=b.events.duplicate(true)
	var wallet:int=b.mana
	plan.begin(b)
	expect(plan.minimum==[4,1,1,2,1,3],"remove only empty tails")
	expect(not plan.resize_column(0,-1) and not plan.resize_column(5,-1),"protect deployed units")
	expect(plan.stage(plan.trim_extensions()),"reclaim third and fourth rows")
	# A stale order must not remove a newly occupied slot.
	b.board[13]=b.new_unit(2)
	expect(not plan.apply(b) and b.mana==wallet and b.board.size()==18,"recheck occupancy on submission")
	b.board[13]=null
	expect(plan.apply(b),"apply after vacancy returns")
	plan.reindex(ui)
	expect(b.events==ui and ui.size()==2 and ui[0].slot==12 and ui[1].slot==14 and ui[1].other==13,"multiple removed slots remap effects")
	expect(b.ramp.extra==[0,0,5] and b.board[13].casts==41 and is_same(a,b.board[13]) and is_equal_approx(b.board[13].cd,.55),"retained state and order")
	expect(b.mana==wallet+32+28+24,"refund uses marginal prices")
	plan.begin(b)
	plan.stage([4,3,2,3,2,4])
	var before:=plan.proposal.duplicate()
	plan.resize_column(2,1)
	plan.undo()
	expect(plan.proposal==before,"undo preview")
	expect(plan.apply(b) and b.ramp.extra==[0,0,5,1,3,5],"new cells appended by row then column")
	expect(b.summon() and b.board[17]!=null,"normal summon priority")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func tap(key:String):
	await paint()
	if not app.hot.has(key):
		expect(false,"missing button "+key)
		return
	var p:Vector2=app.hot[key].get_center()
	app.pointer_action(p,1,1)
	app.pointer_action(p,1,-1)

func controls():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=700
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	app.new_battle()
	var g=app.game
	await tap("start")
	await tap("rampart")
	await tap("grow_col5")
	await tap("multi_wall")
	await paint()
	expect(app.modal=="construction" and app.blueprint.proposal==g.ramp.heights,"no pending single purchase")
	for key in app.hot:
		var bounds:Rect2=app.hot[key]
		expect(bounds.position.x>=0 and bounds.position.y>=0 and bounds.end.x<=720 and bounds.end.y<=app.h,"safe area")
		for other in app.hot:
			if key<other:
				expect(not bounds.intersects(app.hot[other]),"separate controls")
	var old:=Book.snapshot(g).duplicate(true)
	await tap("fit_budget")
	var fit:=[3,2,3,2,2,2]
	expect(app.blueprint.proposal==fit and app.blueprint.quote()==28,"affordable preview")
	await tap("raise_wall5")
	await tap("apply_plan")
	expect(app.modal=="construction" and old==Book.snapshot(g),"over budget no change")
	await tap("undo_wall")
	await tap("reset_wall")
	await tap("back")
	expect(app.modal=="rampart" and app.build_col==5,"return to existing selection")
	await tap("multi_wall")
	for key in ["raise_wall1","raise_wall4"]:
		await tap(key)
	app._process(.15)
	expect(g.elapsed==0 and g.mana==36,"plan pauses combat")
	await tap("cancel_plan")
	expect(app.modal=="" and Book.snapshot(g)==old,"exit discards preview")
	await tap("rampart")
	await tap("multi_wall")
	await tap("raise_wall1")
	await tap("raise_wall4")
	await tap("apply_plan")
	expect(g.mana==8 and g.ramp.extra==[1,4] and app.modal=="" and app.lane_y(0)<app.lane_y(1),"single commit")
	await tap("fold")
	await tap("rampart")
	await tap("multi_wall")
	await tap("trim_wall1")
	await tap("raise_wall2")
	await tap("apply_plan")
	expect(g.mana==8 and g.ramp.extra==[4,2] and app.modal=="" and not app.folded,"move for free")
	await tap("rampart")
	await tap("multi_wall")
	await tap("return_all")
	await tap("apply_plan")
	expect(g.mana==36 and g.ramp.extra==[] and g.board.size()==12 and app.modal=="","return all")
	app.queue_free()

func run():
	shapes()
	protection()
	await controls()
	print("CONSTRUCTION ",checks," checks, ",failed," failures")
	quit(int(failed>0))
