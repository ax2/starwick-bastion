extends SceneTree

const Save=preload("res://core/profile.gd")
const Album=Save.Plans
const Plan=Album.Plan
const Game=preload("res://core/battle.gd")
const Book=preload("res://core/checkpoint.gd")
const STEPS:=[4,3,3,2,2,1]
const REVERSE:=[1,2,2,3,3,4]
const FULL:=[4,4,4,4,4,4]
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

func storage():
	var path:="user://plans-test-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var profile:=Save.new(path)
	var old:=profile.fresh()
	old.erase("wall_plans")
	old.gold=2789
	expect(profile.commit(old) and profile.p.wall_plans==[0,0,0],"read a pre-album save")
	var before:=profile.p.duplicate(true)
	var album:=Album.new()
	for i in range(3):
		album.begin("drill_menu",[STEPS,REVERSE,FULL][i])
		album.select_slot(i)
		expect(album.store_slot(profile,false),"write slot")
		var loaded:=Save.new(path)
		expect(album.choice(loaded)==album.original,"round trip")
		album.mirror=true
		var reverse:=album.original.duplicate()
		reverse.reverse()
		expect(album.choice(loaded)==reverse,"mirror only while previewing")
	var current:=Save.new(path)
	var expected:=current.p.duplicate(true)
	expected.wall_plans=[0,0,0]
	expect(expected==before,"only preferences affected")
	var corrupted:=current.p.duplicate(true)
	corrupted.wall_plans=[0.5,4097,17]
	expect(profile.validate(corrupted).wall_plans==[0,0,17],"isolate invalid entries")
	for raw in ["old",null,[1,3],["",true,-2],[NAN,INF,-INF]]:
		corrupted.wall_plans=raw
		expect(profile.validate(corrupted)==before,"damaged plan preserves progress")
	var ids:Array=current.p.wall_plans.duplicate()
	current.readonly=true
	expect(not album.store_slot(current,true) and album.failure and current.p.wall_plans==ids,"readonly erase blocked")
	current.readonly=false
	expect(album.store_slot(current,true) and Save.new(path).p.wall_plans==[ids[0],ids[1],0],"remove third slot")
	for suffix in ["",".new",".bak"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)

func price(n:int) -> int:
	var total:=0
	for i in range(n-12):
		total+=12+4*i
	return total

func shapes():
	var g=Game.new(32,0,0,0,Game.C.DEFAULT_LINEUP,Game.Deployment.FRONT,true)
	var plan:=Plan.new()
	plan.begin(g)
	expect(Album.pack_shape([1,1,1,1,1,5])==0 and Album.pack_shape([1,1,1])==0,"reject invalid shapes")
	expect(Album.unpack_shape(0).is_empty() and Album.unpack_shape(4097).is_empty(),"invalid codes")
	for id in range(1,4097):
		var result:=Album.unpack_shape(id)
		expect(Plan.allowed(result,Album.FIRST) and Album.pack_shape(result)==id,"all shape ids unique")
		var twin:=result.duplicate()
		twin.reverse()
		expect(Album.unpack_shape(Album.pack_shape(twin))==twin,"both directions")
		for mana in [0,36,408]:
			check_budget(plan,result,g.ramp.heights,mana)
	# Reuse already paid locations, including those occupied in row four.
	g.mana=500
	plan.stage([4,3,2,3,1,3])
	expect(plan.apply(g) and g.move(0,g.ramp.cells.find(Vector2i(0,3))),"place protected unit")
	plan.begin(g)
	var snapshot:=Book.snapshot(g).duplicate(true)
	for id in range(1,4097):
		var saved:=Album.unpack_shape(id)
		var target:=Album.protect(saved,plan.minimum)
		expect(saved==Album.unpack_shape(id) and target[0]==4 and target.slice(1)==saved.slice(1),"keep occupied cells without changing book")
		check_budget(plan,target,g.ramp.heights,0)
		check_budget(plan,target,g.ramp.heights,id%337)
	expect(snapshot==Book.snapshot(g),"never modify the battlefield")
	for balance in range(409):
		check_budget(plan,FULL,g.ramp.heights,balance)

func check_budget(plan:Plan,target:Array,current:Array,mana:int):
	var result:=Album.affordable(target,plan,current,mana)
	var n:=Plan.capacity(result)
	var cost:=price(n)-price(Plan.capacity(current))
	expect(Plan.allowed(result,plan.minimum) and Plan.allowed(target,result),"protected columns and target")
	expect(plan.quote(result)==cost and cost<=mana,"within budget")
	expect(result==target or price(n+1)-price(n)+cost>mana,"maximal affordable capacity")
	# Any improving one-cell transfer would invalidate a minimum squared gap.
	var need:=0
	var spare:=4
	for col in range(6):
		var gap:int=target[col]-result[col]
		need=maxi(need,gap)
		if result[col]>plan.minimum[col]:
			spare=mini(spare,gap)
	expect(need<=spare+1,"closest affordable approximation")

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame
	expect(not app.hot.is_empty(),"reachable screen")
	for key in app.hot:
		var box:Rect2=app.hot[key]
		expect(Rect2(0,0,720,app.h).encloses(box),"safe area "+key)
		expect(app.query(box.get_center())==key,"reachable "+key)
		for other in app.hot:
			if key<other:
				expect(not box.intersects(app.hot[other]),"overlap "+key+" "+other)

func taps(names:Array):
	for key in names:
		if not app.hot.has(key):
			expect(false,"missing "+key+" on "+app.modal)
			return
		var center:Vector2=app.hot[key].get_center()
		app.pointer_action(center,1,1)
		app.pointer_action(center,1,-1)
		await paint()

func interact():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.clock_test=1800000000
	root.add_child(app)
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	app.fit_space(Rect2(0,128,720,1152))
	await paint()
	await taps(["trials","drill_menu"])
	var album=app.plans
	var drill=app.training
	var before:Dictionary=app.profile.p.duplicate(true)
	drill.stage(STEPS)
	await taps(["plans","book_save","book_flip"])
	expect(album.choice(app.profile)==REVERSE and drill.heights==STEPS,"mirror only preview")
	await taps(["book_load"])
	expect(drill.heights==REVERSE and app.modal=="drill_menu","mirror applied")
	await taps(["undo_ranks","ranks4","plans","book_save"])
	expect(album.confirm=="overwrite" and album.choice(app.profile)==STEPS,"overwrite needs confirmation")
	app.go_back()
	await paint()
	expect(app.modal=="plans" and album.confirm=="","back cancels overwrite")
	await taps(["book_save","book_no","book_erase","book_no"])
	expect(album.choice(app.profile)==STEPS,"cancel keeps original")
	await taps(["pick_plan1","book_save","pick_plan2","book_save","book_erase","book_yes"])
	expect(app.profile.p.wall_plans==[Album.pack_shape(STEPS),4096,0],"three separate slots")
	await taps(["pick_plan0","book_save"])
	app.profile.readonly=true
	await taps(["book_yes"])
	expect(album.failure and album.choice(app.profile)==STEPS,"failed save leaves old slot")
	app.profile.readonly=false
	await taps(["pick_plan1","book_load","ranks1","plans","book_save","book_yes"])
	expect(album.choice(app.profile)==Album.FIRST,"confirm overwrite")
	await taps(["pick_plan0","back","back","back"])
	var saved:Dictionary=app.profile.p.duplicate(true)
	saved.wall_plans=[0,0,0]
	expect(app.mode=="home" and app.modal=="" and before==saved,"no rewards or progress from plans")
	app.fit_space(Rect2(0,0,1080,2400))
	await paint()
	await taps(["battle","rampart","multi_wall","plans"])
	var g=app.game
	var plan=app.blueprint
	var data:=Book.snapshot(g).duplicate(true)
	expect(app.hot.has_all(["book_free","book_limit","book_load"]),"three choices")
	await taps(["book_free"])
	expect(plan.quote()==0 and Plan.capacity(plan.proposal)==12,"no extra cost")
	await taps(["undo_wall","plans","book_load","apply_plan"])
	expect(app.modal=="construction" and plan.quote()==48 and plan.proposal==STEPS,"full plan cannot overdraw")
	await taps(["undo_wall","plans","book_limit"])
	expect(plan.proposal==[4,2,3,2,2,1] and plan.quote()==28,"limited to fourteen")
	expect(Book.snapshot(g)==data and g.mana==36,"no transaction yet")
	await taps(["apply_plan"])
	expect(g.mana==8 and g.board.size()==14 and g.board.count(null)==10,"no copied drill soldiers or wallet")
	var slot:int=g.ramp.cells.find(Vector2i(0,3))
	expect(slot>=0 and g.move(0,slot),"test occupied rear")
	var defender=g.board[slot]
	await taps(["start","rampart","multi_wall","plans"])
	var progress:int=g.wave
	var elapsed:float=g.elapsed
	app._process(.12)
	expect(g.elapsed==elapsed and g.wave==progress,"book pauses the game")
	var checkpoint:String=app.profile.p.checkpoint
	await taps(["pick_plan2","book_save","pick_plan0","book_flip","book_load"])
	expect(app.profile.p.checkpoint==checkpoint and checkpoint!="","save doesn't touch live checkpoint")
	expect(plan.proposal==[4,2,2,3,3,4] and plan.quote()==104,"mirror preserves rear")
	await taps(["undo_wall","plans","pick_plan1","book_load"])
	expect(plan.proposal==[4,1,1,1,1,1] and plan.quote()==-28,"refund with protected rear")
	await taps(["apply_plan"])
	slot=g.ramp.cells.find(Vector2i(0,3))
	expect(g.mana==36 and g.board.size()==9 and is_same(g.board[slot],defender),"preserve live guard and refund")
	await taps(["rampart","multi_wall","plans","pick_plan2","book_load","apply_plan"])
	expect(app.modal=="" and g.board.size()==14 and g.mana==8,"saved in battle and loaded")
	app.queue_free()

func run():
	storage()
	shapes()
	await interact()
	print("PLANS ",checks," checks, ",failed," failures")
	quit(int(failed>0))
