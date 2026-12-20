extends "res://ui/engraving_view.gd"

# This practice session never goes through launch, checkpoint or settlement.
const PAGES=["练习","克制","养成","玩法"]
const GUIDE=[
	[
		["合成和换位","同种同星合成时，会轰击落点所在路线。","不同守卫可换位。三星解锁专长，最高五星。"],
		["召唤与集火","击败敌军可得晶石，点空位召唤预告守卫。","点敌人让射程内的守卫集火，再点取消。"],
		["收起阵地","6 至 24 位，前 12 位免费补开。","拖动召唤补位，从路线条上滑合成，拖回取消。"]
	],
	[
		["看清出战倍率","伤害带 ! 表示克制，带 ↓ 表示被抵抗。","普通跨路支援造成 60% 伤害，五星全伤。"],
		["连锁攻击","让霜铃先减速，铜锤再重击触发碎冰。","换苍雷追击可短暂定身。"],
		["打断施法","在红色预警路合成，或在读条结束前","打掉首领最大生命的 34%。"]
	],
	[
		["三套编队","点「布阵」预设站位。首位守卫出战两次。","每组六次召唤，六位守卫各来一次。"],
		["英雄与工坊","英雄能升级，能开启自动施法。","3、10、20 级可选星位。工坊能训练守卫。"],
		["星火誓约","通关后叠加规则赚取印记。","在工坊为守卫或城心加点，随时全额返还。"]
	],
	[
		["战役与远征","每章第一关都能直接挑战。","远征有三次航线抉择，守完九波可升航阶。"],
		["无尽与连战","无尽守完首波后可暂停撤离结算。","首领连战要连续拦下三位首领。"],
		["挑战与演练","每日挑战固定英雄、阵容和召唤顺序。","试炼中的阵地演练可直接带 6 至 24 人练习。"]
	]
]
var manual_tab:=0
var drill
var marked_card:=-1
var merged_at:=-1.0

func reset_practice():
	drill=Game.new(310)
	drill.record_fx=false
	marked_card=-1
	merged_at=-1

func practice_card(side: int):
	if drill==null or drill.merges:
		return
	if marked_card<0:
		marked_card=side
	elif marked_card==side:
		marked_card=-1
	else:
		var slots:=[0,4]
		if drill.move(slots[marked_card],slots[side]):
			merged_at=t
			marked_card=-1
			audio.play("merge")

func learn_action(key: String):
	if key.begins_with("manual_tab"):
		manual_tab=int(key.right(1))
	elif key.begins_with("practice_card"):
		practice_card(int(key.right(1)))
	elif key=="practice_again":
		reset_practice()
	elif key=="practice_call" and drill.merges and not drill.summons:
		if drill.summon(0 if drill.board[0]==null else 4):
			audio.play("deploy")

func manual_panel(cy: float):
	var y:=cy-562
	panel(Rect2(23,y,674,1124),NIGHT,GOLD,30,3)
	label("作 战 手 册",360,y+61,42,GOLD)
	for i in range(PAGES.size()):
		button("manual_tab"+str(i),Rect2(53+i*156,y+116,146,78),PAGES[i],"gold" if manual_tab==i else "dark",27)
	var top:=y+218
	panel(Rect2(57,top,606,272),Color("091a36"),EDGE,22)
	if manual_tab==0:
		practice_panel(top)
	else:
		var content: Array=[
			[],
			[["guard",2,"霜铃减速"],["guard",4,"铜锤重击"],["rift",3,"铁卫碎冰"]],
			[["portrait",0,"英雄星盘"],["elite",0,"守卫训练"],["item",2,"誓约印记"]],
			[["item",15,"战役"],["isle",4,"远征"],["rift",8,"试炼"]]
		][manual_tab]
		for i in range(3):
			var x:=185+175*i
			var entry=content[i]
			var p:=Vector2(x,top+105+3*sin(t*1.8+i))
			glow(p,99,Color("3977c49a"))
			sprite(entry[0],entry[1],p,142)
			label(entry[2],x,top+213,24,TEAL,165)
			if i<2 and manual_tab==1:
				label(">",x+88,top+105,30,GOLD)
	for i in range(3):
		var info=GUIDE[manual_tab][i]
		var at:=y+544+143*i
		var ic: int=[[2,1,5],[13,11,4],[7,13,2],[15,3,9]][manual_tab][i]
		icon(ic,112,at+32,77)
		label(info[0],394,at,28,GOLD,450)
		label(info[1],399,at+39,23,CREAM,497)
		label(info[2],399,at+73,23,CREAM,497)
	if OS.has_feature("mobile"):
		label("从暂停菜单也能打开本手册，练习不影响进度",360,y+968,21,BLUE,603)
	else:
		label("空格 迎战或暂停   Q 召唤   E 技能   R 扩建   F 收起",360,y+968,22,BLUE,602)
	button("back",Rect2(78,y+1005,564,84),"返回","blue",29)

func practice_panel(top: float):
	if drill==null:
		return
	if drill.merges==0:
		for i in range(2):
			var key:="practice_card"+str(i)
			var p:=Vector2(211+298*i,top+111)
			var r:=Rect2(p-Vector2(85,87),Vector2(170,174))
			interactive(key,r)
			var chosen: bool=marked_card==i or pressed==key
			panel(r,Color("184162" if chosen else "112b48"),GOLD if chosen else TEAL,20,3)
			sprite("guard",0,p-Vector2(0,13),131)
			label("青羽    1 星",p.x,p.y+61,21,CREAM,160)
		var offset:=13*sin(t*5)
		var direction: int=1 if marked_card==0 else -1
		for n in [-1,0,1]:
			label("<" if direction<0 else ">",360+n*25+offset,top+108,31,GOLD)
		label("试着拖动合成，也可以依次点两名青羽" if marked_card<0 else "再点另一名青羽，完成合成",360,top+231,24,TEAL,562)
		if pressed.begins_with("practice_card") and pointer.distance_to(pin)>14:
			sprite("guard",0,menu_point(pointer)-Vector2(0,35),127,Color(1,1,1,.89))
		return
	var at:=Vector2(198,top+102)
	var unit=drill.board[0] if drill.board[0]!=null and drill.board[0].star==2 else drill.board[4]
	glow(at,99,Color("8af7b481"))
	sprite("guard",unit.kind,at,150)
	if t-merged_at<.65 and theme_fx:
		flare(at,(t-merged_at)/.65,110,TEAL)
	label("青羽    2 星",at.x,top+197,24,GOLD,187)
	if drill.summons==0:
		label("合成成功！",461,top+55,31,GOLD,276)
		label("练习晶石    %d"%drill.mana,461,top+111,24,TEAL,280)
		button("practice_call",Rect2(315,top+151,285,82),"召唤    %d"%drill.price(),"gold",26,1)
	else:
		var k: int=drill.board[0].kind if drill.board[0].star==1 else drill.board[4].kind
		sprite("guard",k,Vector2(343,top+103),108)
		label(C.GUARDS[k].name+"    1 星",343,top+197,21,BLUE,129)
		label("练习完成",519,top+61,26,GOLD,182)
		label("剩余 %d 晶石"%drill.mana,519,top+109,22,TEAL,186)
		button("practice_again",Rect2(426,top+151,190,82),"再练一次","mint",24)
