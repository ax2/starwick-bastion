extends "res://ui/manual.gd"

const Book = preload("res://core/checkpoint.gd")
var pending
const Profile = preload("res://core/profile.gd")
const Campaign = preload("res://core/campaign.gd")
var save_file := Profile.DEFAULT_PATH
var map_area := 0
var reward := {}
var current_stage := 0
var mode := "home"
var modal := ""
var previous := ""
var pointer_id := -2
var plans:=preload("res://ui/plan_book_view.gd").new()
var stroke:=preload("res://ui/column_stroke.gd").new()
var accum := 0.0
var ui_seed := 0
var region := 0
var hero := 0
var auto_skill := false
var book_tab := 0
var guard_page := 0
var foe_page := 0
var show_elite := false
var result_stars := 0

func _ready():
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	init_canvas()
	profile = Profile.new(save_file)
	if DisplayServer.get_name()!="headless" and save_file!="":
		gallery.prepare_home()
	add_child(audio)
	if DisplayServer.get_name()!="headless" or save_file=="":
		update_market_time()
	var p = profile.p
	quality = p.quality
	apply_quality()
	current_stage = p.stage
	region = Campaign.region(current_stage)
	hero = p.hero
	auto_skill = p.auto
	audio.music_on = p.music
	audio.enabled = p.sound
	theme_fx = p.particles
	show_damage = p.numbers
	rumble = p.shake
	audio.score("dawn")
	if profile.notice!="":
		notify_player(profile.notice,h/2)
	if p.checkpoint!="":
		pending = Book.restore(p.checkpoint)
		if pending!=null:
			modal="restore"
		else:
			notify_player("战斗记录无法读取，主城进度已保留",h*.6)

	warm_battle()

func warm_battle():
	if DisplayServer.get_name()=="headless" or save_file=="":
		return
	var area: int=pending.region if pending!=null else region
	var team: Array=pending.lineup if pending!=null else Growth.party(profile.p)
	gallery.prepare_arena(area,team)

func _exit_tree():
	gallery.finish()

func apply_quality():
	Engine.max_fps = [30,45,60][quality]

func checkpoint():
	if game.kind==Trials.Kind.DRILL:
		return
	var raw := Book.capture(game)
	if raw=="" or not profile.update({"checkpoint":raw}):
		notify_player("未能保存续战记录",board_y-120)

func resume_saved():
	if pending==null:
		return
	mode = "battle"
	trial = pending.kind
	expedition_depth = pending.depth
	game = pending
	pending = null
	selected=-1
	accum=0
	speed=1
	modal="pause"
	audio.score("siege")
	notify_player("已恢复第 %d 波起点"%game.wave,h*.5+324)

func remember():
	if not profile.update({"stage":current_stage,"hero":hero,"auto":auto_skill,
		"music":audio.music_on,"sound":audio.enabled,"particles":theme_fx,
		"numbers":show_damage,"shake":rumble,"quality":quality}):
		notify_player("进度保存失败，原存档保留",h*.5)

func select_stage(id: int):
	if not Campaign.room(id,profile.p.stars):
		notify_player("先守住前一关",h-149)
		return
	current_stage = id
	region = Campaign.region(id)
	warm_battle()
	modal = ""
	remember()

func home():
	mode = "home"
	trial = 0
	modal = ""
	game = null
	fx.clear()
	selected = -1
	tip_time = 0
	audio.score("dawn")
	cancel_pointer()

func new_battle(mask:=0):
	folded=false
	mode = "battle"
	modal = ""
	selected = -1
	speed = 1
	tip_time = 0
	shake = 0
	accum = 0
	fx.clear()
	game = create_run(ui_seed if ui_seed else randi(),region,current_stage%Campaign.WIDTH,hero,auto_skill)
	if trial==0 and Pacts.unlocked(profile.p,game.mission) and Pacts.valid(mask):
		game.oaths=mask
	first_lesson = trial==0 and current_stage==0 and profile.p.runs==0
	audio.score("siege")

func done():
	if trial==Trials.Kind.DRILL:
		training.finish(game,profile.p.party)
		reward={}
	else:
		reward = profile.settle(game)
	result_stars = 0
	if game.state=="won":
		result_stars = 1 + int(game.gate >= game.max_gate*0.5) + int(game.gate==game.max_gate)
	modal = "outcome"
	audio.play("win" if result_stars else "defeat")
	cancel_pointer()

func _process(delta):
	t += delta
	if not gallery.queue.is_empty() or not gallery.jobs.is_empty():
		gallery.pump()
	if modal in ["market","trials"]:
		update_market_time()
	tip_time = maxf(0,tip_time-delta)
	if mode=="battle" and modal=="":
		if game.state=="live":
			accum += minf(delta,.15)*speed
			while accum>=Game.DT and game.state=="live":
				var old_wave: int = game.wave
				game.tick()
				if game.wave!=old_wave:
					checkpoint()
				accum -= Game.DT
			if game.state in ["draft","route"]:
				cancel_pointer()
				selected = -1
				modal = game.state
			if game.state in ["lost","won"]:
				done()
		process_effects(delta)
	queue_redraw()

func _draw():
	hot.clear()
	if mode=="home":
		draw_home()
	else:
		var jitter := Vector2(sin(t*146),cos(t*212))*shake if modal=="" else Vector2.ZERO
		canvas_offset=jitter
		draw_set_transform(jitter)
		draw_field(modal=="")
		if game.state=="ready" and selected<0 and not deploying and merge_tray.lane<0 and profile.p.equipped and trial not in [Trials.Kind.DAILY,Trials.Kind.DRILL]:
			var item = Market.RATIONS[profile.p.equipped-1]
			panel(Rect2(111,board_y-135,498,74),NIGHT,TEAL,26)
			icon(item[2],161,board_y-98,57)
			label("迎战消耗   "+item[0],391,board_y-98,26,TEAL,397)
		canvas_offset=Vector2.ZERO
		draw_set_transform(Vector2.ZERO)
	if modal!="":
		veil()
		begin_menu()
		draw_panel()
		end_menu()
	show_tip()

func draw_home():
	sky()
	var ty := maxf(149,h*.116 - minf(30,position.y/scale.y*.35))
	panel(Rect2(19,24,267,65),Color("061531d9"),Color("6985aa"),26)
	icon(0,54,56,48)
	label(str(profile.p.gold),123,56,27,GOLD,100)
	label("Lv. %d"%profile.level(),223,56,24,TEAL,105)
	label("星 炬 堡 垒",360,ty,79,CREAM,612,15)
	label("S T A R W I C K    B A S T I O N",360,ty+70,23,GOLD,628,6)
	button("settings",Rect2(614,28,81,82),"","dark")
	icon(12,655,66,51)
	var y := h-318
	var hero_pos := Vector2(155,y-156)
	glow(hero_pos,176,Color("ffc26b77"))
	sprite("portrait",hero,hero_pos,220)
	var portrait_hitbox := Rect2(hero_pos-Vector2(105,105),Vector2(210,198))
	interactive("hero_open",portrait_hitbox)
	panel(Rect2(72,y-52,576,230),Color("08182bea"),Color("c7a05c"),30,3)
	var d = Campaign.LEVELS[current_stage]
	label(Campaign.index_label(current_stage)+"   "+d[0],360,y,30,CREAM,357)
	interactive("map",Rect2(178,y-43,364,86))
	button("prev",Rect2(90,y-39,80,85),"<","blue",38)
	button("next",Rect2(550,y-39,80,85),">","blue",38)
	button("battle",Rect2(93,y+47,317,105),"开始守卫","gold",34,5)
	button("trials",Rect2(427,y+47,198,105),"试炼","mint",32,3)
	button("help",Rect2(511,28,83,82),"?","dark",38)
	var actions := ["heroes","map_menu","workshop","market","guide"]
	for i in range(actions.size()):
		var x := 18+138*i
		button(actions[i],Rect2(x,h-134,130,115),"","blue" if i<3 else "dark")
		icon([13,15,12,7,6][i],x+65,h-99,52)
		label(["英雄","战役","工坊","集市","图鉴"][i],x+65,h-56,24,CREAM,114,3)
	label(Tactics.HEROES[hero].name+"  Lv.%d"%profile.p.leaders[hero],hero_pos.x,hero_pos.y+73,24,CREAM,192,6)
	if profile.p.stock[0]==0:
		mark(Vector2(549,h-120),15,GOLD)
	if profile.stars()>0:
		button("oath",Rect2(441,y-360,207,86),"        誓约","dark",29)
		sprite("oath",4,Vector2(490,y-323),96)
	button("formation",Rect2(441,y-260,207,86),"           编队 %d"%(profile.p.party+1),"blue",28)
	sprite("guard",Growth.party(profile.p)[0],Vector2(490,y-224),91)
	button("voyage",Rect2(441,y-160,207,86),"       远征","dark",30)
	sprite("isle",4,Vector2(490,y-130+4*sin(t*1.8)),99)
	if profile.p.equipped:
		icon(Market.RATIONS[profile.p.equipped-1][2],345,h-416,86)

func draw_panel():
	var cy := h*.5
	if modal in ["confirm_sell","confirm_exit","confirm_drop"]:
		var selling := modal=="confirm_sell"
		panel(Rect2(49,cy-230,622,460),NIGHT,GOLD,25,3)
		icon(4 if not selling else 1,360,cy-150,95)
		label("回收高星守卫？" if selling else "放弃本局？",360,cy-55,37,GOLD)
		var msg := "未结算的进度将丢失，无法继续本局"
		if selling:
			var u = game.board[selected]
			msg = "%s %d 星    ·    获得 %d 晶石"%[C.GUARDS[u.kind].name,u.star,game.refund(selected)]
		label(msg,360,cy+13,25,CREAM,537)
		button("back",Rect2(85,cy+92,258,88),"取消","blue")
		button("accept",Rect2(376,cy+92,258,88),"确认回收" if selling else "确认放弃","red",28)
		return
	if modal=="restore":
		panel(Rect2(46,cy-333,628,666),NIGHT,GOLD,33,3)
		label("要塞仍在等待",360,cy-257,42,GOLD)
		title_rule(cy-196)
		sprite("portrait",pending.tactics.hero,Vector2(360,cy-76),197)
		var mission_name: String = pending.contract[0] if pending.kind==0 else Trials.NAMES[pending.kind]
		if pending.oaths:
			mission_name+="   %d 重誓约"%Pacts.tier(pending.oaths)
		label("%s    ·    第 %d 波"%[mission_name,pending.wave],360,cy+70,31,CREAM,524)
		label("从本波起点继续，保留阵容与赐福",360,cy+131,24,BLUE,527)
		button("discard",Rect2(87,cy+198,219,93),"放弃本局","dark",27)
		button("continue",Rect2(329,cy+198,294,93),"继续守卫","gold",31)
		return
	if modal=="plans":
		plans.paint(self,cy)
		return
	if modal=="construction":
		blueprint.paint(self,cy)
		return
	if modal=="rampart":
		rampart_menu(cy)
		return
	if modal=="key_art":
		var art:=gallery.sheet("dawn")
		var width:=minf(720.0,h*art.get_width()/art.get_height())
		var size:=Vector2(width,width*art.get_height()/art.get_width())
		var top:=cy-size.y*.5
		draw_rect(Rect2(-1800,-1000,4320,h+2000),Color("060d1f"))
		draw_texture_rect(art,Rect2(Vector2(360,cy)-size*.5,size),false)
		label("星 炬 堡 垒",360,top+size.y*.859,61,CREAM,612,12)
		label("S T A R W I C K    B A S T I O N",360,top+size.y*.915,21,GOLD,580,5)
		label("点击画面返回",360,top+size.y*.967,20,BLUE,527,4)
		interactive("back",Rect2(-500,-500,1720,h+1000))
		return
	if modal=="help":
		manual_panel(cy)
		return
	if modal=="marks":
		engraving_menu(cy)
		return
	if modal=="oath":
		oath_menu(cy)
		return
	if modal=="team_links":
		team_links_menu(cy,hero)
		return
	if modal=="deployment":
		layout_menu(cy,region)
		return
	if modal=="formation":
		formation_menu(cy,hero)
		return
	if modal=="constellation":
		star_menu(cy,hero)
		return
	if modal=="report":
		report_menu(cy)
		return
	if modal=="voyage":
		voyage_menu()
		return
	if modal=="route":
		route_menu(cy)
		return
	if modal=="drill_menu":
		training.menu(self,cy)
		return
	if modal=="outcome" and trial==Trials.Kind.DRILL:
		training.result(self,cy)
		return
	if modal=="trials":
		trials_menu(cy)
		return
	if modal=="market":
		market_menu(cy)
		return
	if modal=="workshop":
		workshop(cy)
		return
	if modal=="map":
		campaign_menu(cy)
		return
	if modal=="heroes":
		hero_menu(cy)
		return
	if modal=="draft":
		draft_menu(cy)
		return
	if modal=="guide":
		guide(cy)
		return
	var height: float = {"pause":500,"outcome":794,"settings":781,"exit":344,"credits":520}.get(modal,430)
	var y: float = cy-height*.5
	panel(Rect2(45,y,630,height),NIGHT,GOLD,34,3)
	panel(Rect2(55,y+10,610,height-20),Color.TRANSPARENT,Color("415880"),26,2)
	var titles := {"pause":"战斗暂停","outcome":"守卫成功" if result_stars else "防线失守","settings":"游戏设置","exit":"离开星炬堡垒？","credits":"制作与许可"}
	if modal=="outcome" and trial==Trials.Kind.ENDLESS:
		titles.outcome = "无尽战报"
	label(titles.get(modal,""),360,y+67,43,GOLD)
	title_rule(y+123)
	match modal:
		"pause":
			button("help",Rect2(544,y+32,74,74),"?","dark",32)
			button("resume",Rect2(102,y+162,516,90),"继续战斗","gold")
			button("report",Rect2(102,y+273,164,86),"战况","blue",26)
			button("guide",Rect2(278,y+273,164,86),"图鉴","blue",26)
			button("settings",Rect2(454,y+273,164,86),"设置","blue",26)
			if trial==Trials.Kind.DRILL:
				button("drill_menu",Rect2(102,y+377,516,82),"结束演练并调整阵地","dark",27)
			else:
				button("retire",Rect2(102,y+377,516,82),"撤离并结算" if trial==1 and game.wave>1 else "结束本局并返回","dark",27)
		"settings":
			var states := [audio.music_on,audio.enabled,theme_fx,show_damage,rumble]
			var names := ["背景音乐","战斗音效","粒子光效","伤害数字","震动反馈"]
			for i in range(5):
				var v := y+184+81*i
				label(names[i],210,v,28,CREAM)
				button("toggle"+str(i),Rect2(413,v-33,184,71),"开启" if states[i] else "关闭","mint" if states[i] else "off",25)
			button("quality",Rect2(98,y+556,522,78),["省电   ·   30 帧","均衡   ·   45 帧","精致   ·   60 帧"][quality]+"    切换","blue",25)
			button("credits",Rect2(96,y+655,245,81),"制作名单","dark",25)
			button("back",Rect2(376,y+655,245,81),"返回","gold")
		"credits":
			for i in range(4):
				label(["Starwick Bastion   v%s   ·   MIT"%ProjectSettings.get_setting("application/config/version"),"引擎   Godot 4.6.2   ·   godotengine.org/license","字体   Noto Sans SC 子集   ·   SIL OFL 1.1","美术   ImageGen      音乐   Starwick"][i],360,y+184+55*i,24,CREAM,548)
			button("key_art",Rect2(90,y+395,260,82),"开场原画","gold",26)
			button("to_settings",Rect2(370,y+395,260,82),"返回设置","blue",26)
		"outcome":
			if trial==Trials.Kind.ENDLESS:
				icon(4,360,y+209,132)
				label(str(maxi(0,game.wave-1)),360,y+207,47,CREAM,100,8)
			else:
				for i in range(3):
					sprite("item",2,Vector2(240+120*i,y+213-16*(i%2)),108,Color.WHITE if i<result_stars else Color("475778"))
			label("击退 %d     合成 %d     到达第 %d 波"%[game.kills,game.merges,game.wave],360,y+314,28,CREAM,558)
			label("城防剩余 %d / %d    ·    用时 %d 秒"%[game.gate,game.max_gate,ceili(game.elapsed)],360,y+372,25,TEAL)
			var advice: String="城防完好，取得三星！" if result_stars==3 else game.audit.suggestion(game.lineup).title
			label(reward.get("summary","") if trial!=0 or (game.oaths and result_stars>0) else advice,360,y+438,26,GOLD,541)
			var peak: int = game.hits_by_kind.max()
			var lead: int = game.hits_by_kind.find(peak)
			var hero_name: String = Tactics.HEROES[game.tactics.hero].name
			var top_name: String = C.GUARDS[lead].name if lead<C.HERO_SOURCE else hero_name
			var stat := "战场详情   >"
			if peak>0:
				stat="主力  %s    ·    伤害 %d    ·    查看战报   >"%[top_name,peak]
			button("report",Rect2(81,y+552,558,79),stat,"dark",23)
			var msg := "金币 +%d     经验 +%d"%[reward.gold,reward.xp]
			if reward.first:
				msg = "首次守住！  "+msg
			label(msg if reward.saved else "未能保存，本局暂未结算",360,y+511,28,GOLD,545)
			button("home",Rect2(78,y+656,179,88),"主城","blue",27)
			button("battle",Rect2(267,y+656,179,88),"再战","blue",27)
			var go: bool = result_stars>0 and current_stage%5<4 and reward.saved
			if game.oaths:
				button("oath",Rect2(456,y+656,183,88),"誓约","gold",27)
			elif trial==Trials.Kind.VOYAGE:
				button("voyage",Rect2(456,y+656,183,88),"远征","gold",27)
			elif trial:
				button("trials",Rect2(456,y+656,183,88),"试炼","gold",27)
			else:
				button("forward" if go else "map",Rect2(456,y+656,183,88),"下一关" if go else "战役","gold",27)
		"exit":
			label("本地进度已自动保存" if not profile.readonly else "目前为只读模式",360,y+180,28,CREAM)
			button("back",Rect2(96,y+228,246,80),"取消","blue")
			button("exit",Rect2(375,y+228,246,80),"退出","red")

func campaign_menu(cy: float):
	var y := cy-549
	panel(Rect2(28,y,664,1098),NIGHT,GOLD,31,3)
	label("战役航图",360,y+62,42,GOLD)
	button("map_left",Rect2(61,y+119,86,81),"<","blue",34)
	button("map_right",Rect2(570,y+119,86,81),">","blue",34)
	label("第 %d 章    %s"%[map_area+1,Campaign.CHAPTERS[map_area]],360,y+155,32,CREAM,410)
	for j in range(5):
		var id := map_area*5+j
		var at := y+302+133*j
		var data = Campaign.LEVELS[id]
		var unlocked := Campaign.room(id,profile.p.stars)
		var r := Rect2(60,at-59,600,118)
		interactive("mission"+str(id),r)
		panel(r,Color("1d365e") if unlocked else Color("101d34"),GOLD if current_stage==id else EDGE,21,3)
		label(Campaign.index_label(id),122,at,27,GOLD if unlocked else BLUE,97)
		label(data[0],340,at-23,28,CREAM if unlocked else BLUE,329)
		label(data[1],340,at+23,22,BLUE,342)
		if unlocked:
			var stars: int = profile.p.stars[id]
			if stars>0:
				for k in range(3):
					sprite("item",2,Vector2(542+k*37,at),38,Color.WHITE if k<stars else EDGE)
			else:
				label("选关",578,at,25,TEAL)
		else:
			label("未解锁",578,at,22,EDGE)
	label("本章首关可直接挑战    ·    已获 %d / %d 星"%[profile.stars(),Campaign.max_stars()],360,y+936,24,TEAL,596)
	button("back",Rect2(69,y+983,249,80),"返回","blue",27)
	button("oath",Rect2(333,y+983,318,80),"星火誓约","gold",27,2)

func hero_menu(cy: float):
	var y := cy-520
	panel(Rect2(32,y,656,1040),NIGHT,GOLD,31,3)
	label("星炬英雄",360,y+68,43,GOLD)
	title_rule(y+123)
	for i in range(3):
		var data = Tactics.HEROES[i]
		var at := y+257+i*222
		var r := Rect2(62,at-100,596,204)
		var chosen: bool = hero==i
		interactive("hero"+str(i),r)
		panel(r,Color("273f6a") if chosen else Color("172e50"),GOLD if chosen else EDGE,23,3)
		glow(Vector2(145,at-12),109,Color(Color(data.color),.32))
		sprite("portrait",i,Vector2(147,at-17),153)
		label("已出战" if chosen else "选用",149,at+74,23,TEAL if chosen else BLUE)
		label(data.name+" Lv.%d   ·   "%profile.p.leaders[i]+data.title,433,at-59,29,Color(data.color),378)
		label(data.passive,433,at-12,22,BLUE,394)
		label(data.skill,433,at+24,22,GOLD,384)
		label(data.active,433,at+61,22,CREAM,391)
	button("auto",Rect2(67,y+848,282,77),"自动技能   "+("开" if auto_skill else "关"),"mint" if auto_skill else "blue",25)
	button("constellation",Rect2(368,y+848,285,77),"星盘与升级","gold",25,2)
	for orbit in range(3):
		if profile.p.leaders[hero]>=Stars.LEVELS[orbit] and profile.p.constellations[3*hero+orbit]==0:
			mark(Vector2(640,y+850),18,TEAL)
			break
	button("back",Rect2(70,y+934,580,76),"返回主城","gold",28)

func draft_menu(cy: float):
	var y := cy-443
	panel(Rect2(36,y,648,886),NIGHT,GOLD,35,3)
	label("星辉赐福",360,y+74,45,GOLD)
	label("第 %d 波已守住    ·    选择本局强化"%game.wave,360,y+139,25,BLUE)
	for i in range(3):
		var id: int = game.tactics.offered[i]
		var data = Tactics.CARDS[id]
		var at := y+301+i*203
		var key := "card"+str(i)
		var r := Rect2(71,at-91,578,181)
		interactive(key,r)
		var c := Color(["67e2c5","85beff","e29eff"][i])
		panel(r,Color("284775") if pressed==key else Color("192f56"),c,24,3)
		glow(Vector2(160,at),90,Color(c,.32))
		icon(data[2],160,at,108)
		label(data[0],421,at-33,33,CREAM,390)
		var details: String = "城防上限 +3，本关禁疗" if game.mission==13 and id==2 else data[1]
		label(details,421,at+24,24,c,386)
		mark(Vector2(624,at-66),10,c)
	label("强化持续至战斗结束",360,y+837,24,GOLD)

func guide(cy: float):
	var y := cy-537
	panel(Rect2(30,y,660,1074),NIGHT,GOLD,33,3)
	label("星桥图鉴",360,y+58,40,GOLD)
	for i in range(4):
		button("book"+str(i),Rect2(58+153*i,y+111,145,79),["守卫","敌军","首领","联动"][i],"gold" if i==book_tab else "dark",27)
	if book_tab==3:
		var team: Array=game.lineup if mode=="battle" else Growth.party(profile.p)
		var leader: int=game.tactics.hero if mode=="battle" else hero
		var sunmark: bool=game.starred(Stars.SUNMARK) if mode=="battle" else (leader==0 and profile.p.constellations[2]==2)
		links_table(y+202,86,team,leader,sunmark)
		label("从左到右命中同一目标    ·    灰色表示缺少守卫",360,y+916,22,TEAL,588)
		button("back",Rect2(91,y+947,538,85),"返回","blue")
		return
	var entries := [0,1,2,3,4,5]
	if book_tab==0 and guard_page:
		entries=[6,7,8]
	elif book_tab==1 and foe_page:
		entries=[10,11,12]
	elif book_tab==2:
		entries=[6,7,8,9]
	for i in range(entries.size()):
		var v := y+266+i*115
		panel(Rect2(65,v-53,590,106),Color("1c3257"),Color("36527b"),18)
		var k: int = entries[i]
		var d = C.GUARDS[k] if book_tab==0 else C.FOES[k]
		var evolved := book_tab==0 and show_elite
		var sheet := "elite" if evolved else ("guard" if book_tab==0 else "rift")
		sprite(sheet,k,Vector2(133,v),97)
		var subtitle: String = d.role if book_tab==0 else "弱点  ·  "+C.GUARDS[d.weak].name
		label(d.name,284,v-20,28,GOLD,190)
		label(subtitle,493,v-20,23,TEAL,236)
		label(C.ELITE[k] if evolved else d.hint,392,v+22,23,CREAM,430)
	if book_tab==2:
		label("预警时在红色路线合成可打断施法",360,y+770,27,RED)
		label("读条时削去 34% 最大生命也可打断",360,y+826,25,CREAM)
	if book_tab==1:
		if foe_page:
			label("双层蓝环代表甲壳，紫色箭头代表加速",360,y+665,24,TEAL,569)
			label("流沙狐在半途突进，提前布置冰法",360,y+719,24,CREAM,564)
		button("foe_page",Rect2(60,y+937,318,85),"前一页   2 / 2" if foe_page else "下一页   1 / 2","mint",26)
		button("back",Rect2(395,y+937,258,85),"返回","blue",28)
	elif book_tab==0:
		if guard_page:
			label("逐光的长枪命中目标后，向上再穿两名敌人",360,y+628,24,CREAM,575)
			label("潮歌帮助上下左右的守卫，琴师之间不互充",360,y+696,24,TEAL,575)
			label("紫色鸦印持续 2.4 秒，趁机点选敌人集火",360,y+764,24,CREAM,575)
		button("guard_page",Rect2(60,y+932,198,85),"前页 2 / 2" if guard_page else "后页 1 / 2","blue",24)
		button("evolution",Rect2(269,y+932,202,85),"一星守卫" if show_elite else "三星进阶","mint",25)
		button("back",Rect2(482,y+932,174,85),"返回","blue",26)
		label("五星可全威力跨路支援",360,y+1040,21,GOLD)
	else:
		button("back",Rect2(91,y+947,538,85),"返回","blue")

func open_info(name: String):
	previous = modal
	modal = name
	if name=="help":
		manual_tab=0
		reset_practice()
	if name=="guide":
		book_tab = 0
		guard_page = 0
		foe_page = 0
		show_elite = false

func dispatch(key: String):
	# Discard the previous screen's hit regions even if the next input arrives before _draw.
	hot.clear()
	queue_redraw()
	if modal=="plans":
		if key=="back":
			go_back()
		else:
			plans.handle(self,key)
		return
	match key:
		"plans":
			if modal in ["drill_menu","construction"]:
				plans.begin(modal,training.heights if modal=="drill_menu" else blueprint.proposal)
				modal="plans"
		"battle":
			new_battle(game.oaths if modal=="outcome" and game!=null else 0)
		"marks":
			preview_marks(modal)
			modal="marks"
		"save_marks":
			if modal=="marks" and profile.update({"marks":mark_preview}):
				go_back()
				audio.play("merge")
				notify_player("已保存刻印，下一场生效",h*.73)
			else:
				notify_player("未能保存，原刻印已保留",h*.5)
		"oath":
			if modal=="outcome":
				home()
			configure_oaths(current_stage)
			open_info("oath")
		"pact_prev": configure_oaths(pact_level-1)
		"pact_next": configure_oaths(pact_level+1)
		"pact_go":
			if modal!="oath":
				return
			var cleared:=Pacts.unlocked(profile.p,pact_level)
			if not Campaign.room(pact_level,profile.p.stars):
				notify_player("先通过本章上一关",h*.5+388)
			elif cleared and pact_mask==0:
				notify_player("至少选择一条誓约",h*.5+388)
			else:
				select_stage(pact_level)
				trial=0
				new_battle(pact_mask if cleared else 0)
		"discard": open_info("confirm_drop")
		"accept":
			if modal=="confirm_sell":
				go_back()
				recycle()
			elif modal in ["confirm_drop","confirm_exit"]:
				if profile.update({"checkpoint":""}):
					pending=null
					home()
				else:
					notify_player("未能修改存档")
		"continue": resume_saved()
		"quality":
			quality = (quality+1)%3
			apply_quality()
			remember()
		"prev": select_stage(posmod(region-1,Campaign.CHAPTERS.size())*Campaign.WIDTH)
		"next": select_stage((region+1)%Campaign.CHAPTERS.size()*Campaign.WIDTH)
		"map","map_menu":
			map_area = region
			if modal=="outcome":
				home()
			open_info("map")
		"map_left": map_area = posmod(map_area-1,Campaign.CHAPTERS.size())
		"map_right": map_area = (map_area+1)%Campaign.CHAPTERS.size()
		"forward":
			if Campaign.room(current_stage+1,profile.p.stars):
				select_stage(current_stage+1)
				new_battle()
		"home": home()
		"retire":
			if game.withdraw():
				done()
			elif game.state=="ready":
				home()
			else:
				open_info("confirm_exit")
		"voyage":
			if modal=="outcome":
				home()
			scout=0
			expedition_depth = Voyage.highest(profile.p)
			open_info("voyage")
		"lower_depth": expedition_depth=maxi(1,expedition_depth-1)
		"raise_depth":
			if expedition_depth>=Voyage.highest(profile.p):
				var limit := "已达最高航阶" if expedition_depth==Voyage.MAX_DEPTH else "先通关当前最高阶，再解锁下一阶"
				notify_player(limit,h-482)
			else:
				expedition_depth+=1
		"trial4":
			if modal=="voyage" and expedition_depth<=Voyage.highest(profile.p):
				trial=Trials.Kind.VOYAGE
				new_battle()
		"drill_menu":
			if modal=="trials" or (trial==Trials.Kind.DRILL and modal in ["pause","outcome"]):
				if mode=="battle":
					home()
				previous="trials"
				modal="drill_menu"
		"rehearse":
			if modal=="drill_menu":
				trial=Trials.Kind.DRILL
				new_battle()
		"trials":
			if modal=="outcome":
				home()
			update_market_time()
			open_info("trials")
		"start":
			if game.state=="ready":
				var status := Market.launch(profile,game)
				if status==Market.Start.BLOCKED:
					notify_player("补给保存失败，请卸下或检查存档",board_y-75)
				else:
					selected = -1
					if status==Market.Start.GUEST:
						notify_player("无法保存进度，本局为临时体验",board_y-75)
		"market":
			update_market_time()
			page=0
			quote={}
			open_info("market")
		"hero_open": open_info("heroes")
		"constellation": open_info("constellation")
		"report":
			report_lane=-1
			report_page=3 if modal=="outcome" and game.state=="lost" else 0
			open_info("report")
		"formation":
			edit_teams()
			open_info("formation")
		"post_team":
			if modal=="report" and previous=="outcome" and trial not in [Trials.Kind.DAILY,Trials.Kind.DRILL]:
				edit_teams()
				modal="formation"
				viewed=game.audit.suggestion(game.lineup,report_lane).guard
		"team_links":
			if modal=="formation":
				modal="team_links"
		"default_roster":
			load_roster(Growth.DEFAULTS[editing])
			deploy_drafts[editing]=Game.Deployment.starting(editing).duplicate()
			size_drafts[editing]=int(editing==0)
		"enter_layout":
			if modal=="formation":
				start_layout()
				modal="deployment"
		"keep_layout":
			if modal=="deployment":
				deploy_drafts[editing]=layout.cells.duplicate()
				size_drafts[editing]=int(layout.compact)
				modal="formation"
		"save_roster","apply_layout":
			if save_teams(layout.cells if modal=="deployment" else [],layout.compact):
				modal="formation"
				go_back()
				notify_player("已保存编队    ·    "+["一队","二队","三队"][editing]+"出战",h*.2)
				audio.play("merge")
			else:
				notify_player("保存失败，原阵容已保留",h*.5)
		"guard_page": guard_page=1-guard_page
		"foe_page": foe_page=1-foe_page
		"evolution": show_elite = not show_elite
		"guide","settings","help","heroes","workshop": open_info(key)
		"auto":
			auto_skill = not auto_skill
			if game!=null:
				game.tactics.automatic = auto_skill
		"skill":
			if not game.skill():
				notify_player("能量满且有敌人时，点击释放"+Tactics.HEROES[game.tactics.hero].skill,board_y-75)
		"pause": modal = "pause"
		"back": go_back()
		"resume": modal = ""
		"credits": modal = "credits"
		"key_art": modal = "key_art"
		"to_settings": modal = "settings"
		"exit": get_tree().quit()
		"speed": speed = 2 if speed==1 else 1
		"fold","open_front":
			selected=-1
			folded=not folded
		"rampart":
			if mode=="battle" and modal=="" and game.can_play():
				selected=-1
				tip_time=0
				reclaim_col=-1
				build_col=next_column()
				open_info("rampart")
		"multi_wall":
			if modal=="rampart":
				blueprint.begin(game)
				modal="construction"
		"cancel_plan":
			if modal=="construction":
				modal="rampart"
				go_back()
		"apply_plan":
			if modal=="construction" and blueprint.apply(game):
				blueprint.reindex(fx)
				build_col=-1
				modal="rampart"
				confirm_wall_change("阵地已调整")
		"build_cell":
			if modal=="rampart" and reclaim_col<0 and game.expand(build_col):
				confirm_wall_change(build_name(build_col)+"已扩建")
		"skip_move":
			if modal=="rampart" and reclaim_col>=0:
				build_col=-1
		"remodel_cell":
			if modal=="rampart" and reclaim_col>=0:
				var old_slot:int=game.ramp.end_slot(reclaim_col)
				var credit:int=game.ramp.rebate()
				if game.remodel(reclaim_col,build_col):
					Game.Rampart.reindex_effects(fx,old_slot)
					if build_col==-1:
						confirm_wall_change("撤回阵位    晶石 +%d"%credit if credit>0 else "已撤回免费阵位")
					else:
						confirm_wall_change("阵位已移至"+build_name(build_col))
		"summon":
			if not game.board.has(null) and game.ramp.price()>0 and next_column()>=0:
				dispatch("rampart")
			else:
				try_summon(-1)
		"sell":
			if selected>=0 and game.board[selected]!=null and game.board[selected].star>=3:
				open_info("confirm_sell")
			else:
				recycle()
		_:
			if modal=="construction":
				blueprint.handle(key,game)
			elif modal=="rampart" and key.begins_with("grow_col"):
				var col:=int(key.right(1))
				if game.ramp.can_add(col) and col!=reclaim_col:
					build_col=col
			elif modal=="rampart" and key.begins_with("reclaim"):
				var col:=int(key.right(1))
				if game.can_reclaim(col):
					reclaim_col=col if reclaim_col!=col else -1
					build_col=-1 if reclaim_col>=0 else next_column()
			elif mode=="battle" and modal=="" and key.begins_with("extend"):
				var col:=int(key.right(1))
				if game.ramp.can_add(col):
					dispatch("rampart")
					build_col=col
			elif modal=="help":
				learn_action(key)
			elif modal=="marks":
				mark_action(key)
			elif modal=="oath" and key.begins_with("pledge"):
				choose_oath(int(key.right(1)))
			elif modal=="deployment":
				layout_action(key)
			elif modal=="formation" and key.begins_with("party"):
				switch_party(int(key.right(1)))
			elif modal=="formation" and key.begins_with("pick"):
				exchange(int(key.right(1)))
			elif modal=="constellation":
				star_action(key,hero)
			elif key.begins_with("inspect_lane") and modal=="report":
				var focus_index:=int(key.right(1))
				report_lane=-1 if report_lane==focus_index else focus_index
			elif key.begins_with("report_tab") and modal=="report":
				report_page=int(key.right(1))
			elif key.begins_with("scout") and modal=="voyage":
				scout=int(key.right(1))
			elif key.begins_with("isle") and modal=="route":
				if Voyage.visit(game,int(key.right(1))):
					checkpoint()
					modal=""
					audio.play("skill")
			elif modal=="drill_menu":
				training.adjust(key)
			elif key in ["trial1","trial2","trial3"] and modal=="trials":
				trial = int(key.right(1))
				new_battle()
			elif modal=="market":
				market_action(key)
			elif modal=="workshop":
				workshop_action(key)
			elif key.begins_with("mission"):
				select_stage(int(key.trim_prefix("mission")))
			elif key.begins_with("hero"):
				hero = int(key.right(1))
				audio.play("deploy")
			elif key.begins_with("card") and modal=="draft":
				if game.choose(int(key.right(1))):
					checkpoint()
					modal = ""
					audio.play("skill")
			elif key.begins_with("book"):
				book_tab = int(key.right(1))
			elif key.begins_with("toggle"):
				match int(key.right(1)):
					0:
						audio.music_on = not audio.music_on
						audio.score(audio.current)
					1: audio.enabled = not audio.enabled
					2: theme_fx = not theme_fx
					3: show_damage = not show_damage
					4: rumble = not rumble

	if key=="auto" or key.begins_with("hero") or key.begins_with("toggle"):
		remember()

func recycle():
	if game.sell(selected):
		selected = -1
		audio.play("deploy")
	else:
		notify_player("至少保留一名守卫",board_y-90)

func confirm_wall_change(message:String):
	folded=false
	selected=-1
	go_back()
	audio.play("deploy")
	if build_col>=0:
		fx.append({"type":"summon","slot":game.board.size()-1,"kind":game.bag[0],"age":0.0,"life":.55})
	notify_player("%s    ·    容量 %d"%[message,game.board.size()],board_y-69)
	tip_time=1.4
	reclaim_col=-1

func try_summon(idx: int,column:=-1):
	if game.summon(idx,column):
		selected = -1
	else:
		notify_player("阵地已满，合成或回收守卫" if not game.board.has(null) and game.ramp.price()>0 else "晶石不足，击退敌人可获得晶石",board_y-90)

func go_back():
	hot.clear()
	queue_redraw()
	cancel_pointer()
	if modal in ["route","draft","restore"]:
		return
	if modal=="market" and not quote.is_empty():
		quote = {}
		return
	if modal=="plans":
		if plans.confirm!="":
			plans.confirm=""
		else:
			modal=plans.source
	elif modal=="construction":
		modal="rampart"
	elif modal in ["team_links","deployment"]:
		modal="formation"
	elif modal=="marks":
		modal=marks_origin
	elif modal=="key_art":
		modal = "credits"
	elif modal=="credits":
		modal = "settings"
	elif modal=="outcome":
		home()
	elif modal=="pause":
		modal = ""
	elif modal!="":
		if modal=="help":
			drill=null
		modal = previous
		previous = ""
	elif mode=="battle":
		modal = "pause"
	else:
		open_info("exit")

func fit_space(space:Rect2):
	if space.has_area():
		cancel_pointer()
		super.fit_space(space)

func _notification(what):
	if what==NOTIFICATION_OS_MEMORY_WARNING:
		sprites.clear()
		var keep:=["item"]
		if mode=="battle" and game!=null:
			keep.append_array([Gallery.ARENAS[game.region],"guard","vanguard","elite","rift","sand","rampart"])
		else:
			keep.append_array(["sky","portrait","isle","oath"])
		gallery.trim(keep)
		queue_redraw()
	elif what==NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		fit_screen()
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_pointer()
		if mode=="battle" and modal=="" and game.state=="live":
			modal="pause"

func cancel_pointer():
	stroke.reset()
	merge_tray.reset()
	deploying=false
	layout_drag=-1
	layout_drop=-1
	pressed = ""
	drag = -1
	dragging = false
	pointer_id = -2

func pointer_action(p: Vector2,id: int,action: int):
	if action==1:
		if pointer_id!=-2 or not Rect2(0,0,720,h).has_point(p):
			return
		pointer_id = id
		pin = p
		pointer = p
		pressed = query(p)
		if modal=="construction" and pressed=="stroke_wall":
			stroke.begin(hot[pressed],blueprint.proposal,blueprint.minimum,p)
		elif modal=="drill_menu" and pressed=="stroke_drill":
			stroke.begin(hot[pressed],training.heights,[1,1,1,1,1,1],p)
		if mode=="battle" and modal=="" and pressed=="":
			drag = slot_at(p)
		return
	if id!=pointer_id:
		return
	pointer = p
	if stroke.active():
		stroke.sample(p)
		if action<0:
			if stroke.column>=0 and stroke.draft!=stroke.start:
				if modal=="construction" and pressed=="stroke_wall":
					blueprint.stage(stroke.draft)
					audio.play("deploy")
				elif modal=="drill_menu" and pressed=="stroke_drill":
					training.stage(stroke.draft)
					audio.play("deploy")
			cancel_pointer()
		return
	if pressed=="open_front" and folded and mode=="battle" and modal=="":
		if merge_tray.lane<0 and pin.y-p.y>=32:
			merge_tray.begin(game,clampi(floori((pin.x-27)/222),0,2))
			tip_time=0
		if merge_tray.lane>=0:
			if action<0:
				merge_tray.release(game,p,board_y)
				cancel_pointer()
			return
	if pressed=="summon" and not deploying and mode=="battle" and modal=="":
		# A slight jitter inside the command is still a tap. Once the
		# finger leaves it, coming back must never spend by accident.
		if p.distance_to(pin)>26 and not hot.get("summon",Rect2()).grow(9).has_point(p):
			deploying=true
			tip_time=0
			selected=-1
	if modal=="deployment":
		drag_station(pressed,p,p.distance_to(pin))
	if drag>=0 and game!=null and game.board[drag]!=null and p.distance_to(pin)>18:
		dragging = true
		selected = drag
	if action==0:
		return
	var key := pressed
	var src := drag
	var moved := dragging
	var aimed:=deploying
	var from_cell:=layout_drag
	var to_cell:=layout_drop
	cancel_pointer()
	var drop:=query(p)
	if aimed:
		if mode=="battle" and modal=="":
			var order:=summon_target(p)
			if order.allowed:
				try_summon(order.slot,order.column)
			elif order.lane>=0:
				notify_player(order.reason+"，未消耗晶石",board_y-73)
	elif modal=="deployment" and from_cell>=0:
		if layout.replace(layout.arrange(from_cell,to_cell)):
			audio.play("deploy")
	elif modal=="help" and manual_tab==0 and key.begins_with("practice_card") and drop.begins_with("practice_card") and key!=drop:
		marked_card=int(key.right(1))
		dispatch(drop)
	elif key!="" and key==drop:
		audio.play("select")
		dispatch(key)
	elif mode=="battle" and modal=="":
		var dst := slot_at(p,moved)
		if dst<0:
			selected = -1
			var lane:=clampi(floori((p.x-27)/222),0,2)
			if key=="" and not moved and p.distance_to(pin)<35 and p.y>106 and p.y<lane_y(lane) and game.state=="live":
				if game.focus(target_at(p)):
					audio.play("select")
		elif moved:
			game.move(src,dst)
			selected = -1
		elif src==dst:
			if selected==dst:
				selected = -1
			elif selected>=0:
				game.move(selected,dst)
				selected = -1
			elif game.board[dst]!=null:
				selected = dst
				audio.play("select")
			else:
				try_summon(dst)

func _input(ev):
	if ev is InputEventKey and ev.is_pressed() and not ev.echo:
		if ev.keycode==KEY_ESCAPE:
			go_back()
		elif mode=="battle" and modal=="" and pointer_id==-2:
			match ev.keycode:
				KEY_SPACE: dispatch("start" if game.state=="ready" else "pause")
				KEY_Q: dispatch("summon")
				KEY_R: dispatch("rampart")
				KEY_F: dispatch("fold")
				KEY_E:
					if game.state=="live":
						dispatch("skill")
				KEY_TAB: dispatch("speed")
		elif modal=="pause" and ev.keycode==KEY_SPACE:
			dispatch("resume")
	elif ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT:
		pointer_action(to_local(ev.position),-1,1 if ev.pressed else -1)
	elif ev is InputEventMouseMotion:
		pointer_action(to_local(ev.position),-1,0)
	elif ev is InputEventScreenTouch:
		if ev.canceled:
			if pointer_id==ev.index:
				cancel_pointer()
		else:
			pointer_action(to_local(ev.position),ev.index,1 if ev.pressed else -1)
	elif ev is InputEventScreenDrag:
		pointer_action(to_local(ev.position),ev.index,0)
