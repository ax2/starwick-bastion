extends "res://ui/voyage_view.gd"

var report_page := 0
var report_lane := -1

func report_menu(cy: float):
	var y := cy-555
	panel(Rect2(26,y,668,1110),NIGHT,GOLD,34,3)
	label("战 场 详 情",360,y+60,41,GOLD)
	var name: String = game.contract[0] if game.kind==0 else Trials.NAMES[game.kind]
	if game.oaths:
		name+="  ·  %d 重誓约"%Game.Pacts.tier(game.oaths)
	if game.kind==Trials.Kind.VOYAGE:
		name+=" %d 阶"%game.depth
	label("%s    ·    第 %d 波    ·    %d 秒"%[name,game.wave,ceili(game.elapsed)],360,y+119,24,BLUE,560)
	for idx in range(4):
		button("report_tab"+str(idx),Rect2(51+156*idx,y+165,149,82),["伤害贡献","本局强化","联动防线","失守分析"][idx],"gold" if idx==report_page else "dark",24)
	match report_page:
		0: score_panel(y)
		1: perks_panel(y)
		2: lanes_panel(y)
		3: defense_report(y)
	if report_page==3 and game.state in ["lost","won","retired"] and game.kind not in [Trials.Kind.DAILY,Trials.Kind.DRILL]:
		button("back",Rect2(64,y+995,210,84),"返回","blue",28)
		button("post_team",Rect2(293,y+995,363,84),"调整出战阵容","gold",28,5)
	else:
		button("back",Rect2(82,y+995,556,84),"返回","blue",29)

func defense_report(y: float):
	var advice=game.audit.suggestion(game.lineup,report_lane)
	for lane in range(3):
		var v := y+337+128*lane
		var row=game.audit.lane_info(lane)
		var active: bool=row.foe>=0
		var shade:=RED if active else TEAL
		var r:=Rect2(56,v-58,608,116)
		interactive("inspect_lane"+str(lane),r)
		panel(r,Color("1b3456" if not active else "302942"),GOLD if lane==advice.lane else EDGE,21,3 if lane==advice.lane else 2)
		if active:
			sprite("rift",row.foe,Vector2(120,v),98)
		else:
			icon(4,120,v,79)
		var cause: String = "损失最多    "+C.FOES[row.foe].name+"  −%d"%row.peak if active else ("暂无明细" if game.audit.partial else "未受损")
		label(Game.DamageLog.LANES[lane],232,v-23,28,CREAM,107)
		label("突破 %d 次"%game.escapes[lane],350,v-23,22,BLUE,134)
		label("城防 −%d"%row.loss if active else ("无明细" if game.audit.partial else "城防完好"),520,v-23,25,shade if active else BLUE,176)
		label("›",630,v,37,GOLD if lane==advice.lane else BLUE,42)
		label(cause,405,v+25,23,shade if active else BLUE,445)
	var loss: int=game.audit.spells
	label("首领施法扣除 %d 城防     ·     成功打断 %d 次"%[loss,game.interrupted],360,y+697,24,RED if loss else TEAL,592)
	panel(Rect2(57,y+742,606,158),Color("0b1935"),GOLD,21)
	if advice.guard>=0:
		sprite("elite",advice.guard,Vector2(135,y+821),117)
	else:
		icon(4 if loss==0 else 5,135,y+821,94)
	label(advice.title,424,y+793,26,GOLD,433)
	if game.kind==Trials.Kind.DAILY and advice.guard>=0 and advice.guard not in game.lineup:
		advice.detail="阵容固定，点击威胁最大的敌人集火"
	label(advice.detail,424,y+849,23,CREAM,432)
	var note: String="旧记录仅保留突破次数，损失从续战后统计" if game.audit.partial else "点选路线查看对策    ·    城防修复后仍记录损失"
	label(note,360,y+946,22,BLUE,590)

func score_panel(y: float):
	var order: Array = game.lineup.duplicate()
	order.append(C.HERO_SOURCE)
	order.sort_custom(func(a,b): return game.hits_by_kind[a]>game.hits_by_kind[b])
	var total := 0
	for n in game.hits_by_kind:
		total += n
	var leader: int = game.hits_by_kind.max()
	for i in range(7):
		var id: int = order[i]
		var v := y+311+i*88
		var data = C.GUARDS[id] if id<C.HERO_SOURCE else Tactics.HEROES[game.tactics.hero]
		var amount: int = game.hits_by_kind[id]
		var pct := 100.0*amount/maxi(1,total)
		panel(Rect2(59,v-40,602,81),Color("20395b" if i==0 else "172c4e"),GOLD if i==0 and amount else EDGE,16)
		sprite("guard" if id<C.HERO_SOURCE else "leader",id if id<C.HERO_SOURCE else game.tactics.hero,Vector2(111,v),78)
		label(data.name,213,v-14,25,CREAM,113)
		if id<C.HERO_SOURCE:
			for j in range(game.marks[id]):
				gem(Vector2(264+17*j,v-15),7,TEAL)
		label(str(amount),436,v-14,25,Color(data.color),180)
		label("%.1f%%"%pct,589,v,25,GOLD if i==0 else BLUE,118)
		meter(Rect2(163,v+11,358,15),float(amount)/maxi(1,leader),Color(data.color))
	label("合计伤害  %d     ·     击退  %d     ·     合成  %d"%[total,game.kills,game.merges],360,y+920,24,TEAL,590)
	label("按实际扣血统计，英雄增益计入受益守卫",360,y+962,21,BLUE,588)

func perks_panel(y: float):
	var hero = Tactics.HEROES[game.tactics.hero]
	sprite("leader",game.tactics.hero,Vector2(105,y+318),92)
	label("%s Lv.%d   ·   %s × %d"%[hero.name,game.tactics.level,hero.skill,game.tactics.uses],395,y+295,27,GOLD,474)
	var name: String = Growth.TALENTS[game.talent-1][0] if game.talent>0 else "未激活"
	var bonus := "天赋  "+name+"   ·   攻速 × %.2f"%(game.speed_mod*game.tactics.attack_factor())
	label(bonus,396,y+337,23,TEAL,493)
	var names := Growth.Stars.labels(game.tactics.hero,game.sigils)
	if game.sigils!=[0,0,0]:
		if game.starred(Growth.Stars.DYNAMO):
			names+=" +%d%%"%roundi(game.dynamo_power()*100)
		label("星盘   "+names,360,y+378,22,CREAM,566)
	var count: int = game.tactics.earned.size()
	if count==0:
		icon(6,360,y+551,151)
		label("尚未获得赐福",360,y+683,32,CREAM)
		label("守住关键波次后，选择一项本局强化",360,y+738,24,BLUE,532)
	else:
		var spacing := minf(102.0,503.0/count)
		for idx in range(count):
			var info = Tactics.CARDS[game.tactics.earned[idx]]
			var v := y+406+spacing*(idx+.5)
			panel(Rect2(54,v-spacing*.5+2,612,spacing-4),Color("193153"),Color("345378"),12,1)
			icon(info[2],92,v,minf(65,spacing-7))
			label(info[0],202,v,23,GOLD,146)
			var hint: String = info[1]
			if game.mission==13 and game.tactics.earned[idx]==2:
				hint="城防上限 +3，本关禁疗"
			label(hint,463,v,22,CREAM,368)
	var footer := "赐福 %d 项   ·   效果持续至本局结束"%count
	if game.oaths:
		footer="誓约    ·    "+Game.Pacts.labels(game.oaths)
	if game.kind==Trials.Kind.VOYAGE and not game.routes.is_empty():
		var route := PackedStringArray()
		for id in game.routes:
			route.append(Voyage.ISLES[id][0])
		footer = "航线    "+"   >   ".join(route)
	label(footer,360,y+949,23,TEAL,589)

func links_table(top: float, pitch: float, team: Array, leader: int, sunmark: bool, counts:=[]):
	var order:=C.active_links(team,leader,sunmark)
	var ready:=order.size()
	for i in range(C.REACTIONS.size()):
		if not i in order:
			order.append(i)
	for row in range(order.size()):
		var id:int=order[row]
		var recipe=C.REACTIONS[id]
		var active:=row<ready
		var primer:=C.primer(id,team,leader,sunmark)
		var skill:=primer==C.HERO_SOURCE
		var finisher:bool=recipe[2] in team
		var v:=top+pitch*(row+.5)
		var r:=Rect2(59,v-pitch*.5+3,602,pitch-6)
		var edge:=Color("4e8c91" if active else "324966")
		panel(r,Color("173552" if active else "101f3a"),edge,15)
		if skill:
			sprite("leader",leader,Vector2(108,v),pitch*.83)
		else:
			sprite("guard",recipe[1],Vector2(108,v),pitch*.83,Color.WHITE if primer>=0 else Color("b6c6dc91"))
		label(">",154,v,22,GOLD if active else BLUE)
		sprite("guard",recipe[2],Vector2(201,v),pitch*.83,Color.WHITE if finisher else Color("b6c6dc91"))
		var status: String="可触发"
		if not counts.is_empty() and (active or counts[id]):
			status="触发 %d 次"%counts[id]
		elif skill and finisher:
			status=Tactics.HEROES[leader].skill+"起手"
		elif not active:
			var need:=PackedStringArray()
			if primer<0:
				need.append(C.GUARDS[recipe[1]].name)
			if not finisher:
				need.append(C.GUARDS[recipe[2]].name)
			status="缺 "+"、".join(need)
		label(recipe[0],327,v-18,27,GOLD if active else BLUE,118)
		label(status,542,v-18,21,TEAL if active else BLUE,192)
		label(recipe[3],448,v+17,21,CREAM if active else BLUE,388)

func lanes_panel(y: float):
	var a=game.ambush
	var sand:bool=a.opened+a.sealed>0 or a.active()
	if sand:
		label("沙隙   封印 %d 次    ·    伏兵 %d 批    ·    晶石 +%d"%[a.sealed,a.opened,a.sealed*a.REWARD],360,y+902,23,VIOLET,594)
	links_table(y+261,76 if sand else 81,game.lineup,game.tactics.hero,game.starred(Game.Stars.SUNMARK),game.reactions)
	label("突破   左 %d   中 %d   右 %d      ·      成功打断 %d 次"%[game.escapes[0],game.escapes[1],game.escapes[2],game.interrupted],360,y+949,24,GOLD,592)
