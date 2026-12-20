extends "res://ui/deployment_view.gd"
const Pacts = Game.Pacts
var pact_level:=0
var pact_mask:=0
var last_rule:=-1

func configure_oaths(id: int):
	pact_level=posmod(id,Pacts.Map.LEVELS.size())
	pact_mask=profile.p.honors[pact_level]
	last_rule=-1

func choose_oath(i: int):
	last_rule=i
	var next:=pact_mask^(1<<i)
	if not Pacts.valid(next):
		notify_player("至多选择三条，点已选项可以取消",h*.5+375)
		return
	pact_mask=next

func oath_menu(cy: float):
	var y:=cy-587
	panel(Rect2(21,y,678,1174),Color("0b1837"),GOLD,32,3)
	label("星 火 誓 约",220,y+60,41,GOLD,375)
	button("marks",Rect2(381,y+24,276,80),"刻印  %d / %d"%[Pacts.total(profile.p.honors),Pacts.Map.max_stars()],"mint",25,2)
	var active:=Pacts.tier(pact_mask)
	var cleared:=Pacts.tier(profile.p.honors[pact_level])
	var available:=Pacts.unlocked(profile.p,pact_level)
	var info=Pacts.Map.LEVELS[pact_level]
	button("pact_prev",Rect2(61,y+120,88,82),"<","blue",31)
	button("pact_next",Rect2(571,y+120,88,82),">","blue",31)
	label(Pacts.Map.index_label(pact_level)+"    "+info[0],360,y+145,30,CREAM,385)
	label("最高 %d 重   ·   每关可得 3 枚印记"%cleared if available else "通关本关后开放",360,y+189,21,TEAL if available else BLUE,390)
	for idx in range(6):
		var rule=Pacts.RULES[idx]
		var v:=y+283+107*idx
		var selected_rule: bool=(pact_mask & (1<<idx))!=0
		var color:=Color(["72eedc","dda0ff","86daff","94c3ff","ffbf61","ff9877"][idx])
		var r:=Rect2(54,v-50,612,100)
		var key:="pledge"+str(idx)
		interactive(key,r)
		panel(r,Color("27406b" if selected_rule or pressed==key else "13284b"),color if selected_rule else EDGE,19,3 if selected_rule else 2)
		var center:=Vector2(120,v)
		if selected_rule:
			glow(center,69,Color(color,.44))
		sprite("oath",idx,center,102)
		label(rule[0],229,v-21,27,color,102)
		label(rule[1],378,v+19,22,CREAM,410)
		var q:=Vector2(617,v)
		draw_circle(q,23,INK)
		draw_arc(q,23,0,TAU,32,color if selected_rule else EDGE,3,true)
		if selected_rule:
			draw_polyline(PackedVector2Array([q+Vector2(-11,0),q+Vector2(-4,8),q+Vector2(12,-8)]),TEAL,5,true)
		else:
			label("+",q.x,q.y-2,32,BLUE,35)
	panel(Rect2(55,y+888,610,139),Color("101f3c"),EDGE,20)
	var n:=maxi(0,active-cleared) if available else 0
	label("已选 %d / 3    ·    敌人生命 ×%.2f    ·    可得印记 %d"%[active,Pacts.SCALE[active],n],360,y+926,23,CREAM,580)
	var tip_text: String="自由叠加 1 至 3 条誓约，刷新纪录获得印记"
	if last_rule>=0:
		tip_text=Pacts.RULES[last_rule][0]+"    ·    "+Pacts.RULES[last_rule][2]
	label(tip_text,360,y+986,23,TEAL,578)
	button("back",Rect2(64,y+1048,210,88),"返回","blue",29)
	var label_text: String="开始挑战" if active else "请先选择誓约"
	var enabled: bool=active>0
	if not available:
		enabled=Pacts.Map.room(pact_level,profile.p.stars)
		label_text="前往普通战役" if enabled else "本关未解锁"
	button("pact_go",Rect2(290,y+1048,368,88),label_text,"gold" if enabled else "off",27,5)
