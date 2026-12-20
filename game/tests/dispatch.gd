extends SceneTree
const Game=preload("res://core/battle.gd")
const Book=preload("res://core/checkpoint.gd")
var app
var checks:=0
var failed:=0

func expect(ok:bool,why:String):
	checks+=1
	if not ok:
		if failed<8:
			push_error(why)
		failed+=1

func _initialize():
	run.call_deferred()

func all_lanes():
	for code in range(729):
		var g=Game.new(419)
		var n:=code
		g.mana=1000
		for col in range(5,-1,-1):
			for extra in range(n%3):
				g.expand(col)
			n=int(n/3.0)
		app.game=g
		app.folded=true
		var board:Array=g.board
		board.fill(null)
		for lane in range(3):
			var pos:=Vector2(app.lane_x(lane),app.board_y+26)
			for row in range(4):
				for col in [2*lane,2*lane+1]:
					var slot:int=g.ramp.cells.find(Vector2i(col,row))
					if slot>=0:
						var order:Dictionary=app.summon_target(pos)
						expect(order.allowed and order.lane==lane and order.slot==slot,"folded, front first then left")
						g.summon(order.slot)
			var full:Dictionary=app.summon_target(pos)
			expect(full.lane==lane and not full.allowed and full.slot==-1,"no spill across lanes")
		expect(board.size()==g.summons and not board.has(null),"all slots reached")
		app.folded=false
		for i in range(board.size()):
			board[i]=null
			var point:Vector2=app.rowpos(i)
			var here:Dictionary=app.summon_target(point)
			expect(here.allowed and here.slot==i,"exact expanded cell")
			board[i]=g.new_unit(0)
		expect(g.ramp.lane_vacancy(board,-1)==-1,"no invalid lane")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func pull(p:Vector2,id:=1):
	var point:Vector2=app.hot.summon.get_center()
	app.pointer_action(point,id,1)
	app.pointer_action(p,id,0)

func drop(p:Vector2,id:=1):
	app.pointer_action(p,id,-1)

func gestures():
	app.new_battle()
	app.quality=0
	app.theme_fx=false
	var b=app.game
	var original=Book.snapshot(b).duplicate(true)
	await paint()
	var src:Vector2=app.hot.summon.get_center()
	var dest:Vector2=app.rowpos(11)
	pull(dest)
	expect(app.deploying and original==Book.snapshot(b),"preview is free")
	var second:Vector2=app.rowpos(3)
	app.pointer_action(src,2,1)
	app.pointer_action(second,2,0)
	drop(second,2)
	expect(app.pointer==dest and app.deploying and original==Book.snapshot(b),"ignore multitouch")
	var target:int=b.bag[0]
	drop(dest)
	expect(not app.deploying and b.summons==1 and b.board[11].kind==target and b.mana==26,"exact spend")
	drop(dest)
	expect(b.summons==1 and b.mana==26,"no repeated release")
	pull(dest,-1)
	expect(not app.summon_target(dest).allowed,"occupied target")
	drop(dest,-1)
	expect(b.summons==1 and b.merges==0 and b.mana==26,"never implicit merge")
	pull(second)
	drop(src)
	expect(b.summons==1 and not app.deploying,"return to button cancels")
	pull(second)
	drop(Vector2(-15,127))
	expect(b.mana==26 and b.summons==1 and app.modal=="","outside cancels")
	var before:=int(b.mana)
	pull(second)
	b.mana=1
	drop(second)
	expect(b.summons==1 and b.board[3]==null and app.tip.contains("还差"),"validate funds on release")
	b.mana=before
	pull(second)
	var canceled=InputEventScreenTouch.new()
	canceled.index=1
	canceled.canceled=true
	app._input(canceled)
	drop(second)
	expect(not app.deploying and b.mana==26 and b.summons==1,"system cancelled")
	b.expand(2)
	app.pointer_action(src,1,1)
	var near:=src+Vector2(13,-14)
	app.pointer_action(near,1,0)
	drop(near)
	expect(b.board[12]!=null and b.summons==2 and b.mana==4,"ordinary tap with jitter still fills newest extension")
	app.dispatch("fold")
	await paint()
	b.mana=400
	var right:Vector2=app.rowpos(5)
	pull(right)
	var quote:Dictionary=app.summon_target(right)
	expect(app.deploying and quote.slot==8 and quote.lane==2,"right lane first open slot")
	drop(right)
	expect(b.board[8]!=null and b.summons==3 and app.folded,"stays compact")
	pull(right,-1)
	drop(right,-1)
	expect(b.board[5]!=null and b.summons==4,"mouse to last lane slot")
	before=b.mana
	pull(right)
	drop(right)
	expect(b.summons==4 and b.mana==before and b.board.has(null) and app.tip.contains("右路已满"),"full lane rejects")
	for side in [0,1,2]:
		var rect:Rect2=app.receive_zone(side)
		expect(rect.size.y>=120 and rect.end.y<=app.h-app.COMMAND_HEIGHT,"temporary receiving height")
		expect(app.summon_target(rect.position+Vector2(1,1)).lane==side,"left edge")
		expect(app.summon_target(rect.end-Vector2(1,1)).lane==side,"right edge")
		expect(app.summon_target(rect.get_center()-Vector2(0,rect.size.y*.5+1)).lane==-1,"outside top")
	var left:=Vector2(app.lane_x(0),app.board_y-36)
	pull(left)
	drop(left)
	expect(b.board[9]!=null and app.folded,"temporary extension of touch area")
	app.dispatch("open_front")
	app.dispatch("start")
	await paint()
	var next:Vector2=app.rowpos(3)
	before=b.mana
	pull(next)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	drop(next)
	expect(app.modal=="pause" and not app.deploying and b.mana==before,"no spending on focus loss")
	app.dispatch("resume")
	await paint()
	pull(next)
	b.wave=2
	b.queue.clear()
	b.foes.clear()
	b.rest=1.7
	app._process(.04)
	drop(next)
	expect(app.modal=="draft" and not app.deploying and b.mana==before,"draft cancels pending placement")
	app.dispatch("card0")
	await paint()
	while b.board.has(null):
		if not b.summon():
			expect(false,"test funds")
			break
	pull(next)
	drop(next)
	expect(app.modal=="","busy drag never opens shop")
	app.pointer_action(src,1,1)
	drop(src)
	expect(app.modal=="rampart","full wall tap still opens builder")

func run():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=71
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	all_lanes()
	await gestures()
	print("DISPATCH ",checks," checks, ",failed," failures")
	quit(int(failed>0))
