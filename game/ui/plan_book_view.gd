extends "res://core/plan_book.gd"

func handle(v,key:String):
	if confirm!="":
		if key=="book_yes":
			store_slot(v.profile,confirm=="erase")
		elif key=="book_no":
			confirm=""
		return
	var raw:int=v.profile.p.wall_plans[selected]
	var target:=choice(v.profile)
	if key in ["pick_plan0","pick_plan1","pick_plan2"]:
		select_slot(int(key.right(1)))
		return
	match key:
		"book_save":
			if raw==0:
				store_slot(v.profile,false)
			elif raw!=pack_shape(original):
				confirm="overwrite"
		"book_erase":
			if raw!=0:
				confirm="erase"
		"book_flip":
			if raw!=0:
				mirror=not mirror
				message=""
		"book_load","book_limit","book_free":
			if target.is_empty():
				return
			if source=="drill_menu":
				v.training.stage(target)
			else:
				var plan:Plan=v.blueprint
				var next:=protect(target,plan.minimum)
				if key!="book_load":
					var budget:int=0 if key=="book_free" else v.game.mana
					next=affordable(next,plan,v.game.ramp.heights,budget)
				plan.stage(next)
			v.go_back()

func routes(shape:Array) -> String:
	return "左 %d    中 %d    右 %d"%[shape[0]+shape[1],shape[2]+shape[3],shape[4]+shape[5]]

# Match the battlefield: two columns of one lane share their upper edge.
func diagram(v,r:Rect2,shape:Array,highlight:bool):
	var size:=r.size/Vector2(6,4)
	for i in range(6):
		var left:=r.position.x+i*size.x
		var n:=int(shape[i])
		var rows:=maxi(n,shape[i^1])
		var top:=r.end.y-rows*size.y
		var hue:Color=[v.TEAL,v.GOLD,v.BLUE][i>>1]
		if not highlight:
			hue=Color("8caada")
		for j in range(4):
			var p:=Vector2(left,r.position.y+j*size.y)
			var fill:=Color("0c162b")
			if j>=4-rows and j<4-rows+n:
				fill=Color(hue,.95 if j==4-rows else .58)
			v.panel(Rect2(p,size).grow(-1.6),fill,Color.TRANSPARENT,3)
		if i%2==0:
			v.draw_line(Vector2(left+2,top),Vector2(left+size.x*2-2,top),hue,2)
		elif i<5:
			v.draw_line(Vector2(left+size.x,r.position.y),Vector2(left+size.x,r.end.y),v.EDGE,1.5)

func strip(v,y:float,shape:Array,caption:String):
	v.panel(Rect2(50,y,620,147),v.INK,v.EDGE,19)
	diagram(v,Rect2(76,y+23,225,101),shape,true)
	v.label(caption+"  ·  %d 位"%Plan.capacity(shape),484,y+45,28,v.CREAM,314)
	v.label(routes(shape),484,y+98,25,v.TEAL,310)

func card(v,y:float,id:int):
	var x:=50.0+211*id
	var r:=Rect2(x,y,198,216)
	var lit:=selected==id
	var shape:=unpack_shape(v.profile.p.wall_plans[id])
	var ink:Color=v.GOLD if lit else v.BLUE
	var fill:=Color("243857" if lit else "0b1933")
	v.panel(r,fill,ink if lit else v.EDGE,20,3 if lit else 2)
	if lit:
		v.gem(Vector2(x+26,y+33),8,ink)
	v.label("方案 %d"%(id+1),x+99,y+33,25,ink,134)
	if shape.is_empty():
		v.draw_circle(Vector2(x+99,y+106),31,Color("142542"))
		v.draw_arc(Vector2(x+99,y+106),31,0,TAU,36,ink,2,true)
		for a in [Vector2(15,0),Vector2(0,15)]:
			v.draw_line(Vector2(x+99,y+106)-a,Vector2(x+99,y+106)+a,ink,3,true)
		v.label("空位",x+99,y+181,23,v.BLUE,165)
	else:
		diagram(v,Rect2(x+19,y+60,160,95),shape,lit)
		v.label("%d 位"%Plan.capacity(shape),x+99,y+181,24,v.CREAM,165)
	v.interactive("pick_plan"+str(id),r)

func paint(v,cy:float):
	var current:=choice(v.profile)
	if confirm!="":
		ask(v,cy)
		return
	var y:=cy-540
	var saved:=not current.is_empty()
	var same:=int(v.profile.p.wall_plans[selected])==pack_shape(original)
	v.panel(Rect2(23,y,674,1080),v.NIGHT,v.GOLD,33,3)
	v.label("阵 型 册",170,y+63,41,v.GOLD,225)
	v.button("back",Rect2(506,y+28,160,76),"返回","blue",26)
	strip(v,y+125,original,"待存阵型")
	var info:="仅保存六列排数，三支队伍共用"
	if not message.is_empty():
		info=message
	v.label(info,360,y+316,24,v.RED if failure and message!="" else v.BLUE,600)
	for i in range(SLOTS):
		card(v,y+355,i)
	var save_text:="存入方案 %d"%(selected+1)
	if same:
		save_text="已存入"
	v.button("book_save",Rect2(50,y+592,250,80),save_text,"off" if same else ("mint" if saved else "gold"),26)
	v.button("book_erase",Rect2(311,y+592,123,80),"清空","dark" if saved else "off",23)
	v.button("book_flip",Rect2(445,y+592,225,80),"恢复朝向" if mirror else "左右翻转","mint" if mirror else ("blue" if saved else "off"),24)
	if not saved:
		v.panel(Rect2(50,y+708,620,330),v.INK,v.EDGE,21)
		v.sprite("leader",v.hero,Vector2(360,y+783),117)
		v.label("保存阵型，下一局继续用",360,y+880,30,v.GOLD,575)
		v.label("演练与多列调整都能打开阵型册",360,y+935,24,v.CREAM,562)
		v.label("不会带走守卫、星级或晶石",360,y+982,23,v.BLUE,560)
	elif source=="drill_menu":
		strip(v,y+707,current,"翻转试阵" if mirror else "演练预览")
		v.label("由当前队伍填满阵位，回到演练后可撤销",360,y+906,24,v.BLUE,615)
		v.button("book_load",Rect2(50,y+955,620,86),"套用到演练    ·    %d 人"%Plan.capacity(current),"gold",28)
	else:
		battle_preview(v,y,current)

func battle_preview(v,y:float,shape:Array):
	var plan:Plan=v.blueprint
	var g=v.game
	var target:=protect(shape,plan.minimum)
	var kept:=Plan.capacity(target)-Plan.capacity(shape)
	var free:=affordable(target,plan,g.ramp.heights,0)
	var limited:=affordable(target,plan,g.ramp.heights,g.mana)
	var cost:=plan.quote(target)
	var gap:int=cost-g.mana
	var caption:="翻转预览" if mirror else "套用预览"
	if kept>0:
		caption="保留驻守"
	strip(v,y+701,target,caption)
	var amount:="免费"
	if gap>0:
		amount="需 %d 晶石，差 %d"%[cost,gap]
	elif cost!=0:
		amount=("花费" if cost>0 else "退回")+" %d 晶石"%absi(cost)
	if kept>0:
		amount="为驻守多留 %d 位   ·   "%kept+amount
	v.label(amount,360,y+882,24,v.RED if gap>0 else v.TEAL,610)
	v.label("套用只更改预览，返回多列调整后确认生效",360,y+922,22,v.BLUE,610)
	if cost<=0:
		v.button("book_load",Rect2(50,y+955,620,86),"套用到多列调整    ·    %d 位"%Plan.capacity(target),"gold",27)
		return
	var three:bool=gap>0 and limited!=free
	var width:=200 if three else 305
	v.button("book_free",Rect2(50,y+955,width,86),"不加价  %d 位"%Plan.capacity(free),"mint",24)
	if three:
		v.button("book_limit",Rect2(260,y+955,width,86),"按余额  %d 位"%Plan.capacity(limited),"gold",24)
	v.button("book_load",Rect2(670-width,y+955,width,86),"全部  %d 位"%Plan.capacity(target),"blue" if gap>0 else "gold",25)

func ask(v,cy:float):
	var y:=cy-337
	var erase:=confirm=="erase"
	var shape:=unpack_shape(v.profile.p.wall_plans[selected])
	v.panel(Rect2(23,y,674,674),v.NIGHT,v.GOLD,31,3)
	v.label(("清空" if erase else "覆盖")+"方案 %d？"%(selected+1),360,y+66,36,v.GOLD,604)
	strip(v,y+127,shape,"原有阵型")
	if erase:
		v.label("清空后无法找回这份方案",360,y+361,28,v.CREAM,573)
	else:
		strip(v,y+309,original,"改为")
	v.label("此操作只修改阵型册，不会改变当前战场",360,y+503,23,v.BLUE,602)
	v.button("book_no",Rect2(53,y+547,274,87),"取消","blue",27)
	v.button("book_yes",Rect2(338,y+547,328,87),"确认清空" if erase else "确认覆盖","red",27)
