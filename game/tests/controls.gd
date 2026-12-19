extends SceneTree
var app
var failures := 0
var count := 0

func expect(ok: bool,msg: String):
	count += 1
	if not ok:
		failures += 1
		push_error(msg)

func tap(key: String):
	app.queue_redraw()
	await process_frame
	await process_frame
	if not app.hot.has(key):
		expect(false,"Missing "+key)
		return
	var p = app.hot[key].get_center()
	app.pointer_action(p,1,1)
	app.pointer_action(p,1,-1)

func keyboard(key: Key):
	var event := InputEventKey.new()
	event.keycode=key
	event.pressed=true
	app._input(event)

func _initialize():
	run.call_deferred()

func run():
	app = load("res://main.tscn").instantiate()
	app.save_file = ""
	root.add_child(app)
	app.ui_seed = 8
	app.audio.enabled=false
	app.set_process(false)
	await tap("guide")
	expect(app.modal=="guide","guide open")
	await tap("evolution")
	expect(app.show_elite,"evolution tab")
	await tap("book1")
	expect(app.book_tab==1,"enemy book")
	await tap("back")
	await tap("map_menu")
	await tap("mission1")
	expect(app.modal=="map" and app.current_stage==0,"unbeaten chapter lock")
	await tap("mission0")
	await tap("market")
	await tap("offer0")
	await tap("cancel_buy")
	expect(app.profile.p.gold==150,"cancel purchase")
	await tap("offer0")
	await tap("buy")
	expect(app.profile.p.gold==215,"gift")
	await tap("offer1")
	await tap("buy")
	await tap("stall2")
	app.queue_redraw()
	await process_frame
	await process_frame
	expect(app.sprites.has("item5") and app.sprites.has("item11"),"medal icons")
	await tap("stall1")
	await tap("carry0")
	expect(app.profile.p.equipped==1 and app.profile.p.items[0]==1,"carry supply")
	await tap("back")
	await tap("workshop")
	await tap("upgrade0")
	expect(app.profile.p.leaders[0]==2 and app.profile.p.gold<150,"paid training")
	await tap("section4")
	await tap("talent1")
	expect(app.profile.p.talent==2,"talent")
	await tap("back")
	await tap("heroes")
	await tap("hero2")
	await tap("auto")
	expect(app.hero==2 and app.auto_skill,"select engineer")
	await tap("back")
	await tap("battle")
	expect(app.game.state=="ready","prep")
	var p=app.rowpos(0)
	var q=app.rowpos(4)
	app.pointer_action(p,0,1)
	app.pointer_action(q,1,1)
	app.pointer_action(p,1,-1)
	app.pointer_action(q,0,0)
	expect(app.dragging and app.selected==0,"drag uses first finger")
	app.pointer_action(q,0,-1)
	expect(app.game.board[4].star==2 and app.game.board[0]==null,"drag merge")
	for pos in [app.rowpos(1),app.rowpos(2)]:
		app.pointer_action(pos,0,1)
		app.pointer_action(pos,0,-1)
	expect(app.game.board[2].kind==1,"tap swap")
	app.game.board[4].star=3
	app.selected=4
	await tap("sell")
	expect(app.modal=="confirm_sell","protect high star")
	await tap("back")
	expect(app.game.board[4].star==3 and app.modal=="","cancel sale")
	app.game.board[4].star=2
	app.selected=-1
	await tap("summon")
	expect(app.game.summons==1,"summon with preview")
	keyboard(KEY_SPACE)
	expect(app.game.state=="live","space starts")
	keyboard(KEY_SPACE)
	expect(app.modal=="pause","space pauses")
	keyboard(KEY_Q)
	expect(app.game.summons==1,"ignore summon in pause")
	keyboard(KEY_SPACE)
	keyboard(KEY_Q)
	expect(app.modal=="" and app.game.summons==2,"space resumes and Q summons")
	keyboard(KEY_TAB)
	expect(app.speed==2,"tab speeds up")
	keyboard(KEY_TAB)
	app.game.spawn(0,0)
	app.game.tactics.energy=100
	keyboard(KEY_E)
	expect(app.game.tactics.uses==1,"E casts hero")
	expect(app.profile.p.equipped==0 and app.profile.p.items[0]==0,"use supply at start")
	await tap("speed")
	expect(app.game.state=="live" and app.speed==2,"start & speed")
	await tap("pause")
	var time=app.game.elapsed
	app._process(1.0)
	expect(app.modal=="pause" and app.game.elapsed==time,"freeze")
	await tap("settings")
	await tap("quality")
	expect(app.quality==0 and Engine.max_fps==30 and app.profile.p.quality==0,"power mode")
	await tap("toggle3")
	expect(not app.show_damage,"feedback toggle")
	await tap("back")
	expect(app.modal=="pause","nested menu back")
	await tap("resume")
	app._process(0.1)
	expect(app.game.elapsed>time,"resume")
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	expect(app.modal=="pause","auto pause")
	await tap("resume")
	app.game.tactics.automatic = false
	app.game.wave=2
	app.game.queue.clear()
	app.game.foes.clear()
	app.game.rest=1.7
	app._process(.08)
	expect(app.modal=="draft","draft opens")
	app.go_back()
	expect(app.modal=="draft","cannot dismiss draft silently")
	await tap("card1")
	expect(app.game.wave==3 and app.modal=="" and app.game.tactics.earned.size()==1,"apply chosen perk")
	await tap("pause")
	await tap("retire")
	expect(app.modal=="confirm_exit","prevent accidental exit")
	await tap("accept")
	expect(app.game==null and app.mode=="home","retire")
	await tap("trials")
	await tap("trial3")
	var daily_bag = app.game.bag.duplicate()
	expect(app.game.kind==3 and app.game.tactics.level==1 and app.game.power_mod==1.0,"daily normalized")
	await tap("pause")
	await tap("retire")
	await tap("trials")
	await tap("trial3")
	expect(app.game.bag==daily_bag,"same daily sequence")
	await tap("pause")
	await tap("retire")
	await tap("trials")
	await tap("trial1")
	await tap("start")
	app.game.wave=4
	await tap("pause")
	await tap("retire")
	expect(app.modal=="outcome" and app.profile.p.best==3,"retirement receipt")
	await tap("trials")
	await tap("trial2")
	expect(app.game.kind==2 and app.game.total==3,"rush mode selected")
	await tap("start")
	app.pending = app.Book.restore(app.profile.p.checkpoint)
	app.modal = "restore"
	app.go_back()
	expect(app.modal=="restore" and app.pending!=null,"checkpoint prompt protected")
	await tap("discard")
	expect(app.modal=="confirm_drop","protect checkpoint")
	await tap("back")
	expect(app.modal=="restore" and not app.profile.p.checkpoint.is_empty(),"drop cancelled")
	await tap("continue")
	expect(app.modal=="pause" and app.game.wave==1 and app.trial==2,"resume paused")
	await tap("retire")
	await tap("accept")
	expect(app.profile.p.checkpoint.is_empty(),"abandon clears checkpoint")
	print("CONTROLS ",count," checks, ",failures," failures")
	quit(int(failures>0))
