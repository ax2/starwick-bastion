extends SceneTree
const Bot = preload("res://tests/player.gd")
var app
var target: String

func _initialize():
	check.call_deferred()

func save_frame(id: String):
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic = root.get_texture().get_image()
	var code = pic.save_png(target.path_join(id+".png"))
	if code != OK:
		push_error("Capture failed: "+id)
	print("FRAME ",id," ",pic.get_size())

func check():
	target = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(target)
	app = load("res://main.tscn").instantiate()
	app.save_file = ""
	app.clock_test = 1800000000
	root.add_child(app)
	# Keep the original two-row coordinates for this regression scenario.
	app.profile.update(app.profile.defaults())
	app.ui_seed = 8
	app.set_process(false)
	app.audio.enabled = false
	app.audio.music_on = false
	app.audio.score("dawn")
	if "--cutout" in OS.get_cmdline_user_args():
		app.fit_space(Rect2(0,128,720,1152))
	if "--plans" in OS.get_cmdline_user_args():
		await plans_case()
		quit()
		return
	if "--stroke" in OS.get_cmdline_user_args():
		await stroke_case()
		quit()
		return
	if "--exercise" in OS.get_cmdline_user_args():
		await drill_case()
		quit()
		return
	if "--tray" in OS.get_cmdline_user_args():
		await capacity_run()
		await tray_case()
		quit()
		return
	if "--sight" in OS.get_cmdline_user_args():
		await sight_case()
		quit()
		return
	await save_frame("home")
	app.dispatch("help")
	await save_frame("practice")
	app.dispatch("practice_card0")
	app.dispatch("practice_card1")
	app._process(.23)
	await save_frame("lesson_merge")
	app.dispatch("practice_call")
	app._process(.58)
	await save_frame("lesson_done")
	for page in [1,2,3]:
		app.dispatch("manual_tab"+str(page))
		await save_frame("lesson"+str(page))
	app.dispatch("back")
	app.dispatch("voyage")
	await save_frame("voyage")
	app.dispatch("scout2")
	await save_frame("scout")
	app.dispatch("back")
	app.dispatch("settings")
	await save_frame("settings")
	app.dispatch("credits")
	await save_frame("credits")
	app.dispatch("key_art")
	await save_frame("dawn")
	app.dispatch("back")
	app.dispatch("back")
	app.dispatch("back")
	app.dispatch("market")
	await save_frame("market")
	app.dispatch("offer1")
	await save_frame("purchase")
	app.dispatch("cancel_buy")
	app.dispatch("stall1")
	await save_frame("inventory")
	app.dispatch("stall2")
	await save_frame("medals")
	app.dispatch("back")
	app.dispatch("workshop")
	await save_frame("workshop")
	app.dispatch("section3")
	await save_frame("gear")
	app.dispatch("back")
	app.dispatch("battle")
	await save_frame("ready")
	app.dispatch("start")
	for i in range(115):
		app._process(1.0/30)
	await save_frame("fight")
	if app.game.foes:
		var f = app.game.foes[0]
		var location = app.track(f.lane,f.p)
		app.pointer_action(location,1,1)
		app.pointer_action(location,1,-1)
		await save_frame("target")
		app.game.focus_id = -1
	app.pending = app.Book.restore(app.profile.p.checkpoint)
	app.modal = "restore"
	await save_frame("restore")
	app.dispatch("discard")
	await save_frame("confirm_drop")
	app.dispatch("back")
	app.modal = ""
	app.pending = null
	app.game.move(4,0)
	app._process(.02)
	for i in range(5):
		app._process(.03)
	await save_frame("merge")
	app.dispatch("pause")
	await save_frame("paused")
	app.dispatch("guide")
	await save_frame("guide")
	app.dispatch("evolution")
	await save_frame("elite")
	app.dispatch("back")
	app.dispatch("resume")
	for i in range(3000):
		if app.modal=="draft":
			if app.game.wave==2:
				await save_frame("draft")
			app.dispatch("card0")
		if i%75==0:
			if not app.game.summon():
				for a in range(app.game.board.size()):
					for b in range(app.game.board.size()):
						if app.game.pair(a,b):
							app.game.move(a,b)
		app._process(1.0/30)
		if app.modal=="outcome":
			break
	await save_frame("outcome")
	app.dispatch("report")
	await save_frame("damage")
	app.dispatch("report_tab1")
	await save_frame("perks")
	app.dispatch("report_tab2")
	await save_frame("lanes")
	app.dispatch("back")
	app.dispatch("map")
	await save_frame("map")
	app.dispatch("home")
	app.dispatch("heroes")
	await save_frame("heroes")
	app.dispatch("back")
	app.dispatch("next")
	app.dispatch("battle")
	await save_frame("ice")
	app.dispatch("home")
	app.dispatch("next")
	app.ui_seed = 1
	app.dispatch("battle")
	app.dispatch("start")
	for i in range(4800):
		if app.modal=="draft":
			app.dispatch("card0")
		if app.game.tactics.energy>=100 and app.game.tactics.uses==0 and app.game.foes.size()>=4:
			app.dispatch("skill")
			app._process(0.12)
			app._process(0.12)
			await save_frame("hero_skill")
		if i%28==0:
			Bot.act(app.game)
		app._process(1.0/30)
		if app.game.cast_lane>=0:
			await save_frame("warning")
			break
		if app.game.state=="lost":
			break
	app.open_info("guide")
	app.book_tab=3
	await save_frame("reactions")
	app.home()
	app.dispatch("trials")
	await save_frame("trials")
	app.dispatch("trial3")
	await save_frame("daily")
	app.home()
	app.dispatch("trials")
	app.dispatch("trial1")
	app.dispatch("start")
	for frame in range(4800):
		if app.modal=="draft":
			app.dispatch("card0")
		if frame%31==0:
			Bot.act(app.game)
		app._process(1.0/30.0)
		if app.game.wave>=6 and app.game.foes.size()>=4:
			await save_frame("night")
			app.dispatch("pause")
			app.dispatch("retire")
			await save_frame("retreat")
			break
	app.home()
	app.ui_seed=15
	app.dispatch("voyage")
	app.dispatch("trial4")
	app.game.tactics.automatic=true
	await save_frame("vready")
	app.dispatch("start")
	for frame in range(10000):
		if app.modal=="route":
			await save_frame("route"+str(app.game.wave))
			app.dispatch("isle0" if app.game.wave==4 else "isle1")
		if app.modal=="draft":
			app.dispatch("card0")
		if frame%35==0:
			Bot.act(app.game)
		app._process(1.0/30.0)
		if app.modal=="outcome":
			await save_frame("voyage_end")
			app.dispatch("report")
			app.dispatch("report_tab1")
			await save_frame("journey")
			app.dispatch("back")
			print("Voyage win ",app.profile.p.voyage_clear," stars ",app.profile.stars()," route ",app.game.routes)
			break
	if app.modal!="outcome" or app.profile.p.voyage_clear!=1:
		push_error("The fixed voyage failed to reach the final boss")
	else:
		app.dispatch("voyage")
		await save_frame("next_depth")
	await effects_fixture()
	await star_fixture()
	await desert_run()
	await formation_check()
	await defense_case()
	await oath_case()
	await mark_case()
	await linked_case()
	await rampart_case()
	await ambush_case()
	await deployment_case()
	await dispatch_case()
	await construction_case()
	await compact_case()
	await party_wall_case()
	await reinforce_case()
	await sight_case()
	await tray_case()
	await drill_case()
	await stroke_case()
	await plans_case()
	quit()

func plans_case():
	app.home()
	app.profile.update(app.profile.fresh())
	app.select_stage(0)
	app.hero=0
	app.training=load("res://ui/drill_view.gd").new()
	app.dispatch("trials")
	app.dispatch("drill_menu")
	app.training.stage([4,3,3,2,2,1])
	await save_frame("book_menu")
	app.dispatch("plans")
	await save_frame("book_empty")
	app.dispatch("book_save")
	await save_frame("book_saved")
	app.dispatch("book_flip")
	await save_frame("book_flip")
	app.dispatch("book_load")
	await save_frame("book_mirror")
	app.training.stage([4,4,1,1,1,1])
	app.dispatch("plans")
	app.dispatch("pick_plan1")
	app.dispatch("book_save")
	app.dispatch("back")
	app.dispatch("ranks4")
	app.dispatch("plans")
	app.dispatch("pick_plan2")
	app.dispatch("book_save")
	await save_frame("book_slots")
	app.dispatch("pick_plan0")
	app.dispatch("book_save")
	await save_frame("book_replace")
	app.dispatch("book_no")
	app.dispatch("book_erase")
	await save_frame("book_erase")
	app.dispatch("back")
	app.dispatch("back")
	app.dispatch("back")
	app.dispatch("back")
	app.dispatch("battle")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	await save_frame("book_entry")
	app.dispatch("plans")
	await save_frame("book_budget")
	app.dispatch("book_free")
	await save_frame("book_free")
	app.dispatch("undo_wall")
	app.dispatch("plans")
	app.dispatch("book_load")
	await save_frame("book_short")
	app.dispatch("undo_wall")
	app.dispatch("plans")
	app.dispatch("pick_plan2")
	await save_frame("book_full")
	app.dispatch("pick_plan0")
	app.dispatch("book_limit")
	await save_frame("book_limited")
	app.dispatch("apply_plan")
	app._process(.23)
	await save_frame("book_play")
	if app.game.mana!=8 or app.game.board.size()!=14:
		push_error("Limited preview wasn't applied")
	var slot:int=app.game.ramp.cells.find(Vector2i(0,3))
	if slot<0 or not app.game.move(0,slot):
		push_error("Fourth row missing")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	app.dispatch("plans")
	await save_frame("book_priced")
	app.dispatch("book_flip")
	await save_frame("book_floors")

func draw_heights(key:String,first:int,last:int,id:String):
	var r:Rect2=app.hot[key]
	var step:=r.size/Vector2(6,4)
	var a:=r.position+Vector2(.5,first-.5)*step
	var b:=r.position+Vector2(5.5,last-.5)*step
	app.pointer_action(a,2,1)
	app.pointer_action(b,2,0)
	await save_frame(id)
	app.pointer_action(b,2,-1)
	await process_frame
	await process_frame

func stroke_case():
	app.home()
	app.profile.update(app.profile.fresh())
	app.select_stage(0)
	app.hero=0
	app.training=load("res://ui/drill_view.gd").new()
	app.dispatch("trials")
	app.dispatch("drill_menu")
	await save_frame("stroke_ready")
	await draw_heights("stroke_drill",4,1,"stroke_drill")
	await save_frame("stroke_after")
	if app.training.heights!=[4,3,3,2,2,1]:
		push_error("Intermediate drill columns")
	app.dispatch("undo_ranks")
	if app.training.count()!=24:
		push_error("Undo failed")
	app.dispatch("back")
	app.dispatch("back")
	app.dispatch("battle")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	await save_frame("stroke_wall")
	await draw_heights("stroke_wall",1,4,"stroke_price")
	await save_frame("stroke_short")
	app.dispatch("undo_wall")
	await process_frame
	await process_frame
	await draw_heights("stroke_wall",1,3,"stroke_free")
	app.dispatch("apply_plan")
	app._process(.22)
	await save_frame("stroke_final")
	if app.game.ramp.heights!=[1,1,2,2,3,3] or app.game.mana!=36:
		push_error("Wrong free build")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	await process_frame
	await process_frame
	await draw_heights("stroke_wall",2,2,"stroke_balance")

func drill_case():
	app.home()
	app.profile.update(app.profile.fresh())
	app.current_stage=0
	app.region=0
	app.hero=0
	app.auto_skill=false
	app.dispatch("trials")
	await save_frame("drill_entry")
	app.dispatch("drill_menu")
	await save_frame("drill_full")
	app.dispatch("ranks1")
	await save_frame("drill_six")
	for key in ["deeper0","deeper0","deeper1","deeper2","deeper4","deeper4","deeper4","course1","pressure2"]:
		app.dispatch(key)
	await save_frame("drill_steps")
	app.dispatch("rehearse")
	await save_frame("drill_board")
	app.dispatch("start")
	for i in range(230):
		app._process(1.0/30)
	await save_frame("drill_play")
	app.dispatch("pause")
	await save_frame("drill_pause")
	app.dispatch("drill_menu")
	app.dispatch("course2")
	app.dispatch("pressure1")
	app.dispatch("ranks4")
	await save_frame("drill_dragon")
	app.dispatch("rehearse")
	app.dispatch("start")
	for i in range(2160):
		app._process(1.0/30)
		if app.game.cast_lane>=0:
			await save_frame("drill_breath")
			break
	await drill_end()
	await save_frame("drill_first")
	app.dispatch("report")
	await save_frame("drill_report")
	app.dispatch("back")
	app.dispatch("drill_menu")
	app.dispatch("ranks3")
	app.dispatch("rehearse")
	app.dispatch("start")
	var swiped:=false
	for i in range(2160):
		app._process(1.0/30)
		if app.modal=="outcome":
			break
		var lane:int=app.game.cast_lane
		if lane>=0:
			if not app.folded:
				app.dispatch("fold")
				await process_frame
				await process_frame
			await pull(lane)
			if not app.merge_tray.choices.is_empty():
				var p:Vector2=app.merge_tray.rect(0,app.board_y).get_center()
				app.pointer_action(p,6,0)
				await process_frame
				await process_frame
				if not swiped:
					await save_frame("drill_counter")
					swiped=true
				app.pointer_action(p,6,-1)
			else:
				app.pointer_action(app.pin,6,-1)
	if app.modal!="outcome" or app.training.previous.is_empty() or not swiped:
		push_error("Missing drill comparison")
	await save_frame("drill_result")
	app.dispatch("drill_menu")
	app.dispatch("course3")
	app.dispatch("ranks1")
	app.dispatch("pressure3")
	await save_frame("drill_sand")
	app.dispatch("rehearse")
	app.dispatch("start")
	for i in range(105):
		app._process(1.0/30)
	await save_frame("drill_rift")
	await drill_end()
	await save_frame("drill_lost")

func drill_end():
	for i in range(2160):
		if app.modal=="outcome":
			return
		app._process(1.0/30)
	push_error("Drill never ended")

func pull(lane:int):
	var p:=Vector2(app.lane_x(lane),app.board_y+40)
	app.pointer_action(p,6,1)
	app.pointer_action(p-Vector2(0,55),6,0)
	await process_frame
	await process_frame

func tray_case():
	app.home()
	app.profile.update(app.profile.fresh())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=426
	app.auto_skill=false
	app.dispatch("battle")
	app.dispatch("start")
	for n in range(125):
		app._process(1.0/30)
	app.dispatch("fold")
	await save_frame("tray_slim")
	await pull(2)
	await save_frame("tray_empty")
	app.pointer_action(app.pin,6,-1)
	await pull(0)
	var choice:Vector2=app.merge_tray.rect(0,app.board_y).get_center()
	app.pointer_action(choice,6,0)
	await save_frame("tray_preview")
	app.pointer_action(choice,6,-1)
	app._process(.13)
	await save_frame("tray_merged")
	if app.game.merges!=1 or not app.folded:
		push_error("Slide to merge did not work")
	# Fixed encounter for the last chapter. Resolve the seal with the regular board.
	app.new_battle()
	app.game=app.Game.new(42,3,0,4)
	app.dispatch("start")
	app.dispatch("fold")
	for i in range(95):
		app._process(1.0/30)
	await save_frame("tray_rift")
	await pull(0)
	choice=app.merge_tray.rect(0,app.board_y).get_center()
	app.pointer_action(choice,6,0)
	await save_frame("tray_seal")
	app.pointer_action(choice,6,-1)
	app._process(.13)
	await save_frame("tray_sealed")
	if app.game.ambush.sealed!=1 or not app.folded:
		push_error("Compact slide missed the ambush")
	# Source lane with one defender. Warn before the player leaves it empty.
	app.fx.clear()
	app.game.board.fill(null)
	app.game.board[2]=app.game.new_unit(3,2)
	app.game.board[4]=app.game.new_unit(3,2)
	app.game.board[0]=app.game.new_unit(4,1)
	await save_frame("tray_lonely")
	await pull(1)
	app.pointer_action(app.merge_tray.rect(0,app.board_y).get_center(),6,0)
	await save_frame("tray_caution")
	app.pointer_action(app.pin,6,-1)

func sight_case():
	app.home()
	app.profile.update(app.profile.fresh())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=472
	app.auto_skill=false
	app.dispatch("battle")
	var b=app.game
	app.selected=0
	await save_frame("aim_front")
	app.selected=-1
	app.dispatch("start")
	for n in range(176):
		app._process(1.0/30)
	app.selected=0
	await save_frame("aim_play")
	app.selected=-1
	# Fixed-position comparison for the same guard, on a stepped wall.
	b.foes.clear()
	app.fx.clear()
	for col in [0,0,0]:
		b.expand(col)
	b.move(4,8)
	var foe=b.spawn(2,0,255)
	b.spawn(3,0,62)
	b.spawn(1,1,605)
	b.spawn(0,2,689)
	app.selected=0
	await save_frame("aim_first")
	app.selected=8
	await save_frame("aim_rear")
	var src:Vector2=app.rowpos(8)
	var dst:Vector2=app.rowpos(5)
	app.pointer_action(src,1,1)
	app.pointer_action(dst,1,0)
	await save_frame("aim_move")
	dst=app.rowpos(1)
	app.pointer_action(dst,1,0)
	await save_frame("aim_swap")
	dst=app.rowpos(0)
	app.pointer_action(dst,1,0)
	await save_frame("aim_merge")
	app.pointer_action(Vector2(10,425),1,-1)
	app.selected=0
	b.tactics.earned.append(3)
	await save_frame("aim_aid")
	b.oaths=app.Game.Pacts.LONELY
	await save_frame("aim_oath")
	b.board[0].star=5
	await save_frame("aim_five")
	b.blocked[0]=2.8
	await save_frame("aim_block")
	b.blocked[0]=0
	b.focus(foe.id)
	await save_frame("aim_focus")
	b.focus(foe.id)
	app.selected=-1
	var p:Vector2=app.rowpos(3)
	await aim_call(app.hot.summon.get_center(),p,"aim_summon")


func reinforce_case():
	app.home()
	app.profile.update(app.profile.fresh())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=32
	app.auto_skill=false
	app.dispatch("battle")
	var b=app.game
	await save_frame("new_front")
	if b.board.size()!=6 or b.mana!=36 or b.opening_pair().size()!=2:
		push_error("Unexpected first launch")
	app.dispatch("summon")
	app.dispatch("summon")
	app._process(.2)
	await save_frame("new_full")
	var src:Vector2=app.hot.summon.get_center()
	var side:Vector2=app.relief_zone(2).get_center()
	await aim_call(src,side,"reinforce_right")
	await save_frame("reinforced")
	if b.board.size()!=7 or b.mana!=6 or b.ramp.lane(6)!=2:
		push_error("Incorrect reinforcement")
	await aim_call(src,app.relief_zone(0).get_center(),"reinforce_short")
	app.dispatch("start")
	for k in range(157):
		app._process(1.0/30)
	await save_frame("reinforce_play")
	app.dispatch("fold")
	await save_frame("reinforce_bar")
	await aim_call(src,app.receive_zone(0).get_center(),"reinforce_fold")
	await save_frame("reinforce_added")
	app.dispatch("open_front")
	await save_frame("reinforce_open")
	if b.board.size()!=8 or b.ramp.lane(7)!=0:
		push_error("Missed folded reinforcement")
	for k in range(100):
		app._process(1.0/30)
	await aim_call(src,app.gap_area(5).get_center(),"reinforce_gap")
	await save_frame("reinforce_exact")
	if b.board.size()!=9 or b.ramp.cells[8]!=Vector2i(5,1):
		push_error("Missed free shortcut")

func party_wall_case():
	app.home()
	app.profile.update(app.profile.defaults())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=108
	app.dispatch("formation")
	app.dispatch("enter_layout")
	app.dispatch("slim_start")
	await save_frame("lean_opening")
	app.dispatch("pattern2")
	await save_frame("lean_front")
	app.dispatch("keep_layout")
	await save_frame("lean_roster")
	app.dispatch("save_roster")
	app.dispatch("battle")
	await save_frame("lean_ready")
	if app.game.board.size()!=6 or app.game.mana!=36:
		push_error("Compact preset failed to start")
	app.home()
	app.dispatch("formation")
	app.dispatch("party2")
	app.dispatch("enter_layout")
	app.dispatch("slim_start")
	app.dispatch("station0")
	app.dispatch("station9")
	app.dispatch("station2")
	app.dispatch("station1")
	app.dispatch("station4")
	app.dispatch("station7")
	await save_frame("lean_link")
	var a:Vector2=app.hot.station7.get_center()
	var b:Vector2=app.hot.station10.get_center()
	app.pointer_action(a,1,1)
	app.pointer_action(b,1,0)
	await save_frame("lean_shift")
	app.pointer_action(b,1,-1)
	await save_frame("lean_all")
	app.dispatch("undo")
	app.dispatch("apply_layout")
	app.dispatch("battle")
	await save_frame("lean_team")
	app.selected=app.game.ramp.cells.find(Vector2i(2,0))
	await save_frame("lean_buff")
	if app.game.board.size()!=7 or app.profile.p.compact_start!=[1,0,1]:
		push_error("Both party drafts were not saved")

func compact_case():
	app.home()
	app.profile.update(app.profile.defaults())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=223
	app.auto_skill=false
	app.dispatch("battle")
	var b=app.game
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	app.dispatch("compact_wall")
	await save_frame("compact_plan")
	app.dispatch("apply_plan")
	app._process(.18)
	app.tip_time=0
	await save_frame("compact7")
	if b.board.size()!=7 or not b.move(b.ramp.cells.find(Vector2i(3,1)),b.ramp.cells.find(Vector2i(3,0))):
		push_error("Cannot change rows")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	app.dispatch("compact_wall")
	app.dispatch("apply_plan")
	app._process(.18)
	app.tip_time=0
	await save_frame("compact6")
	if b.board.size()!=6 or b.mana!=36 or app.wall_height!=103:
		push_error("Cannot minimize front")
	app.dispatch("rampart")
	app.dispatch("grow_col0")
	await save_frame("free_slot")
	app.dispatch("back")
	app.dispatch("start")
	for n in range(135):
		app._process(1.0/30)
	await save_frame("compact_live")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	for col in [0,0,0,1,1,1]:
		app.dispatch("raise_wall"+str(col))
	await save_frame("free_stack")
	var mana:int=b.mana
	app.dispatch("apply_plan")
	app._process(.12)
	app.tip_time=0
	await save_frame("flex12")
	if b.board.size()!=12 or b.mana!=mana or b.ramp.heights!=[4,4,1,1,1,1]:
		push_error("Free stacking failed")
	app.dispatch("summon")
	app._process(.25)
	await save_frame("stack_summon")

func construction_case():
	app.home()
	app.profile.update(app.profile.defaults())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=223
	app.dispatch("battle")
	app.dispatch("rampart")
	await save_frame("multi_entry")
	app.dispatch("multi_wall")
	await save_frame("multi_begin")
	app.dispatch("fit_budget")
	await save_frame("multi_fit")
	app.dispatch("reset_wall")
	app.dispatch("raise_wall1")
	app.dispatch("raise_wall4")
	await save_frame("multi_spend")
	app.dispatch("raise_wall4")
	await save_frame("multi_short")
	app.dispatch("undo_wall")
	app.dispatch("apply_plan")
	app._process(.18)
	await save_frame("multi_built")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	app.dispatch("trim_wall1")
	app.dispatch("raise_wall2")
	await save_frame("multi_move")
	app.dispatch("apply_plan")
	app.dispatch("rampart")
	app.dispatch("multi_wall")
	app.dispatch("return_all")
	await save_frame("multi_refund")
	app.dispatch("apply_plan")
	app._process(.18)
	await save_frame("multi_returned")
	if app.game.mana!=36 or app.game.board.size()!=12:
		push_error("Unexpected wall balance")

func aim_call(src:Vector2,dst:Vector2,key:String):
	app.pointer_action(src,1,1)
	app.pointer_action(dst,1,0)
	if not app.deploying:
		push_error("missed aimed summon "+key)
	await save_frame(key)
	app.pointer_action(dst,1,-1)
	app._process(.16)

func dispatch_case():
	app.home()
	app.profile.update(app.profile.defaults())
	app.select_stage(0)
	app.hero=2
	app.ui_seed=1
	app.auto_skill=true
	app.dispatch("trials")
	app.dispatch("trial1")
	app.dispatch("start")
	for n in range(133):
		app._process(1.0/30)
	await save_frame("summon_pull")
	var src:Vector2=app.hot.summon.get_center()
	await aim_call(src,app.rowpos(2),"summon_busy")
	await aim_call(src,app.rowpos(9),"summon_on_wall")
	await save_frame("summon_landed")
	app.dispatch("fold")
	await save_frame("summon_folded")
	await aim_call(src,app.rowpos(8),"summon_lane")
	await save_frame("summon_garrison")
	for k in [5,8]:
		if not app.game.summon(k):
			push_error("missing vacancy")
	await aim_call(src,app.rowpos(2),"summon_full_lane")
	await aim_call(src,app.rowpos(0),"summon_left")
	await aim_call(src,app.rowpos(1),"summon_short")
	await aim_call(src,Vector2(360,app.board_y-321),"summon_cancel")
	app.dispatch("open_front")
	await save_frame("summon_unfold")
	await capacity_run()

func capacity_run():
	# Same starting roster, costs and income as a new player. The policy
	# acts once a second and buys wall cells instead of merging.
	app.home()
	app.profile.update(app.profile.fresh())
	app.select_stage(0)
	app.hero=2
	app.ui_seed=1
	app.auto_skill=true
	app.dispatch("trials")
	app.dispatch("trial1")
	app.dispatch("start")
	var b=app.game
	var full:=false
	for n in range(18000):
		if app.modal=="draft":
			var best:int=b.tactics.offered.find(5)
			if best<0:
				best=b.tactics.offered.find(1)
			app.dispatch("card"+str(maxi(best,0)))
		if b.state!="live":
			break
		if n%30==0 and not full:
			if b.board.has(null) or b.board.size()<12:
				if b.mana>=b.price():
					app.dispatch("summon")
			elif b.mana>=b.ramp.price() and b.board.size()<24:
				app.dispatch("rampart")
				app.dispatch("grow_col"+str(b.board.size()%6))
				app.dispatch("build_cell")
			if b.board.size()==24 and not b.board.has(null):
				full=true
				print("FULL wave=",b.wave," kills=",b.kills," spent_calls=",b.summons," remaining=",b.mana)
		app._process(1.0/30)
		if full and b.foes.size()>=5 and app.intro<=0 and app.tip_time==0 and not app.fx.any(func(e):return e.type=="hero"):
			await save_frame("real_24")
			app.dispatch("fold")
			await save_frame("real_24_fold")
			await pull(1)
			if app.merge_tray.choices.size()<1:
				push_error("No compact options on full board")
				return
			await save_frame("tray_full")
			app.pointer_action(app.merge_tray.rect(0,app.board_y).get_center(),6,0)
			await save_frame("tray_target")
			app.pointer_action(app.pin,6,-1)
			if b.merges!=0 or not app.folded:
				push_error("Cancelled gesture changed the board")
			app.dispatch("open_front")
			app.dispatch("rampart")
			await save_frame("real_24_menu")
			return
	push_error("24-person playthrough did not reach the expected scene")

func deployment_case():
	app.home()
	app.profile.update(app.profile.defaults())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=72
	app.dispatch("formation")
	app.dispatch("party2")
	app.dispatch("enter_layout")
	await save_frame("placement")
	app.dispatch("pattern3")
	await save_frame("placement_right")
	var p:Vector2=app.hot.station1.get_center()
	var dest:Vector2=app.hot.station10.get_center()
	app.pointer_action(p,1,1)
	app.pointer_action(dest,1,0)
	await save_frame("placement_drag")
	app.pointer_action(dest,1,-1)
	await save_frame("placement_moved")
	app.dispatch("station0")
	app.dispatch("station10")
	await save_frame("placement_swap")
	app.dispatch("undo")
	app.dispatch("keep_layout")
	await save_frame("placement_draft")
	app.dispatch("save_roster")
	app.dispatch("battle")
	await save_frame("placement_ready")
	app.dispatch("start")
	for i in range(123):
		app._process(1.0/30)
	await save_frame("placement_live")
	app.home()
	app.select_stage(15)
	app.dispatch("formation")
	app.dispatch("enter_layout")
	app.dispatch("flip")
	await save_frame("placement_flip")
	app.dispatch("station0")
	app.dispatch("station7")
	await save_frame("placement_support")
	app.dispatch("station2")
	app.dispatch("station4")
	await save_frame("placement_gap")

func ambush_case():
	app.home()
	app.profile.update(app.profile.defaults())
	var stars=app.profile.p.stars.duplicate()
	stars[18]=2
	app.profile.update({"stars":stars})
	app.select_stage(19)
	app.hero=0
	app.ui_seed=292
	app.dispatch("battle")
	await save_frame("sand_ready")
	app.dispatch("summon")
	app.dispatch("summon")
	app.dispatch("start")
	for i in range(71):
		app._process(1.0/30)
	await save_frame("rift")
	app.dispatch("fold")
	await save_frame("rift_compact")
	app.dispatch("open_front")
	app.pointer_action(app.rowpos(4),1,1)
	app.pointer_action(app.rowpos(0),1,0)
	await save_frame("rift_preview")
	app.pointer_action(app.rowpos(0),1,-1)
	app._process(.11)
	await save_frame("sealed")
	app.dispatch("pause")
	app.dispatch("report")
	app.dispatch("report_tab2")
	await save_frame("rift_report")
	app.home()
	app.select_stage(19)
	app.dispatch("battle")
	app.dispatch("start")
	for i in range(195):
		app._process(1.0/30)
	await save_frame("raid")

func rampart_case():
	app.home()
	app.profile.update(app.profile.defaults())
	app.select_stage(0)
	app.hero=0
	app.ui_seed=82
	app.dispatch("battle")
	await save_frame("wall12")
	app.dispatch("rampart")
	app.dispatch("grow_col4")
	await save_frame("build_menu")
	app.dispatch("build_cell")
	await save_frame("built")
	app.dispatch("rampart")
	app.dispatch("reclaim4")
	await save_frame("return_slot")
	app.dispatch("grow_col1")
	await save_frame("move_slot")
	app.dispatch("back")
	app.dispatch("summon")
	app._process(.14)
	await save_frame("extra_guard")
	app.dispatch("start")
	for i in range(107):
		app._process(1.0/30)
	app.dispatch("fold")
	await save_frame("folded")
	app.dispatch("open_front")
	app.dispatch("rampart")
	await save_frame("build_again")
	app.dispatch("back")
	await save_frame("staircase")
	# A controlled account with crystals to verify every zone at maximum height.
	var b=app.game
	b.mana=1200
	for col in [4,2,1,0,5,3,0,1,2,3,5]:
		if b.board.size()==15:
			b.board[13]=b.new_unit(7,2)
			b.board[10]=b.new_unit(8,1)
			b.board[14]=b.new_unit(6,3)
			app.selected=13
			await save_frame("step_support")
			app.selected=-1
			b.cast_lane=0
			b.cast_left=2.5
			await save_frame("short_warning")
			b.cast_lane=-1
			b.cast_left=0
		b.expand(col)
		if b.board.size()==15:
			await save_frame("uneven")
	for i in range(b.board.size()):
		b.board[i]=b.new_unit(i%6,1+(i%5))
	b.blocked[2]=3.0
	app.selected=0
	await save_frame("wall24")
	app.selected=-1
	app.dispatch("rampart")
	await save_frame("capacity")
	app.dispatch("back")
	b.blocked[2]=0.0
	app.selected=2
	b.board[21]=b.new_unit(2,3)
	await save_frame("wall_merge")
	app.pointer_action(app.rowpos(2),1,1)
	app.pointer_action(app.rowpos(21),1,0)
	await save_frame("drag_merge")
	app.pointer_action(app.rowpos(14),1,0)
	await save_frame("drag_swap")
	app.pointer_action(app.rowpos(21),1,-1)
	app._process(.12)
	await save_frame("merge_release")
	app.pointer_action(app.rowpos(9),1,1)
	app.pointer_action(app.rowpos(2),1,0)
	await save_frame("drag_move")
	app.pointer_action(app.rowpos(2),1,-1)

func linked_case():
	# Post-match profile and deterministic test board to view all four new FX.
	app.home()
	app.hero=1
	app.profile.update(app.profile.defaults())
	app.select_stage(0)
	app.dispatch("formation")
	app.dispatch("party2")
	await save_frame("links_editor")
	app.dispatch("team_links")
	await save_frame("links_team")
	app.dispatch("back")
	app.dispatch("pick3")
	app.dispatch("pick6")
	app.dispatch("team_links")
	await save_frame("links_moon")
	app.dispatch("back")
	app.dispatch("back")
	app.dispatch("formation")
	app.dispatch("party2")
	app.dispatch("pick3")
	app.dispatch("pick8")
	app.dispatch("save_roster")
	app.dispatch("battle")
	app.dispatch("start")
	var b=app.game
	b.events.clear()
	app.fx.clear()
	app.intro=0
	b.rate=75
	for i in range(6):
		b.board[i]=b.new_unit(b.lineup[i],3)
	for n in range(4):
		var f=b.spawn([3,4,5,1][n],n%3,[415,524,396,861][n])
		# Trigger from actual hits so the visual and statistics agree.
		if n==0:
			b.attack(5,b.board[5],f)
			b.strike(f,6,10)
		else:
			var def=app.C.REACTIONS[n+4]
			b.strike(f,def[1],10)
			b.strike(f,def[2],10)
	app.process_effects(0)
	app.process_effects(.18)
	await save_frame("links_fx")
	app.home()
	app.ui_seed=31
	app.select_stage(10)
	app.dispatch("battle")
	app.dispatch("start")
	for i in range(5600):
		if i%37==0:
			Bot.act(app.game)
		if app.modal=="draft":
			app.dispatch("card0")
		app._process(1.0/30)
		if app.modal=="outcome":
			break
	if app.modal!="outcome":
		push_error("missing link simulation outcome")
		return
	app.dispatch("report")
	app.dispatch("report_tab2")
	await save_frame("links_report")

func mark_case():
	app.dispatch("pact_prev")
	app.dispatch("marks")
	await save_frame("runes")
	for i in range(2):
		app.dispatch("add_mark")
	await save_frame("runes_rank")
	app.dispatch("save_marks")
	app.dispatch("back")
	app.dispatch("battle")
	await save_frame("rune_field")
	app.home()
	# Controlled max-rank preview, independent of the preceding earned marks.
	var complete=app.profile.defaults()
	complete.stars.fill(3)
	complete.honors.fill(7)
	complete.marks.fill(3)
	if not app.profile.commit(complete):
		push_error("Failed to prepare max rank preview")
	app.dispatch("workshop")
	app.dispatch("marks")
	app.dispatch("engrave7")
	await save_frame("runes_max")
	app.dispatch("engrave9")
	await save_frame("keep_max")

func oath_case():
	app.home()
	app.select_stage(0)
	app.ui_seed=73
	await save_frame("cleared_home")
	app.dispatch("oath")
	await save_frame("pact_menu")
	for i in [0,4,1]:
		app.dispatch("pledge"+str(i))
	await save_frame("pact_three")
	app.dispatch("pact_go")
	await save_frame("pact_ready")
	app.game.tactics.automatic=true
	app.dispatch("start")
	var sealed:=false
	for frame in range(6000):
		if app.modal=="draft":
			app.dispatch("card0")
		if frame%35==0 and frame>130:
			Bot.act(app.game)
		app._process(1.0/30.0)
		if frame==106:
			await save_frame("pact_fight")
			sealed=app.game.blocked[0]>0
		if app.modal=="outcome":
			break
	if not sealed or app.game.state!="won" or app.profile.p.honors[0]!=19:
		push_error("Expected a three-oath win")
		return
	await save_frame("pact_won")
	app.dispatch("oath")
	await save_frame("pact_record")
	app.dispatch("pact_next")
	await save_frame("pact_locked")

func defense_case():
	app.home()
	app.ui_seed=18
	app.select_stage(15)
	app.dispatch("battle")
	app.dispatch("start")
	app.game.tactics.automatic=false
	for i in range(5300):
		if app.modal=="draft":
			app.dispatch("card0")
		app._process(1.0/30)
		if app.modal=="outcome":
			break
	if app.game.state!="lost":
		push_error("Expected unstaffed lanes to break in desert run")
		return
	await save_frame("broken")
	app.dispatch("report")
	await save_frame("defense")
	app.dispatch("inspect_lane0")
	await save_frame("left_lane")
	app.dispatch("post_team")
	await save_frame("adjust")
	app.dispatch("party1")
	await save_frame("squad2")
	app.dispatch("save_roster")
	app.dispatch("battle")
	await save_frame("rebuilt")

func formation_check():
	app.home()
	app.dispatch("formation")
	await save_frame("formation")
	app.dispatch("pick7")
	await save_frame("pick")
	for index in [1,6,0,8,2]:
		app.dispatch("pick"+str(index))
	await save_frame("picked")
	app.dispatch("save_roster")
	app.tip_time=0
	app.dispatch("guide")
	app.dispatch("guard_page")
	app.dispatch("evolution")
	await save_frame("new_elite")
	app.dispatch("back")
	app.dispatch("workshop")
	app.dispatch("section1")
	app.dispatch("training_page")
	await save_frame("training2")
	app.dispatch("back")
	app.dispatch("battle")
	await save_frame("custom_ready")
	app.dispatch("start")
	var shot:=false
	var entered_report:=false
	for frame in range(2800):
		if app.modal=="draft":
			app.dispatch("card0")
		if frame%35==0:
			Bot.act(app.game)
		app._process(1.0/30)
		if not shot and app.game.wave>=2 and app.game.foes.size()>=4 and app.fx.any(func(x): return x.type=="inspire"):
			await save_frame("vanguard")
			shot=true
		if app.modal=="outcome":
			entered_report=true
			break
	if not shot or not entered_report:
		push_error("No harp aura in fixed lineup battle")
	else:
		app.dispatch("report")
		await save_frame("new_damage")


func desert_run():
	app.home()
	app.ui_seed=12
	app.hero=0
	app.profile.update({"leaders":[8,8,8],"units":[6,6,6,6,6,6,6,6,6],"research":[2,2,2],
		"gear":[2,2,2,2,2,2],"slots":[1,3],"talent":1,"constellations":[2,0,0,1,0,0,2,0,0]})
	app.select_stage(15)
	app.dispatch("map_menu")
	await save_frame("desert_map")
	app.dispatch("back")
	app.dispatch("guide")
	app.dispatch("book1")
	app.dispatch("foe_page")
	await save_frame("desert_guide")
	app.dispatch("book2")
	await save_frame("boss_guide")
	app.dispatch("back")
	app.dispatch("battle")
	await save_frame("desert")
	app.dispatch("start")
	app.game.tactics.automatic=true
	var seen=false
	var warned=false
	for frame in range(7000):
		if app.modal=="draft":
			app.dispatch("card0")
		if frame%35==0:
			Bot.act(app.game)
		app._process(1.0/30)
		if not seen and app.game.wave>=2 and app.game.foes.size()>=7:
			await save_frame("sun_fight")
			seen=true
		if not warned and app.game.cast_lane>=0:
			await save_frame("eclipse")
			warned=true
		if app.modal=="outcome":
			await save_frame("desert_finish")
			print("SUN END ",app.game.state," gate=",app.game.gate," interrupts=",app.game.interrupted," kills=",app.game.kills)
			break
	if not warned or app.modal!="outcome":
		push_error("Missing sun boss phase or outcome")

# Test-only account to exercise all three progression thresholds and portraits.
func star_fixture():
	app.home()
	app.profile.update({"gold":9000,"leaders":[1,1,1],"constellations":[0,0,0,0,0,0,0,0,0]})
	app.dispatch("heroes")
	app.dispatch("hero0")
	app.dispatch("constellation")
	await save_frame("star_begin")
	app.dispatch("star_train")
	app.dispatch("star_train")
	app.dispatch("star_pick0")
	app.tip_time=0
	await save_frame("star_unlock")
	app.dispatch("back")
	app.profile.update({"leaders":[30,20,26]})
	for i in range(3):
		app.dispatch("hero"+str(i))
		app.dispatch("constellation")
		for k in range(3):
			app.dispatch("star_pick"+str(k*2+(i+k)%2))
		app.tip_time=0
		await save_frame("stars"+str(i))
		app.dispatch("back")
	app.dispatch("back")
	app.dispatch("battle")
	app.game.summons=5
	app.game.sigils=[1,2,2]
	await save_frame("twins")
	app.dispatch("start")
	app.dispatch("pause")
	app.dispatch("report")
	app.dispatch("report_tab1")
	await save_frame("star_report")

# Controlled render fixture, kept separate from the scenario above.
func effects_fixture():
	app.home()
	app.new_battle()
	app.dispatch("start")
	var g=app.game
	g.events.clear()
	g.rate=50
	app.intro=0
	for i in range(6):
		g.board[i]=g.new_unit(i,3)
		var f=g.spawn([2,5,1,0,3,4][i],i%3,148+floori(i/3.0)*437)
		g.attack(i,g.board[i],f)
	app.process_effects(0)
	app.process_effects(.086)
	await save_frame("weapons")
	app.fx.clear()
	g.events.clear()
	for i in range(4):
		g.react(g.foes[i],i)
	app.process_effects(0)
	app.process_effects(.17)
	await save_frame("chains")
	app.fx.clear()
	g.foes[3].p=847
	g.foes[5].p=927
	await save_frame("danger")
	app.dispatch("pause")
	await save_frame("paused")
	app.dispatch("report")
	app.dispatch("report_tab1")
	g.tactics.earned.assign([0,1,2,3,4,5,6,7,8,9])
	await save_frame("ten_perks")
	app.dispatch("back")
	app.dispatch("resume")
	for i in [1,2]:
		app.fx.clear()
		g.tactics.hero=i
		g.tactics.energy=100
		g.skill()
		app.process_effects(0)
		app.process_effects(.26)
		await save_frame("ultimate"+str(i))
