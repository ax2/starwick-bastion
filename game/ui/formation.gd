extends "res://ui/star_view.gd"

# Preview edits locally so backing out never changes the next battle.
var roster := []
var editing := 0
var drafts := []
var deploy_drafts:=[]
var size_drafts:=[]
var picked := -1
var viewed := -1

func edit_teams():
	editing=profile.p.party
	drafts.clear()
	deploy_drafts.clear()
	size_drafts=profile.p.compact_start.duplicate()
	for idx in range(Growth.PARTIES.size()):
		deploy_drafts.append(Game.Deployment.extract(profile.p.deployments,idx))
	for key in Growth.PARTIES:
		drafts.append(profile.p[key].duplicate())
	load_roster(drafts[editing])

func switch_party(idx: int):
	drafts[editing]=roster.slice(0,6)
	editing=idx
	load_roster(drafts[editing])

func save_teams(active_slots:=[],slim:=false) -> bool:
	drafts[editing]=roster.slice(0,6)
	var changes := {"party":editing,"deployments":[],"compact_start":size_drafts.duplicate()}
	if not active_slots.is_empty():
		changes.compact_start[editing]=int(slim)
	for slot in range(Growth.PARTIES.size()):
		changes[Growth.PARTIES[slot]]=drafts[slot]
		changes.deployments.append_array(active_slots if slot==editing and not active_slots.is_empty() else deploy_drafts[slot])
	return profile.update(changes)

func load_roster(picks: Array):
	roster=picks.duplicate()
	for i in range(C.GUARDS.size()):
		if i not in roster:
			roster.append(i)
	picked=-1
	viewed=-1

func exchange(index: int):
	if index<0 or index>=roster.size():
		return
	viewed=roster[index]
	if picked==index:
		picked=-1
	elif picked<0 or (picked>=6 and index>=6):
		picked=index
	else:
		viewed=roster[picked]
		roster[picked]=roster[index]
		roster[index]=viewed
		picked=-1
		audio.play("deploy")

func team_links_menu(cy: float, leader: int):
	var y:=cy-555
	var team:=roster.slice(0,6)
	var sunmark: bool=leader==0 and profile.p.constellations[2]==2
	var count:=C.active_links(team,leader,sunmark).size()
	panel(Rect2(26,y,668,1110),NIGHT,GOLD,33,3)
	label(["一队","二队","三队"][editing]+"    ·    联动预览",360,y+60,40,GOLD)
	label("%s出战    ·    当前搭配可触发 %d 组"%[Tactics.HEROES[leader].name,count],360,y+122,25,TEAL,587)
	links_table(y+157,94,team,leader,sunmark)
	label("从左到右攻击同一目标    ·    联动间隔 0.55 秒",360,y+952,23,BLUE,594)
	button("back",Rect2(80,y+997,560,82),"继续编队","blue",28)

func formation_menu(cy: float, leader: int):
	var y := cy-582
	panel(Rect2(23,y,674,1164),NIGHT,GOLD,33,3)
	label("编队",103,y+64,34,GOLD,104)
	var sunmark: bool=leader==0 and profile.p.constellations[2]==2
	var count:=C.active_links(roster.slice(0,6),leader,sunmark).size()
	button("team_links",Rect2(511,y+25,143,76),"联动 %d"%count,"mint",25)
	for n in range(3):
		var active := editing==n
		button("party"+str(n),Rect2(166+115*n,y+25,105,76),["一队","二队","三队"][n],"gold" if active else "dark",26)
		if n==profile.p.party:
			mark(Vector2(254+n*115,y+41),9,TEAL if not active else CREAM)
	label("点两人交换    ·    保存全部改动并启用当前队伍",360,y+127,22,BLUE,595)
	var captions := ["首 发    ·    左侧守卫额外出战一次","轮 换    ·    和首发一起加入召唤池","候 补    ·    本局不参与召唤"]
	for row in range(3):
		var v := y+174+224*row
		var color: Color = [GOLD,TEAL,BLUE][row]
		for side in [-1,1]:
			draw_line(Vector2(360+side*210,v),Vector2(360+side*290,v),Color(color,.52),2,true)
			gem(Vector2(360+side*210,v),6,color)
		label(captions[row],360,v,23,color,400)
		for col in range(3):
			var id := row*3+col
			var k: int = roster[id]
			var p := Vector2(160+200*col,v+111)
			var r := Rect2(p-Vector2(94,84),Vector2(188,168))
			var key := "pick"+str(id)
			interactive(key,r)
			var active := picked==id
			var shade := Color(C.GUARDS[k].color)
			var border := Color(color,.64) if row<2 else EDGE
			panel(r,Color("304971" if active or pressed==key else ("162d50" if row<2 else "101f3e")),GOLD if active else border,20,4 if active else 2)
			glow(p-Vector2(0,17),86,Color(shade,.52 if active else .24))
			sprite("guard",k,p-Vector2(0,18+int(active)*4*sin(5*t)),123 if active else 116)
			label(C.GUARDS[k].name,p.x-25,p.y+56,26,CREAM,84)
			label("Lv.%d"%profile.p.units[k],p.x+43,p.y+57,19,shade,58)
			if active:
				mark(p+Vector2(74,-63),14+3*cos(t*5),GOLD)
			if id==0:
				panel(Rect2(p.x-89,p.y-80,51,34),Color("73432c"),GOLD,12)
				label("×2",p.x-64,p.y-64,21,GOLD,48)
	var box := Rect2(63,y+842,594,170)
	panel(box,Color("0b1935"),EDGE,20)
	if viewed>=0:
		var d = C.GUARDS[viewed]
		sprite("elite",viewed,Vector2(139,y+928),132)
		label(d.name+"    ·    "+d.role,427,y+881,27,Color(d.color),410)
		label(d.hint,427,y+925,24,CREAM,421)
		label("三星  "+C.ELITE[viewed],427,y+971,21,GOLD,420)
	else:
		label("每组六次召唤，六位守卫各出现一次",360,y+896,26,CREAM,540)
		var shape:=Game.Deployment.opening(deploy_drafts[editing],size_drafts[editing]==1)
		label(("精简开局" if size_drafts[editing]==1 else "双排开局")+"  %d 位    ·    点布阵调整"%shape.cells.size(),360,y+954,24,TEAL,550)
	button("back",Rect2(47,y+1040,116,87),"取消","dark",25)
	button("default_roster",Rect2(171,y+1040,142,87),"重置本队","blue",23)
	var changed:bool=size_drafts[editing]!=int(editing==0) or not Game.Deployment.equivalent(deploy_drafts[editing],Game.Deployment.starting(editing))
	button("enter_layout",Rect2(321,y+1040,140,87),"布阵","mint",27)
	if changed:
		mark(Vector2(442,y+1056),9,GOLD)
	button("save_roster",Rect2(469,y+1040,204,87),"启用"+["一队","二队","三队"][editing],"gold",26)
