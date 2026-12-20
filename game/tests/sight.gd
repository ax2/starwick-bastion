extends SceneTree
const Game=preload("res://core/battle.gd")
const Book=preload("res://core/checkpoint.gd")
var checks:=0
var failed:=0
var app

func _initialize():
	run.call_deferred()

func expect(ok:bool,label:String):
	checks+=1
	if not ok:
		if failed<10:
			push_error(label)
		failed+=1

func full():
	var b=Game.new(32)
	b.mana=420
	for i in range(12):
		b.expand(i%6)
	b.board.fill(null)
	b.start()
	return b

func limits():
	var b=full()
	for index in range(24):
		var base:Vector2i=b.ramp.cells[index]
		var lane:=base.x>>1
		for id in range(Game.C.GUARDS.size()):
			b.board[index]=b.new_unit(id)
			for target_lane in range(3):
				var first:=176+base.y*55+absi(lane-target_lane)*174-int(id==0)*66
				expect(b.range_start(base.y,id,absi(lane-target_lane))==first,"range threshold")
				for offset in [-.01,0.0,.01]:
					var e=b.spawn(1,target_lane,first+offset)
					var s=b.sight(lane,base.y,id,1)
					expect(s.target==b.aim(index) and s.target.is_empty()==(offset<0),"boundary selection")
					e.hp=0
					expect(b.sight(lane,base.y,id,1).target.is_empty(),"never show eliminated")
					b.foes.clear()
			b.board[index]=null

func factors():
	for rank in range(1,6):
		for lonely in [false,true]:
			for blessing in [false,true]:
				for lane in range(3):
					var b=Game.new(3)
					b.oaths=Game.Pacts.LONELY if lonely else 0
					if blessing:
						b.tactics.earned.append(3)
					b.start()
					var u=b.board[0]
					u.star=rank
					var e=b.spawn(0,lane,690)
					e.hp=5000.0
					e.full=e.hp
					var s=b.sight(0,0,0,rank)
					var expected:=1.0 if rank==5 else (.9 if blessing else .6)*(.5 if lonely else 1.0)
					expect(is_equal_approx(s.support,expected) and s.target==e,"support factors")
					var power:float=Game.C.GUARDS[0].damage*Game.C.RANK_POWER[rank]
					b.attack(0,u,e)
					expect(is_equal_approx(e.full-e.hp,power*(1.0 if lane==0 else expected)),"actual damage incl. vow")

func purity():
	var a=Game.new(77)
	var b=Game.new(77)
	for g in [a,b]:
		g.tactics.earned.append(6)
		g.start()
		g.spawn(0,0,720)
		g.spawn(0,1,566)
		g.spawn(1,0,50)
		g.spawn(3,1,887)
		g.spawn(0,0,250)
		g.foes[2].hp=0
		g.focus(g.foes[1].id)
	var snapshot:=Book.snapshot(b).duplicate(true)
	var enemies:Array=b.foes.duplicate(true)
	var events:Array=b.events.duplicate(true)
	for j in range(250):
		var s=b.sight(0,0,0,1)
		expect(s.target==b.foes[1] and s.target.id==b.focus_id,"focus over local")
		expect(b.sight(0,2,1,2,true).hits==2,"merge hits every living foe in lane")
	expect(Book.snapshot(b)==snapshot and b.foes==enemies and b.events==events,"read-only including RNG")
	for g in [a,b]:
		for _i in range(20):
			var f=g.spawn(0,0,550)
			g.attack(0,g.board[0],f)
	expect(a.foes==b.foes and a.events==b.events and a.tactics.rng.state==b.tactics.rng.state,"crit sequence unchanged")
	b.blocked[0]=2.0
	var blocked=b.sight(0,0,0,1)
	expect(blocked.target.is_empty() and blocked.lock==2.0,"disabled primary")
	expect(b.sight(0,0,0,2,true).hits>0,"merges may free locks")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func tap(p:Vector2):
	app.pointer_action(p,1,1)
	app.pointer_action(p,1,-1)
	await paint()

func gestures():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=80
	root.add_child(app)
	app.set_process(false)
	app.audio.music_on=false
	app.audio.enabled=false
	app.new_battle()
	var b=app.game
	await paint()
	expect(app.placement_sight().is_empty(),"quiet when idle")
	var fixed:Dictionary=app.hot.duplicate()
	await tap(app.rowpos(0))
	var sight:Dictionary=app.placement_sight()
	expect(sight.lane==0 and sight.row==0 and sight.kind==0,"first row")
	expect(app.hot.sell.position.y>=app.h-app.COMMAND_HEIGHT and app.hot.sell.end.y<=app.h,"sell stays off lane")
	for key in ["fold","rampart","start","summon"]:
		expect(app.hot[key]==fixed[key] and not app.hot[key].intersects(app.hot.sell),"controls stay fixed")
	await tap(Vector2(304,583))
	expect(app.placement_sight().is_empty() and not app.hot.has("sell"),"tap away clears")
	var first:Vector2=app.rowpos(0)
	app.pointer_action(first,1,1)
	for index in [1,2,3,4,5]:
		app.pointer_action(app.rowpos(index),1,0)
		sight=app.placement_sight()
		expect(sight.lane==b.ramp.lane(index) and sight.merging==(index==4) and sight.star==(2 if index==4 else 1),"drag preview follows drop")
	app.pointer_action(Vector2(0,555),1,0)
	expect(app.placement_sight().is_empty(),"outside cancels")
	app.pointer_action(Vector2(0,555),1,-1)
	await paint()
	var src:Vector2=app.hot.summon.get_center()
	app.pointer_action(src,1,1)
	app.pointer_action(app.rowpos(0),1,0)
	expect(app.placement_sight().is_empty(),"occupied slot cannot summon")
	app.pointer_action(app.rowpos(5),1,0)
	sight=app.placement_sight()
	expect(sight.kind==b.bag[0] and sight.lane==2 and sight.row==0,"new guard type and position")
	app.pointer_action(app.rowpos(5),1,-1)
	await paint()
	app.pointer_action(src,1,1)
	app.pointer_action(app.relief_zone(2).get_center(),1,0)
	sight=app.placement_sight()
	expect(sight.row==1 and sight.lane==2,"prospective rank")
	app.pointer_action(src,1,-1)
	await tap(app.hot.fold.get_center())
	app.pointer_action(src,1,1)
	app.pointer_action(app.receive_zone(1).get_center(),1,0)
	expect(app.placement_sight().is_empty(),"folded overlay stays quiet")
	app.pointer_action(src,1,-1)
	await tap(app.hot.fold.get_center())
	app.dispatch("start")
	for n in range(600):
		if n%4==0:
			b.foes.clear()
			for i in range(7):
				b.spawn(i,i%3,fposmod(n*24+i*267,1000.0))
		for route in range(3):
			var threshold:float=app.track(route,115+float(n%10)*45).y
			var y:float=app.sight_label_y(route,threshold)
			if y<0:
				continue
			expect(y>=128 and y<app.lane_y(route)-19,"caption inside road")
			for f in b.foes:
				if f.lane!=route:
					continue
				var center:float=app.track(route,f.p).y
				expect(absf(center-y)>=(105.99 if Game.C.boss(f.kind) else 76.99),"avoid target")
	app.queue_free()

func run():
	limits()
	factors()
	purity()
	await gestures()
	print("SIGHT ",checks," checks, ",failed," failures")
	quit(int(failed>0))
