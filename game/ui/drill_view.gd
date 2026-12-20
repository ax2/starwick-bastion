extends "res://core/drill.gd"

func menu(v,cy:float):
	var y:=cy-577
	var party:Array=v.Growth.party(v.profile.p)
	v.panel(Rect2(23,y,674,1154),v.NIGHT,v.GOLD,32,3)
	v.label("阵 地 演 练",204,y+53,40,v.GOLD,298)
	v.sprite("leader",v.hero,Vector2(414,y+53),82)
	v.label("%s    ·    %d 人"%[["一队","二队","三队"][v.profile.p.party],count()],571,y+55,27,v.CREAM,184)
	for i in range(4):
		var picked:bool=heights.min()==i+1 and heights.max()==i+1
		v.button("ranks"+str(i+1),Rect2(49+i*157,y+106,151,75),["单排 6","双排 12","三排 18","满阵 24"][i],"gold" if picked else "blue",25)
	for lane in range(3):
		var n:int=heights[lane*2]+heights[lane*2+1]
		v.label(v.LANE_NAMES[lane]+"   %d 人"%n,155+205*lane,y+213,24,v.TEAL,195)
	for col in range(6):
		var x:=55+col*102
		v.button("deeper"+str(col),Rect2(x,y+241,96,74),"+" if heights[col]<4 else "已满","mint" if heights[col]<4 else "off",31 if heights[col]<4 else 22)
		v.button("shorter"+str(col),Rect2(x,y+625,96,74),"−" if heights[col]>1 else "首排","blue" if heights[col]>1 else "off",31 if heights[col]>1 else 22)
	board(v,party,y+322)
	for i in range(4):
		var x:=49+i*157
		var chosen:=i==scene
		var r:=Rect2(x,y+715,151,116)
		v.panel(r,Color("143c51" if chosen else "0c1a35"),v.TEAL if chosen else v.EDGE,16,3 if chosen else 2)
		v.interactive("course"+str(i),r)
		if chosen:
			v.glow(Vector2(x+76,y+754),62,Color(v.TEAL,.42))
		v.sprite("rift",SYMBOLS[i],Vector2(x+76,y+754),82)
		v.label(NAMES[i],x+76,y+806,23,v.TEAL if chosen else v.CREAM,143)
	v.label(GOALS[scene],360,y+865,25,v.CREAM,593)
	for i in range(4):
		v.button("pressure"+str(i),Rect2(49+i*157,y+898,151,77),PRESSURE[i],"gold" if i==pressure else "dark",26)
	v.label("%d 演练晶石   ·   不耗补给，不发奖励"%START_MANA,360,y+1009,23,v.BLUE,600)
	v.button("back",Rect2(51,y+1041,188,84),"返回","blue",27)
	v.button("rehearse",Rect2(254,y+1041,413,84),"准备演练    ·    %d 人"%count(),"gold",29,5)

func board(v,party:Array,y:float):
	var r:=Rect2(54,y,612,294)
	var arena=v.gallery.sheet(v.Gallery.ARENAS[scene])
	var w:float=arena.get_width()
	var h:float=w*r.size.y/r.size.x
	v.draw_texture_rect_region(arena,r,Rect2(0,arena.get_height()-h,w,h),Color("b9c8ef"))
	var stones=v.gallery.sheet("rampart")
	var pitch:=69.0
	for lane in range(3):
		var x:=54+204*lane
		var rows:=maxi(heights[lane*2],heights[lane*2+1])
		var top:=y+284-rows*pitch
		var src:=Rect2(lane*stones.get_width()/3.0,0,stones.get_width()/3.0,stones.get_height())
		v.draw_texture_rect_region(stones,Rect2(x,top,204,y+294-top),src)
		v.draw_line(Vector2(x+8,top+4),Vector2(x+196,top+4),v.GOLD,2,true)
		v.gem(Vector2(x+102,top+4),6,v.GOLD)
		if lane>0:
			v.draw_line(Vector2(x,y),Vector2(x,y+294),Color("9eccffe6"),2,true)
		for col in [lane*2,lane*2+1]:
			for row in range(heights[col]):
				var p:=Vector2(105+col*102,top+41+row*pitch)
				var id:=member(party,col,row)
				v.foothold(p,Color(v.C.GUARDS[id].color),false,false)
				v.sprite("guard",id,p,75)
	v.panel(r,Color.TRANSPARENT,Color("b6a075"),4,2)

func ready(v,y:float):
	var ink:Color=v.GOLD
	v.panel(Rect2(67,y-150,586,333),Color("0a1b36f5"),ink,31,3)
	v.label("演练   ·   "+NAMES[scene],360,y-96,38,ink,513)
	v.title_rule(y-50,370)
	v.sprite("leader",v.game.tactics.hero,Vector2(205,y+18),114)
	v.sprite("rift",SYMBOLS[scene],Vector2(515,y+18),107)
	v.label(PRESSURE[pressure],360,y+15,29,v.CREAM,158)
	v.label(GOALS[scene],360,y+99,26,v.TEAL,552)
	v.label("魔龙突破即失败，红色路线合成可打断" if scene==2 else "可自由合成和换位，结果仅供本次对比",360,y+145,22,v.BLUE,535)

func result(v,cy:float):
	var y:=cy-445.0
	v.panel(Rect2(36,y,648,890),v.NIGHT,v.GOLD,31,3)
	var accent:Color=v.TEAL if latest.met else (v.GOLD if latest.won else v.RED)
	var title:="目标达成" if latest.met else ("守住防线" if latest.won else "防线失守")
	v.label(title,360,y+65,46,accent,506)
	v.label("%s   ·   %s   ·   演练战报"%[NAMES[scene],PRESSURE[pressure]],360,y+128,25,v.CREAM,533)
	v.title_rule(y+177)
	var caption:="已达标" if latest.met else "未达标"
	v.label(caption+"   ·   "+GOALS[scene],360,y+223,25,accent,578)
	var labels:=["入场","城防","用时","合成"]
	for j in range(4):
		v.label(labels[j],248+110*j,y+289,22,v.BLUE,104)
	for i in range(2):
		var stats:Dictionary=latest if i==0 else previous
		var row:=y+364+i*114
		v.panel(Rect2(62,row-50,596,99),Color("172f4b" if i==0 else "0a1832"),v.EDGE,15)
		v.label("本次" if i==0 else "上次",128,row-16,25,v.GOLD if i==0 else v.BLUE,117)
		if stats.is_empty():
			v.label("同场景同难度再练一次即可对比",425,row,23,v.BLUE,443)
			continue
		var tag:="达标" if stats.met else ("守住" if stats.won else "失守")
		v.label("%s · %s"%[["一队","二队","三队"][stats.party-1],tag],128,row+18,19,v.TEAL if stats.met else (v.BLUE if stats.won else v.RED),115)
		var data:=["%d 人"%stats.count,"%d/%d"%[stats.gate,stats.max_gate],"%.1f 秒"%stats.seconds,str(stats.merges)]
		for j in range(4):
			v.label(data[j],248+110*j,row,24,v.CREAM,102)
	var note:="本轮击退 %d 名，漏防 %d 名"%[latest.kills,latest.leaks]
	if scene==2:
		note="击退 %d 名    ·    打断施法 %d 次"%[latest.kills,latest.stops]
	if scene==3:
		note="击退 %d 名    ·    封印沙隙 %d 次"%[latest.kills,latest.seals]
	v.label(note,360,y+576,26,v.TEAL,557)
	v.label("对比同难度的上轮记录，退出游戏后清除",360,y+620,21,v.BLUE,550)
	v.button("report",Rect2(75,y+659,570,81),"查看伤害与防守详情","dark",26,6)
	v.button("home",Rect2(75,y+763,153,87),"主城","blue",27)
	v.button("drill_menu",Rect2(239,y+763,198,87),"调整阵地","mint",27)
	v.button("battle",Rect2(448,y+763,197,87),"再练一次","gold",27)
