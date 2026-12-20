extends "res://ui/market_view.gd"
const Trials = preload("res://core/trials.gd")
const Voyage = Trials.Voyage
var expedition_depth := 1
var trial := 0

func trials_menu(cy: float):
	var y := cy-530
	panel(Rect2(29,y,662,1060),NIGHT,GOLD,32,3)
	label("星门试炼",360,y+63,44,GOLD)
	title_rule(y+121)
	var day := Market.day(utc)
	var data = Trials.DAILY_RULES[day%4]
	var best := "最快 %.1f 秒"%(profile.p.rush_ms/1000.0) if profile.p.rush_ms else "尚未通关"
	var record := "今日 %d 分"%profile.p.daily_score if profile.p.daily_day==day else "今日未完成"
	var details = [
		["最高 %d 波"%profile.p.best,"每五波更换战场与首领，难度持续增长。","暂停后可撤离，保留已经守住的波次。"],
		[best,"连续击破巨像、女皇和魔龙。","每战后选一次赐福，任一首领突破即失败。"],
		[record,data[0]+"  ·  "+data[1],"固定英雄与阵容，不带养成和补给。"]
	]
	for j in range(3):
		var v := y+249+j*224
		var r := Rect2(58,v-103,604,207)
		interactive("trial"+str(j+1),r)
		var color := Color(["79e9ff","ff9c88","f7ce79"][j])
		panel(r,Color("274372") if pressed=="trial"+str(j+1) else Color("172d50"),color,22,2)
		var draw_r := Rect2(72,v-93,127,181)
		draw_texture_rect(gallery.sheet(Gallery.ARENAS[[0,2,1][j]]),draw_r,false,Color("93a7cc"))
		glow(draw_r.get_center(),77,Color(color,.75))
		if j==2:
			sprite("leader",day%3,draw_r.get_center(),118)
		else:
			sprite("rift",[7,8][j],draw_r.get_center(),123)
		label(Trials.NAMES[j+1],335,v-74,32,color,212)
		label(details[j][0],543,v-74,23,GOLD,186)
		label(details[j][1],425,v-21,24,CREAM,423)
		label(details[j][2],425,v+19,22,BLUE,424)
		label("准备迎战   >",424,v+73,24,color)
	button("voyage",Rect2(58,y+817,288,82),"星海远征","mint",27,15)
	button("drill_menu",Rect2(358,y+817,304,82),"演练 6 至 24 人","gold",25,5)
	label("每日轮换剩余   "+Market.countdown(utc),360,y+925,22,TEAL)
	button("back",Rect2(75,y+961,570,75),"返回主城","blue",28)

func create_run(seed_value: int,place: int,step: int,selected_hero: int,automatic: bool) -> Game:
	if trial==Trials.Kind.DRILL:
		var player:Dictionary=profile.p
		var scene:int=training.scene
		var practice:=Game.new(5561+scene,scene,selected_hero,4 if scene==3 else 0,Growth.party(player))
		Growth.prepare(practice,player)
		training.place(practice)
		practice.tactics.automatic=automatic
		return practice
	update_market_time()
	var day := Market.day(utc)
	if trial!=Trials.Kind.STORY:
		place=0
		step=0
	if trial==Trials.Kind.DAILY:
		selected_hero=day%3
		seed_value=day*479+19
		place=day%3
	var picks: Array = C.DEFAULT_LINEUP if trial==Trials.Kind.DAILY else Growth.party(profile.p)
	var cells:Array=Game.Deployment.DEFAULT
	if trial!=Trials.Kind.DAILY:
		cells=Game.Deployment.extract(profile.p.deployments,profile.p.party)
	var slim:bool=trial!=Trials.Kind.DAILY and profile.p.compact_start[profile.p.party]==1
	var run := Game.new(seed_value,place,selected_hero,step,picks,cells,slim)
	Trials.setup(run,trial,day,expedition_depth)
	if trial!=Trials.Kind.DAILY:
		Growth.prepare(run,profile.p)
	run.tactics.automatic = automatic
	return run
