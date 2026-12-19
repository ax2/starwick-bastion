extends "res://ui/oath_view.gd"
const Inscription=Growth.Marks

var marks_origin:=""
var mark_preview:=[]
var mark_index:=0

func preview_marks(origin: String):
	marks_origin=origin
	mark_preview=profile.p.marks.duplicate()
	mark_index=Growth.party(profile.p)[0]

func engraving_menu(cy: float):
	var y:=cy-586
	var owned:=Pacts.total(profile.p.honors)
	var free:=owned-Inscription.expense(mark_preview)
	panel(Rect2(21,y,678,1172),NIGHT,GOLD,30,3)
	label("守 卫 刻 印",209,y+63,39,GOLD,312)
	icon(2,423,y+63,56)
	label("可用 %d / %d"%[free,owned],548,y+65,26,TEAL,192)
	label("完成战役誓约获得印记，退阶全额返还",360,y+125,24,BLUE,603)
	for id in range(10):
		var rank: int=mark_preview[id]
		var key:="engrave"+str(id)
		var keep:=id==Inscription.KEEP
		var p:=Vector2(360,y+661) if keep else Vector2(160+200*(id%3),y+227+148*floori(id/3.0))
		var r:=Rect2(p-Vector2(294,45),Vector2(588,90)) if keep else Rect2(p-Vector2(94,69),Vector2(188,138))
		var current: bool=mark_index==id
		var shade:=GOLD if keep else Color(C.GUARDS[id].color)
		interactive(key,r)
		panel(r,Color("284678" if current or pressed==key else "14294a"),GOLD if current else (Color(shade,.80) if rank else EDGE),19,4 if current else 2)
		if keep:
			icon(15,138,p.y,81)
			label("城心     ·     星泉",335,p.y,27,CREAM,266)
		else:
			glow(p-Vector2(26,12),72,Color(shade,.2 if not current else .49))
			sprite("elite" if rank==3 else "guard",id,p-Vector2(28,14),97)
			label(C.GUARDS[id].name,p.x+50,p.y-14,24,shade,59)
		for j in range(3):
			var at:=p+Vector2(145+32*j,0) if keep else p+Vector2(-30+30*j,45)
			gem(at,12 if j<rank else 10,INK)
			gem(at,10 if j<rank else 8,GOLD if j<rank else EDGE)
			if j<rank:
				mark(at,5,CREAM)
		if rank!=profile.p.marks[id]:
			mark(p+Vector2(271 if keep else 77,-27 if keep else -52),11,TEAL)
	var current_rank: int=mark_preview[mark_index]
	var name: String="城心" if mark_index==Inscription.KEEP else C.GUARDS[mark_index].name
	panel(Rect2(64,y+726,592,175),Color("0a1731"),EDGE,20)
	label("%s   ·   %s     %d / 3"%[name,Inscription.DATA[mark_index][0],current_rank],360,y+766,28,GOLD,546)
	label("当前    "+Inscription.description(mark_index,current_rank),360,y+814,23,CREAM,554)
	var future: String="已达满阶" if current_rank==3 else "下阶    "+Inscription.description(mark_index,current_rank+1)
	label(future,360,y+861,23,TEAL,555)
	var plus: String="升阶     −%d"%[current_rank+1] if current_rank<3 else "已满阶"
	button("unmark",Rect2(65,y+921,282,77),"退阶     +%d"%current_rank if current_rank>0 else "退阶","blue" if current_rank else "off",26)
	button("add_mark",Rect2(368,y+921,287,77),plus,"mint" if free>current_rank and current_rank<3 else "off",26)
	label("保存后新战斗生效    ·    每日挑战不使用刻印",360,y+1028,21,BLUE,607)
	button("back",Rect2(64,y+1060,158,80),"取消","dark",25)
	button("clear_marks",Rect2(235,y+1060,187,80),"全部重置","blue",25)
	button("save_marks",Rect2(435,y+1060,222,80),"保存刻印","gold",26)

func mark_action(key: String):
	if key.begins_with("engrave"):
		mark_index=int(key.right(1))
	elif key=="clear_marks":
		mark_preview=Inscription.blank()
	elif key in ["unmark","add_mark"]:
		var up:=key=="add_mark"
		var budget:=Pacts.total(profile.p.honors)
		if Inscription.change(mark_preview,mark_index,up,budget):
			audio.play("deploy" if up else "select")
		else:
			var text: String="已达满阶" if mark_preview[mark_index]==3 else "印记不足，挑战更高重数的誓约"
			notify_player(text if up else "当前尚未点亮",h*.5+120)
