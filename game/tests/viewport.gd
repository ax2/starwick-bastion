extends SceneTree

# Exercise touch coordinates before and after Godot's canvas transform.
var checks:=0
var failed:=0
var app
var origin:Vector2
var factor:float
var safe:Rect2

func expect(ok:bool,detail:String):
	checks+=1
	if not ok:
		if failed<10:
			push_error("%s in %s"%[detail,safe])
		failed+=1

func _initialize():
	run.call_deferred()

func paint():
	app.queue_redraw()
	await process_frame
	await process_frame
	expect(not app.hot.is_empty(),"controls missing")
	for key in app.hot:
		var r:Rect2=app.hot[key]
		var actual:=Rect2(origin+r.position*factor,r.size*factor)
		expect(safe.grow(.01).encloses(actual),"outside safe area: "+key)
		expect(app.query(r.get_center())==key,"unreachable: "+key)

func touch(p:Vector2,down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=2
	e.position=origin+p*factor
	e.pressed=down
	app._input(e)

func drag(p:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=2
	e.position=origin+p*factor
	app._input(e)

func tap(key:String):
	if not app.hot.has(key):
		expect(false,"no "+key)
		return
	var p:Vector2=app.hot[key].get_center()
	touch(p,true)
	expect(app.pressed==key,"wrong control "+key)
	touch(p,false)
	await paint()

func resize(screen:Rect2):
	safe=screen
	factor=minf(screen.size.x/720,screen.size.y/1152)
	var height:=minf(1650,screen.size.y/factor)
	origin=screen.get_center()-Vector2(360,height/2)*factor
	app.fit_space(safe)
	expect(is_equal_approx(app.h,height),"logical height")
	expect(app.position.is_equal_approx(origin) and app.scale.is_equal_approx(Vector2.ONE*factor),"canvas placement")
	expect(app.hot.is_empty() and app.pointer_id==-2,"stale input after resize")

func sample(screen:Rect2):
	app.home()
	app.profile.update(app.profile.fresh())
	resize(screen)
	await paint()
	for edge in [Vector2(55,-3),Vector2(721,313),Vector2(482,app.h+6)]:
		touch(edge,true)
		expect(app.pointer_id==-2,"tap outside content ignored")
		touch(edge,false)
	await tap("help")
	touch(app.hot.practice_card0.get_center(),true)
	drag(app.hot.practice_card1.get_center())
	touch(app.hot.practice_card1.get_center(),false)
	expect(app.drill.merges==1,"tutorial after applying menu scale")
	await paint()
	await tap("back")
	await tap("formation")
	await tap("enter_layout")
	for i in range(12):
		var cell:Vector2i=app.Game.Rampart.START[i]
		var post:Rect2=app.hot["station"+str(i)]
		for direction in [Vector2i.RIGHT,Vector2i.DOWN]:
			var neighbour:int=app.Game.Rampart.START.find(cell+direction)
			if neighbour==-1:
				continue
			var id:="station"+str(neighbour)
			var other:Rect2=app.hot[id]
			expect(not post.intersects(other),"overlapping stations")
			var boundary:=other.get_center()
			if direction.x:
				expect(post.end.x==other.position.x,"column gap")
				boundary.x=post.end.x
			else:
				expect(post.end.y==other.position.y,"row gap")
				boundary.y=post.end.y
			expect(app.query(boundary)==id,"ambiguous shared edge")
	var start:Vector2=app.hot.station0.get_center()
	var end:Vector2=app.hot.station4.get_center()
	touch(start,true)
	drag(end)
	expect(app.layout_drag==0 and app.layout_drop==4,"station drag target")
	touch(end,false)
	expect(app.layout.cells[0]==4,"station moved")
	await paint()
	await tap("undo")
	expect(app.layout.cells[0]==0,"revert station move")
	await tap("apply_layout")
	await tap("battle")
	var g=app.game
	expect(g.board.size()==6 and app.wall_height==103,"single row")
	await tap("rampart")
	await tap("multi_wall")
	await tap("fit_budget")
	await tap("cancel_plan")
	expect(g.mana==36 and g.board.size()==6,"cancel plan without mutation")
	var summon:Vector2=app.hot.summon.get_center()
	touch(summon,true)
	drag(app.rowpos(5))
	expect(app.deploying,"summon drag started")
	resize(screen.grow(-2))
	touch(app.rowpos(5),false)
	expect(g.summons==0 and not app.deploying,"resize cancels summon drag")
	resize(screen)
	await paint()
	touch(summon,true)
	drag(app.rowpos(5))
	app._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	touch(app.rowpos(5),false)
	expect(g.summons==0 and not app.deploying,"pause cancels summon drag")
	touch(summon,true)
	drag(app.rowpos(5))
	touch(app.rowpos(5),false)
	expect(g.summons==1 and g.board[5]!=null and g.mana==26,"drop on far right")
	g.mana=1200
	for i in range(18):
		expect(g.expand(i%6),"add guard post")
	expect(app.wall_height==311 and app.board_y>=695,"full deployment")
	for i in range(24):
		g.board[i]=g.new_unit(i%6,1)
	await paint()
	for i in range(24):
		var p:Vector2=app.rowpos(i)
		expect(safe.grow(.01).encloses(Rect2(origin+app.tile(i).position*factor,app.tile(i).size*factor)),"post clipped")
		for at in [p,p+Vector2(46,30),p-Vector2(46,30)]:
			touch(at,true)
			expect(app.drag==i,"guard hit area %d"%i)
			touch(at,false)
			expect(app.selected==i,"wrong guard selected")
			app.selected=-1
	touch(app.rowpos(5),true)
	drag(app.rowpos(23))
	touch(app.rowpos(23),false)
	expect(g.board[5]==null and g.board[23].star==2,"last column to back rank")
	await paint()
	await tap("fold")
	expect(app.folded and app.wall_height==78,"collapsed")
	await tap("open_front")
	await tap("start")
	await tap("pause")
	await tap("resume")
	expect(g.state=="live" and app.modal=="","back to battle")

func run():
	app=load("res://main.tscn").instantiate()
	app.save_file=""
	app.ui_seed=72
	root.add_child(app)
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	for space in [Rect2(0,128,720,1152),Rect2(0,0,720,1280),Rect2(0,85,720,1515),
		Rect2(32,71,660,1182),Rect2(0,0,720,1100),Rect2(12,50,720,1724),Rect2(40,10,980,1020)]:
		await sample(space)
	var previous:Transform2D=app.transform
	app.fit_space(Rect2())
	expect(app.transform==previous,"invalid space skipped")
	app.queue_free()
	print("VIEWPORT ",checks," checks, ",failed," failures")
	quit(int(failed>0))
