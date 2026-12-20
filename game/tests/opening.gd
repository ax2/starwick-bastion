extends SceneTree
const Game=preload("res://core/battle.gd")
const Plan=Game.Deployment
const Save=preload("res://core/profile.gd")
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

# Compute expected elevations independently from the wall implementation.
func check_positions(view,team:Array,seats:Array,bag:Array):
	var g=Game.new(231,0,0,0,team,seats,true)
	var high:=[0,0,0]
	var station:=[]
	var rear:=0
	for i in range(seats.size()):
		var pos:Vector2i=Game.Rampart.START[seats[i]]
		high[pos.x>>1]=maxi(high[pos.x>>1],pos.y)
		rear+=pos.y
		var index:int=g.ramp.cells.find(pos)
		expect(index>=0 and g.board[index]!=null and g.board[index].kind==team[Plan.MEMBERS[i]],"placement at original coordinate")
		g.board[index].cd=.8
		station.append(index)
	expect(g.pair(station[0],station[3]) and g.opening_pair().size()==2 and g.bag==bag,"tutorial and summon order")
	expect(g.board.size()==6+rear and g.board.count(null)==2+rear and g.mana==36,"free capacity")
	var leader:Vector2i=Game.Rampart.START[seats[2]]
	var level:int=high[leader.x>>1]-leader.y
	var count:=0
	g.inspire(station[2],false)
	for m in [0,1,3]:
		var other:Vector2i=Game.Rampart.START[seats[m]]
		var neighbor:bool=absi(leader.x-other.x)+absi(level-high[other.x>>1]+other.y)==1
		count+=int(neighbor)
		expect(neighbor==(g.board[station[m]].cd<.8),"actual tempo on stepped wall")
	expect(view.neighbors(seats,team)==count and g.events.size()==count,"preview equals beneficiaries")

func formations():
	var team:Array=Save.Growth.DEFAULTS[2]
	var bag:Array=Game.new(231,0,0,0,team).bag
	var view:=Plan.new()
	view.begin(Plan.DEFAULT,true)
	var n:=0
	for a in range(12):
		for b in range(12):
			for c in range(12):
				for d in range(12):
					var slots:=[a,b,c,d]
					if Plan.valid(slots):
						n+=1
						check_positions(view,team,slots,bag)
	expect(n==11880,"all ordered deployments")
	var unknown:=Game.new(32,0,0,0,team,[-1,0,5,3],true)
	expect(unknown.board.size()==7 and unknown.opening_pair().size()==2,"invalid defaults preserve compact switch")
	expect(view.revise(view.cells,false) and not view.revise(view.cells,false),"no empty undo")
	view.replace(Plan.EXAMPLES[1])
	view.undo()
	expect(view.cells==Plan.DEFAULT and not view.compact,"undo move")
	view.undo()
	expect(view.compact and view.past.is_empty(),"undo mode change")
	var stepped:=[9,2,1,7]
	expect(view.neighbors(stepped,team)==1,"middle front above the lower left lane")
	expect(view.neighbors([9,2,7,1],team)==2,"middle rear reaches lower front")

func disk():
	var path:="user://opening-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var s=Save.new(path)
	var old=s.fresh()
	old.gold=483
	old.party=2
	old.erase("compact_start")
	var legacy=s.validate(JSON.parse_string(JSON.stringify(old)))
	expect(legacy.compact_start==[0,0,0] and legacy.gold==483 and legacy.party==2,"legacy saves stay wide")
	var modes:=[1,0,1]
	expect(s.update({"compact_start":modes}),"write")
	expect(Save.new(path).p.compact_start==modes,"disk reload")
	for bad in [[0,2,1],[0,-1,0],[1,0,1.2],[1,true,0],[],false,[1],null,[1,1,0,0],["1",0,1]]:
		expect(not s.update({"compact_start":bad}) and s.p.compact_start==modes,"reject invalid values")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{")
	file.close()
	var recovered=Save.new(path)
	expect(recovered.recovered and recovered.p.compact_start==modes,"recover from backup")
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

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

func input():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=230
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	for key in ["formation","enter_layout","slim_start","pattern2","undo"]:
		await tap(key)
	expect(app.layout.compact and app.layout.cells==Plan.DEFAULT,"undo first change in place")
	await tap("undo")
	expect(not app.layout.compact and app.layout.past.is_empty(),"undo compact")
	await tap("slim_start")
	await tap("back")
	await tap("enter_layout")
	expect(not app.layout.compact and app.size_drafts==[0,0,0],"cancel single edit")
	for key in ["slim_start","pattern2","keep_layout","party1","enter_layout","slim_start","wide_start","keep_layout","party2","enter_layout","slim_start"]:
		await tap(key)
	expect(app.profile.p.compact_start==[0,0,0] and app.size_drafts==[1,0,0] and app.layout.compact,"kept team drafts only")
	await paint()
	var src:Vector2=app.hot.station4.get_center()
	var dst:Vector2=app.hot.station10.get_center()
	app.pointer_action(src,1,1)
	app.pointer_action(dst,1,0)
	await paint()
	expect(app.layout_drop==10 and app.layout.cells==Plan.DEFAULT and app.profile.p.compact_start==[0,0,0],"preview only")
	app.pointer_action(dst,1,-1)
	expect(app.layout.cells==[0,1,2,10],"move twin")
	await tap("station10")
	await tap("station7")
	expect(app.layout.cells==[0,1,2,7],"deploy at unused rear")
	app.profile.readonly=true
	await tap("apply_layout")
	expect(app.modal=="deployment" and app.profile.p.compact_start==[0,0,0],"atomic failure")
	app.profile.readonly=false
	await tap("apply_layout")
	var modes:=[1,0,1]
	expect(app.modal=="" and app.profile.p.compact_start==modes,"applied team modes")
	for key in ["formation","default_roster"]:
		await tap(key)
	expect(app.size_drafts==[1,0,0],"reset only one team")
	await tap("back")
	expect(app.profile.p.compact_start==modes and app.profile.p.party==2,"cancel reset")
	for mode in [0,1,2,3,4]:
		app.home()
		app.trial=mode
		app.new_battle()
		var g=app.game
		if mode==3:
			expect(g.board.size()==12 and g.pair(0,4) and g.lineup==Game.C.DEFAULT_LINEUP,"fixed daily")
		else:
			expect(g.board.size()==7 and g.opening_pair().size()==2 and g.ramp.heights==[1,1,2,1,1,1],"apply compact team "+str(mode))
		g.start()
		var restored=Book.restore(Book.capture(g))
		expect(restored!=null and restored.board==g.board and restored.ramp.cells==g.ramp.cells,"snapshot by actual positions")
	app.home()
	for key in ["formation","party0","enter_layout","keep_layout","save_roster","battle"]:
		await tap(key)
	expect(app.game.board.size()==6 and app.game.mana==36,"first party front")
	app.game.expand(0)
	var cells:Array=app.game.ramp.cells.duplicate()
	app.game.state="lost"
	app.done()
	for key in ["report","post_team","enter_layout","wide_start","apply_layout"]:
		await tap(key)
	expect(app.game.ramp.cells==cells and app.profile.p.compact_start==[0,0,1],"post game edits future only")
	app.home()
	app.new_battle()
	expect(app.game.board.size()==12 and app.game.ramp.withdrawn==0,"first party wide after change")
	app.queue_free()

func run():
	formations()
	disk()
	await input()
	print("OPENING ",checks," checks, ",failed," failures")
	quit(int(failed>0))
