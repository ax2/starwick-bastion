extends SceneTree
const Popups=preload("res://ui/damage_popups.gd")
var checks:=0
var errors:=0

func expect(ok:bool,reason:String):
	checks+=1
	if not ok:
		if errors<12:
			push_error(reason)
		errors+=1

func numbers():
	var view=Popups.new()
	for cast in [false,true]:
		for height in [824,947,1280]:
			for goal in [0,305,1059]:
				view.reset(cast)
				for lane in range(3):
					var placed:Array=[]
					for id in range(24):
						var at:Vector2=view.reserve(id,lane,goal,height-32)
						expect(absf(at.x)==56 and at.y>=(220 if cast else 124) and at.y<=height-32,"damage label stays in lane")
						var clear:=true
						for previous in placed:
							if previous.x==at.x and absf(previous.y-at.y)<35:
								clear=false
						expect(clear,"separate simultaneous numbers")
						placed.append(at)
	view.reset(false)
	var e={"amount":6,"lane":2,"id":2,"affinity":-1}
	view.add(e,Vector2(582,410),.25,840,Color.WHITE)
	expect(e.caption=="↓6" and e.pixels==23,"resist label")
	view.reset(true)
	e.amount=515
	e.affinity=1
	view.add(e,Vector2(582,170),.5,840,Color.GOLD)
	expect(e.caption=="515!" and e.pixels==31 and e.tint.a==.75,"coalesced number updates")
	var x:Vector2=e.text_pos-e.metrics
	expect(x.y>=219 and x.x>471 and x.x<693,"avoid warning bar")
	view.reset(false)
	expect(view.entries.is_empty(),"popups do not survive next redraw")
	var point:Vector2=view.reserve(0,0,280,650)
	expect(point==Vector2(-56,280),"full reset")

func _initialize():
	run.call_deferred()

func run():
	numbers()
	var app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=333
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	app.new_battle()
	var b=app.game
	b.mana=1200
	for i in range(12):
		b.expand(i%6)
	for i in range(24):
		b.board[i]=b.new_unit(i%6,1+i%5)
	b.board[21]=b.new_unit(2,3)
	var original=b.board.duplicate(true)
	var start:Vector2=app.rowpos(2)
	var dest:Vector2=app.rowpos(21)
	app.pointer_action(start,0,1)
	app.pointer_action(dest,0,0)
	await process_frame
	await process_frame
	expect(app.dragging and b.board==original and b.merges==0,"preview is free")
	expect(not app.hot.has("sell"),"hide sell while dragging")
	expect(app.hover_copy(2,21)[0]=="合成  4 星" and app.hover_copy(2,21)[1]=="冲击中路","merge and lane preview")
	b.cast_lane=1
	expect(app.hover_copy(2,21)[1]=="打断中路施法","interrupt preview")
	b.cast_lane=-1
	b.blocked[1]=3.0
	expect(app.hover_copy(2,21)[1]=="解除中路封锁","seal preview")
	expect(app.hover_copy(2,2)[0]=="松开取消" and app.hover_copy(2,-1)[0]=="松开取消","cancel cues")
	expect(app.hover_copy(2,14)[0]=="交换位置","non-pair cue")
	app.pointer_action(Vector2(453,600),0,-1)
	expect(b.board==original and app.selected==-1 and not app.dragging,"dropping on road never spends or merges")
	for row in range(4):
		var y:float=app.lane_y(1)+17+app.pitch*(row+.5)
		for x in [249,471]:
			var lane:int=0 if x==249 else 1
			for offset in [-2,-1,0,1,2]:
				var p:=Vector2(x+offset,y)
				var index:int=app.slot_at(p,true)
				expect(app.slot_at(p)==-1,"dead strip cannot summon")
				expect(index>=0 and b.ramp.lane(index)==lane+int(offset>=0) and b.ramp.row(index)==row,"seam snaps to intended side")
	expect(app.slot_at(Vector2(12,dest.y),true)<0,"outside inert")
	# Merge onto the right side of the first seam in the fourth row.
	var seam:=Vector2(251,dest.y)
	var on_seam:int=app.slot_at(seam,true)
	b.board[on_seam]=b.new_unit(2,3)
	app.pointer_action(start,0,1)
	app.pointer_action(seam,0,0)
	app.pointer_action(seam,0,-1)
	expect(b.board[on_seam].star==4 and b.board[2]==null and b.merges==1,"drop matches preview on seam")
	expect(app.hover_copy(0,2)[0]=="移至右路","empty target preview")
	var source:Vector2=app.rowpos(1)
	app.pointer_action(source,0,1)
	app.pointer_action(source+Vector2(12,10),0,0)
	app.pointer_action(source+Vector2(12,10),0,-1)
	expect(not app.dragging and app.selected==1,"small finger jitter selects")
	app.pointer_action(app.rowpos(2),0,1)
	app.pointer_action(app.rowpos(2),0,-1)
	expect(b.board[2]!=null and b.board[1]==null,"two taps still move")
	print("PRESENTATION ",checks," checks, ",errors," failures")
	quit(int(errors>0))
