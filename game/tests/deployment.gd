extends SceneTree

const Game=preload("res://core/battle.gd")
const Plan=Game.Deployment
const Save=preload("res://core/profile.gd")
const Book=preload("res://core/checkpoint.gd")
var checks:=0
var failed:=0
var app

func expect(ok:bool,msg:String):
	checks+=1
	if not ok:
		failed+=1
		if failed<10:
			push_error(msg)

func _initialize():
	run.call_deferred()

func positions():
	var team:Array=Save.Growth.DEFAULTS[2]
	var bag:Array=Game.new(771,0,0,0,team).bag
	var options:=0
	for i in range(12):
		for j in range(12):
			for k in range(12):
				for twin in range(12):
					var slots:=[i,j,k,twin]
					if not Plan.valid(slots):
						continue
					options+=1
					var g=Game.new(771,0,0,0,team,slots)
					var pair:=g.opening_pair()
					expect(g.board.count(null)==8 and g.board[j].kind==team[1] and g.board[k].kind==team[2] and i in pair and twin in pair,"all openings")
					expect(Plan.flip(Plan.flip(slots))==slots and g.bag==bag,"involution and seed")
	expect(options==11880,"12*11*10*9 distinct destinations")
	for preset in Plan.EXAMPLES:
		expect(Plan.valid(preset),"sample placement")
	var model:=Plan.new()
	expect(model.neighbors([7,9,1,10],team)==3,"singer supports every adjacent guard")
	expect(model.neighbors([0,4,1,2],team)==0,"diagonal is not an edge")
	expect(model.neighbors([0,9,7,1],[7,1,2])==2,"two singers count each beneficiary once")
	model.begin(Plan.DEFAULT)
	expect(not model.replace(model.arrange(0,4)) and model.past.is_empty(),"twins ignore swap")
	expect(model.replace(model.arrange(0,1)) and model.cells==[1,0,2,4],"swap")
	model.undo()
	expect(model.cells==Plan.DEFAULT,"undo swap")
	expect(not model.tap(4) and model.tap(11) and model.selected==-1 and model.cells==[0,1,2,11],"tap move")
	for j in range(50):
		model.replace(Plan.flip(model.cells))
	expect(model.past.size()==32,"history bounded")
	for j in range(32):
		model.undo()
	expect(model.past.is_empty() and model.cells==[0,1,2,11],"bounded undo")
	var g=Game.new(10,0,0,0,team,Plan.EXAMPLES[3])
	expect(g.move(11,8) and 8 in g.opening_pair(),"prompt follows player moves")
	g.move(8,2)
	expect(g.opening_pair().is_empty(),"prompt ends after merge")
	g.start()
	var restored=Book.restore(Book.capture(g))
	expect(restored.board==g.board and restored.merges==1 and restored.board[2].star==2,"save resolved state only")

func storage():
	var path:="user://deployment-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var save=Save.new(path)
	var old:Dictionary=save.defaults()
	old.erase("compact_start")
	old.erase("deployments")
	old.gold=299
	old.party=2
	var migrated=save.validate(JSON.parse_string(JSON.stringify(old)))
	var defaults:Array=save.defaults().deployments
	var other:=save.fresh()
	for key in other:
		if other[key] is Array:
			expect(not is_same(other[key],save.p[key]),"independent "+str(key))
	expect(migrated.deployments==defaults and migrated.gold==299 and migrated.party==2,"legacy defaults")
	var all:Array=Plan.EXAMPLES[1]+Plan.EXAMPLES[2]+Plan.EXAMPLES[3]
	expect(save.update({"party":2,"deployments":all}),"persist")
	expect(Save.new(path).p.deployments==all,"round trip")
	for team in range(3):
		for value in [-1,12,"a",null,1.1,true,all[team*4+1]]:
			var corrupt:=all.duplicate()
			corrupt[team*4]=value
			expect(not save.update({"deployments":corrupt}) and save.p.deployments==all,"reject malformed slot")
	for bad in [null,[],[0,1,2,3],all+[4],{},false]:
		expect(not save.update({"deployments":bad}),"reject malformed list")
	expect(Save.new(path).p.deployments==all,"rejected save never published")
	for file in [path,path+".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame

func tap(key:String):
	await paint()
	if not app.hot.has(key):
		expect(false,"missing "+key)
		return
	var point:Vector2=app.hot[key].get_center()
	app.pointer_action(point,1,1)
	app.pointer_action(point,1,-1)

func drag(from:int,to:int):
	await paint()
	var a:Vector2=app.hot["station"+str(from)].get_center()
	var b:Vector2=app.hot["station"+str(to)].get_center() if to>=0 else Vector2(18,110)
	var old:Array=app.layout.cells.duplicate()
	app.pointer_action(a,1,1)
	app.pointer_action(b,1,0)
	await paint()
	expect(app.layout.cells==old and app.layout_drag==from and app.layout_drop==to,"hover previews without publishing")
	app.pointer_action(b,1,-1)
	expect(app.layout_drag==-1 and app.layout_drop==-1,"drag released")

func touch():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.audio.enabled=false
	app.audio.music_on=false
	app.set_process(false)
	app.ui_seed=239
	var initial:Array=app.profile.p.deployments.duplicate()
	await tap("formation")
	await tap("enter_layout")
	await paint()
	for key in app.hot:
		var box:Rect2=app.hot[key]
		expect(box.position.x>=0 and box.position.y>=0 and box.end.x<=720 and box.end.y<=app.h,"control within safe area")
		for other in app.hot:
			if key<other:
				expect(not box.intersects(app.hot[other]),"separate "+key+" and "+other)
	await tap("pattern1")
	await drag(0,-1)
	expect(app.layout.cells==Plan.EXAMPLES[1],"drag out cancels")
	await drag(9,3)
	expect(app.layout.cells==[0,1,2,3],"drag to rear")
	await drag(2,3)
	expect(app.layout.cells==[0,1,3,2],"drag swap")
	await tap("undo")
	await tap("undo")
	expect(app.layout.cells==Plan.EXAMPLES[1],"two undos")
	await tap("keep_layout")
	expect(app.modal=="formation" and app.profile.p.deployments==initial,"local only")
	await tap("party1")
	await tap("enter_layout")
	await tap("pattern2")
	await tap("back")
	await tap("enter_layout")
	expect(app.layout.cells==Plan.DEFAULT,"back discards open draft")
	await tap("station0")
	await tap("station1")
	await tap("station4")
	await tap("station10")
	expect(app.layout.cells==Plan.EXAMPLES[2],"two tap swap and move")
	await tap("keep_layout")
	await tap("party2")
	await tap("enter_layout")
	await tap("pattern3")
	await tap("flip")
	expect(app.layout.cells==Plan.flip(Plan.EXAMPLES[3]),"mirror")
	await tap("undo")
	app.profile.readonly=true
	await tap("apply_layout")
	expect(app.modal=="deployment" and app.profile.p.deployments==initial and app.profile.p.party==0,"failed save is atomic")
	app.profile.readonly=false
	await tap("apply_layout")
	var committed:Array=Plan.EXAMPLES[1]+Plan.EXAMPLES[2]+Plan.EXAMPLES[3]
	expect(app.modal=="" and app.profile.p.party==2 and app.profile.p.deployments==committed,"all drafts saved")
	await tap("formation")
	await tap("default_roster")
	expect(app.deploy_drafts[2]==Plan.DEFAULT,"reset draft")
	await tap("back")
	expect(app.profile.p.deployments==committed,"cancel reset")
	await tap("battle")
	await paint()
	expect(app.game.pair(2,11) and app.game.board[11].kind==5 and app.game.board[0].kind==1 and app.game.board[1].kind==7,"active team and layout in first battle")
	var cells:Array=app.game.board.duplicate(true)
	app.home()
	await tap("formation")
	await tap("pick0")
	await tap("pick1")
	await tap("save_roster")
	await tap("battle")
	expect(app.game.pair(2,11) and app.game.board[11].kind==1 and app.game.board[0].kind==5,"presets follow roster order")
	app.home()
	await tap("trials")
	await tap("trial3")
	expect(app.game.lineup==Game.C.DEFAULT_LINEUP and app.game.pair(0,4),"daily uses fixed layout")
	for mode in [0,1,2,4]:
		app.home()
		app.trial=mode
		app.new_battle()
		expect(app.game.pair(2,11),"apply to mode "+str(mode))
	app.game.state="lost"
	app.done()
	await tap("report")
	await tap("post_team")
	await tap("enter_layout")
	await tap("pattern1")
	await tap("apply_layout")
	expect(app.modal=="outcome" and app.game.pair(2,11),"editing does not rewrite result")
	expect(Plan.extract(app.profile.p.deployments,2)==Plan.EXAMPLES[1] and cells[11].kind==5,"post game preset saved")
	app.queue_free()

func run():
	positions()
	storage()
	await touch()
	print("DEPLOYMENT ",checks," checks, ",failed," failures")
	quit(int(failed>0))
