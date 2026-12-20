extends SceneTree
const Game=preload("res://core/battle.gd")
const Plan=preload("res://core/construction.gd")
const Book=preload("res://core/checkpoint.gd")
const Wall=Game.Rampart
const SMALL:=[1,1,1,1,1,1]
var checks:=0
var failures:=0
var app

func expect(ok:bool,msg:String):
	checks+=1
	if not ok:
		if failures<12:
			push_error(msg)
		failures+=1

func _initialize():
	run.call_deferred()

func pattern(code:int) -> Array:
	var heights:=[]
	for col in range(6):
		heights.append(((code>>(col*2))&3)+1)
	return heights

func cost(count:int) -> int:
	var paid:=0
	for i in range(count-12):
		paid+=12+i*4
	return paid

func geometry(b) -> bool:
	var found:=0
	var lanes:=[0,0,0]
	for i in range(b.board.size()):
		var cell:Vector2i=b.ramp.cells[i]
		if cell.y<0 or cell.y>=b.ramp.heights[cell.x] or b.ramp.lane(i)!=(cell.x>>1):
			return false
		var flag:=1<<(cell.x+6*cell.y)
		if found&flag:
			return false
		found|=flag
		lanes[cell.x>>1]=maxi(lanes[cell.x>>1],cell.y+1)
		if app.slot_at(app.rowpos(i))!=i or app.tile(i).end.y>app.h-app.COMMAND_HEIGHT:
			return false
	return found&63==63 and b.ramp.lane_rows==lanes and b.ramp.rows==lanes.max() and app.road_height()>=maxf(app.lane_y(0),maxf(app.lane_y(1),app.lane_y(2)))

func shapes():
	var plan:=Plan.new()
	for code in range(4096):
		var b=Game.new(29)
		app.game=b
		b.move(4,10)
		var twin=b.board[10]
		b.mana=408
		b.start()
		var first:=pattern(code)
		for target in [first,pattern(4095-code),SMALL]:
			var n:=Plan.capacity(target)
			var changed:bool=target!=b.ramp.heights
			plan.begin(b)
			expect(plan.minimum==SMALL and plan.stage(target)==changed,"valid proposed heights")
			expect(plan.quote()==cost(n)-cost(b.board.size()),"marginal cost")
			expect(plan.apply(b)==changed and b.ramp.heights==target,"apply proposed heights")
			expect(b.board.size()==n and b.mana==408-cost(n),"conserved balance")
			expect(geometry(b),"continuous columns, road coverage and hit test")
			expect(is_same(twin,b.board[b.ramp.cells.find(Vector2i(3,0))]) and b.opening_pair().size()==2,"same deployed units")
			expect(b.ramp.price()==cost(n+1)-cost(n) and b.ramp.rebate()==cost(n)-cost(n-1),"price and refund")
			var copy=Book.restore(Book.capture(b))
			expect(copy!=null and copy.ramp.cells==b.ramp.cells and copy.board==b.board and copy.ramp.heights==target and copy.mana==b.mana,"resume exact wall")
		expect(b.ramp.withdrawn==63 and b.ramp.extra.is_empty() and b.ramp.originals==6 and b.mana==408,"everything reclaimed")

func integrity():
	var b=Game.new(290)
	var p:=Plan.new()
	b.start()
	var before:=Book.snapshot(b).duplicate(true)
	before.erase("withdrawn")
	expect(Book.restore(Book.encode(before)).board==b.board,"original two rows without mask")
	before.erase("columns")
	before.board.resize(9)
	expect(Book.restore(Book.encode(before)).board==b.board,"legacy nine cells")
	b.move(4,10)
	var source=b.board[10]
	source.cd=.45
	source.casts=12
	b.events=[{"type":"shot","slot":3},{"type":"shot","slot":10},{"type":"inspire","slot":11,"other":9},{"type":"inspire","slot":9,"other":4}]
	var ui:Array=b.events.duplicate(true)
	p.begin(b)
	p.stage(SMALL)
	expect(p.apply(b),"shrink")
	p.reindex(ui)
	expect(b.events==ui and ui.size()==2 and ui[0].slot==4 and ui[1].slot==5 and ui[1].other==3,"FX slots and both link endpoints remapped")
	expect(is_same(b.board[4],source) and b.board[4].casts==12 and is_equal_approx(b.board[4].cd,.45),"attack timers")
	for mask in [-1,64,63.0,null,"63",62,0]:
		var bad:=Book.snapshot(b).duplicate(true)
		bad.withdrawn=mask
		expect(Book.restore(Book.encode(bad))==null,"bad mask or wrong cell count")
	for columns in [[2,2,2,2],[6],[-1],[0.0],["0"]]:
		var bad:=Book.snapshot(b).duplicate(true)
		bad.columns=columns
		bad.board.resize(bad.board.size()+columns.size())
		expect(Book.restore(Book.encode(bad))==null,"bad extra")
	b.mana=0
	p.begin(b)
	expect(p.balanced(0)==[2,2,2,2,2,2],"free balanced rows")
	for turn in range(12):
		p.begin(b)
		p.stage([4,4,1,1,1,1] if turn%2==0 else [1,1,1,1,4,4])
		expect(p.apply(b) and b.mana==0 and b.ramp.price()==12 and b.ramp.rebate()==0,"free uneven redistribution")
		var col:=0 if turn%2==0 else 5
		expect(b.remodel(col) and b.mana==0 and b.expand(col) and b.mana==0,"no free money")
		expect(not b.expand(3),"no free paid position")
	b.mana=12
	expect(b.expand(3) and b.mana==0 and b.ramp.rebate()==12,"purchase after redistribution")
	b.mana=10
	expect(b.summon() and b.board[12]!=null,"prefer latest vacancy")
	p.begin(b)
	expect(not p.resize_column(3,-1),"new defender protected")
	p.stage(p.minimum)
	expect(p.apply(b) and b.board.size()==7 and b.mana==12,"refund paid position based on total")
	var old:=Plan.new()
	b=Game.new(17)
	old.begin(b)
	old.stage([3,2,2,2,2,2])
	p.begin(b)
	p.stage(p.minimum)
	p.apply(b)
	expect(not old.apply(b),"reject old layout with different mask even when extra matches")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func tap(key:String):
	await paint()
	if not app.hot.has(key):
		expect(false,"missing key "+key)
		return
	var p:Vector2=app.hot[key].get_center()
	app.pointer_action(p,1,1)
	app.pointer_action(p,1,-1)

func drag(a:Vector2,b:Vector2):
	app.pointer_action(a,1,1)
	app.pointer_action(b,1,0)
	app.pointer_action(b,1,-1)

func controls():
	app.new_battle()
	var b=app.game
	await tap("rampart")
	await tap("multi_wall")
	await tap("compact_wall")
	expect(app.blueprint.proposal==[1,1,1,2,1,1] and app.blueprint.quote()==0,"protect rear")
	await tap("undo_wall")
	await tap("compact_wall")
	await tap("apply_plan")
	await paint()
	expect(b.board.size()==7 and b.mana==36 and app.lane_y(0)>app.lane_y(1),"compact wings")
	var rear:int=b.ramp.cells.find(Vector2i(3,1))
	var front:int=b.ramp.cells.find(Vector2i(3,0))
	drag(app.rowpos(rear),app.rowpos(front))
	expect(b.board[rear]==null and b.board[front]!=null,"move off rear")
	for key in ["rampart","multi_wall","compact_wall","apply_plan"]:
		await tap(key)
	await paint()
	expect(b.board.size()==6 and app.wall_height==103 and app.road_height()==app.board_y and b.mana==36,"one row")
	var pair:Array=b.opening_pair()
	drag(app.rowpos(pair[0]),app.rowpos(pair[1]))
	expect(b.merges==1 and b.board[pair[1]].star==2,"merge after compaction")
	await paint()
	drag(app.hot.summon.get_center(),app.rowpos(pair[0]))
	expect(b.summons==1 and b.mana==26 and b.board[pair[0]]!=null,"summon after compaction")
	await tap("fold")
	await paint()
	expect(app.folded and app.wall_height==78,"fold single row")
	await tap("rampart")
	await tap("grow_col3")
	await tap("build_cell")
	expect(b.board.size()==7 and b.mana==26 and not app.folded,"rebuild at no cost")
	await tap("extend2")
	await tap("build_cell")
	expect(b.board.size()==8 and b.mana==26,"free shortcut")
	await tap("start")
	await tap("rampart")
	await tap("multi_wall")
	await tap("compact_wall")
	await tap("apply_plan")
	expect(b.board.size()==6 and b.mana==26 and b.state=="live","compact while live")

func run():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=291
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	shapes()
	integrity()
	await controls()
	app.queue_free()
	print("STRETCH ",checks," checks, ",failures," failures")
	quit(int(failures>0))
