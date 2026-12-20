extends SceneTree

const Stroke=preload("res://ui/column_stroke.gd")
const Drill=preload("res://core/drill.gd")
const FIRST=[1,1,1,1,1,1]
const FULL=[4,4,4,4,4,4]
var checks:=0
var failed:=0
var app

func expect(ok:bool,note:String):
	checks+=1
	if not ok:
		if failed<12:
			push_error(note)
		failed+=1

func _initialize():
	run.call_deferred()

func spot(r:Rect2,col:int,row:int) -> Vector2:
	return r.position+r.size/Vector2(6,4)*Vector2(col+.5,row-.5)

func shapes():
	var s:=Stroke.new()
	var drill:=Drill.new()
	var grid:=Rect2(53,117,612,294)
	for code in range(4096):
		var heights:=[]
		for col in range(6):
			heights.append(1+((code>>(2*col))&3))
		s.begin(grid,drill.heights,FIRST,spot(grid,0,heights[0]))
		for i in range(1,6):
			s.sample(spot(grid,i,heights[i]))
		expect(s.draft==heights and s.visited==63,"paint all six")
		expect(drill.heights==FULL and s.start==FULL,"preview only")
		drill.stage(s.draft)
		expect(drill.heights==heights and drill.past.size()==int(heights!=FULL),"one history entry")
		drill.adjust("undo_ranks")
		expect(drill.past.is_empty() and drill.heights==FULL,"one undo restores all columns")
		s.reset()
		expect(not s.active() and s.visited==0 and s.column<0,"reset")
	for i in range(41):
		drill.adjust("ranks1" if i%2==0 else "ranks4")
	expect(drill.past.size()==32,"bounded history")
	drill.stage([0,4,1,3,2,5])
	expect(drill.heights==FIRST,"invalid height")
	s.begin(grid,FIRST,FIRST,grid.end)
	expect(not s.active(),"outside")
	s.begin(grid,FIRST,FIRST,spot(grid,1,3))
	s.sample(spot(grid,4,3))
	s.sample(grid.end)
	expect(s.visited==0 and s.draft==FIRST and s.column<0,"leave grid")
	s.sample(spot(grid,2,2))
	expect(s.visited==4 and s.draft==[1,1,2,1,1,1],"re-entry starts fresh")
	s.sample(spot(grid,2,4))
	s.sample(spot(grid,0,4))
	expect(s.draft==[4,4,4,1,1,1],"reverse and vertical")
	s.sample(spot(grid,1,3))
	expect(s.draft==[4,3,4,1,1,1],"only overwrite crossed columns")

func slopes():
	var s:=Stroke.new()
	# Exercise both grid geometries and the scaled safe area. Compare to
	# the exact straight line through the column centres, in both directions.
	for grid in [Rect2(54,285,612,294),Rect2(48,310,624,344),Rect2(66.24,332.28,587.52,282.24)]:
		for first in range(1,5):
			for last in range(1,5):
				var a:=spot(grid,0,first)
				var b:=spot(grid,5,last)
				for low in [FIRST,[1,4,1,3,1,1]]:
					var expected:=[]
					for i in range(6):
						expected.append(maxi(low[i],roundi(lerpf(first,last,i*.2))))
					for reverse in [false,true]:
						for steps in [1,2,3,4,5,9,15,30,60,90,144]:
							var from:Vector2=b if reverse else a
							var to:Vector2=a if reverse else b
							s.begin(grid,FULL,low,from)
							for j in range(1,steps+1):
								s.sample(from.lerp(to,j/float(steps)))
							expect(s.draft==expected,"%d samples, reverse %s. Got %s instead of %s"%[steps,reverse,s.draft,expected])
							expect(s.visited==63,"filled skipped columns")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func tap(key:String):
	if not app.hot.has(key):
		expect(false,"missing "+key)
		return
	var p:Vector2=app.hot[key].get_center()
	app.pointer_action(p,3,1)
	app.pointer_action(p,3,-1)
	await paint()

func line(key:String,first:int,last:int):
	var grid:Rect2=app.hot[key]
	app.pointer_action(spot(grid,0,first),1,1)
	app.pointer_action(spot(grid,5,last),1,0)
	await paint()
	app.pointer_action(spot(grid,5,last),1,-1)
	await paint()

func input_flow():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.clock_test=1800000000
	root.add_child(app)
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	app.fit_space(Rect2(0,128,720,1152))
	await paint()
	await tap("trials")
	await tap("drill_menu")
	var d=app.training
	for reason in ["outside","canceled","resize","focus","back"]:
		var box:Rect2=app.hot.stroke_drill
		var end:=spot(box,5,1)
		app.pointer_action(spot(box,0,4),1,1)
		app.pointer_action(end,1,0)
		app.pointer_action(end,2,1)
		app.pointer_action(end,2,-1)
		await paint()
		expect(d.heights==FULL and d.past.is_empty(),"read-only")
		expect(app.stroke.draft==[4,3,3,2,2,1],"ignore other touch")
		match reason:
			"outside": app.pointer_action(app.hot.rehearse.get_center(),1,-1)
			"canceled":
				var event:=InputEventScreenTouch.new()
				event.index=1
				event.canceled=true
				app._input(event)
			"resize": app.fit_space(Rect2(32,0,682,1270))
			"focus": app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			"back":
				app.go_back()
				app.dispatch("drill_menu")
		app.pointer_action(end,1,-1)
		expect(not app.stroke.active() and d.past.is_empty() and d.heights==FULL and app.modal=="drill_menu","cancel "+reason)
		await paint()
	await line("stroke_drill",4,1)
	expect(d.heights==[4,3,3,2,2,1] and d.count()==15 and d.past.size()==1,"practice slope")
	await tap("undo_ranks")
	await tap("ranks1")
	await tap("deeper0")
	await tap("pressure3")
	await tap("undo_ranks")
	expect(d.heights==FIRST and d.pressure==3 and d.past.size()==1,"history only edits positions")
	await tap("undo_ranks")
	expect(d.heights==FULL and d.past.is_empty(),"undo preset")
	await tap("back")
	await tap("back")
	await tap("battle")
	var g=app.game
	var mana:int=g.mana
	var plan=app.blueprint
	expect(g.board.size()==6 and mana==36,"compact first party")
	await tap("rampart")
	await tap("multi_wall")
	await line("stroke_wall",1,4)
	expect(plan.proposal==[1,2,2,3,3,4] and plan.quote()==48,"price for 15")
	expect(g.mana<plan.quote(),"short on crystals")
	await tap("apply_plan")
	expect(app.modal=="construction" and g.mana==mana and g.board.size()==6,"no unconfirmed purchase")
	await tap("undo_wall")
	expect(plan.proposal==FIRST,"undo six columns")
	await line("stroke_wall",1,3)
	expect(plan.proposal==[1,1,2,2,3,3] and plan.quote()==0,"free 12")
	await tap("apply_plan")
	expect(g.ramp.heights==[1,1,2,2,3,3] and g.mana==mana,"committed")
	await tap("rampart")
	await tap("multi_wall")
	var cell:=spot(app.hot.stroke_wall,5,4)
	app.pointer_action(cell,-1,1)
	app.pointer_action(cell,-1,-1)
	await paint()
	expect(plan.quote()==12 and g.board.size()==12 and g.mana==mana,"single mouse press")
	await tap("apply_plan")
	expect(g.mana==mana-12 and g.board.size()==13,"pay once")
	var slot:int=g.ramp.cells.find(Vector2i(5,3))
	var guard=g.board[0]
	expect(slot>=0 and g.move(0,slot),"occupy rear rank")
	await tap("rampart")
	await tap("multi_wall")
	await line("stroke_wall",1,1)
	expect(plan.proposal==[1,1,1,1,1,4] and plan.quote()==-12,"retain occupied fourth row and refund")
	await tap("apply_plan")
	slot=g.ramp.cells.find(Vector2i(5,3))
	expect(slot>=0 and is_same(g.board[slot],guard) and g.mana==mana and g.board.size()==9,"refund and keep exact unit")
	app.queue_free()

func run():
	shapes()
	slopes()
	await input_flow()
	print("STROKE ",checks," checks, ",failed," failures")
	quit(int(failed>0))
