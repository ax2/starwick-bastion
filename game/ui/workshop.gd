extends "res://ui/field.gd"
const Growth = preload("res://core/growth.gd")
var section := 0
var training_page := 0
var profile

func workshop(cy: float):
	var y := cy-564
	panel(Rect2(22,y,676,1128),NIGHT,GOLD,28,3)
	label("要塞工坊",212,y+65,41,GOLD)
	icon(0,469,y+67,48)
	label(str(profile.p.gold),559,y+67,29,GOLD,126)
	for i in range(5):
		button("section"+str(i),Rect2(41+128*i,y+122,124,79),["英雄","守卫","研究","遗物","天赋"][i],"gold" if section==i else "dark",26)
	var count: int = Growth.SIZES[section] if section!=4 else 3
	var first := 6 if section==1 and training_page else 0
	count=mini(6,count-first)
	var spacing := 120.0 if count==6 else 202.0
	for i in range(count):
		var center := y+223+spacing*(i+.5)
		upgrade_row(center,i+first,spacing)
	var info: String = [
		"英雄 Lv.3 解锁天赋，最高可升至 Lv.30",
		"训练每级伤害 +2.5%    ·    最高 Lv.20",
		"研究对全队永久生效    ·    最高 Lv.8",
		"遗物槽 %d / 2    ·    效果按等级累加"%(2-profile.p.slots.count(0)),
		"英雄升至 Lv.3 可用    ·    全队共用一项天赋"
	][section]
	if count==3:
		if section==4:
			label("英雄未达到等级时，选中的天赋暂不生效",360,y+895,23,GOLD,566)
		else:
			label("强化效果从下一场战斗开始生效",360,y+895,24,GOLD,580)
	if section==1:
		label(info,224,y+983,23,TEAL,348)
		button("training_page",Rect2(418,y+946,233,75),"前页   2 / 2" if training_page else "后页   1 / 2","mint",24)
	else:
		label(info,360,y+994,23,TEAL,604)
	button("back",Rect2(69,y+1031,252,74),"返回主城","blue",26)
	button("marks",Rect2(335,y+1031,318,74),"守卫刻印","mint",26,2)

func upgrade_row(y: float,i: int,spacing: float):
	var is_talent := section==4
	var is_gear := section==3
	var rank: int = 0 if is_talent else profile.p[Growth.GROUPS[section]][i]
	var limit: int = 1 if is_talent else Growth.LIMITS[section]
	var data: Array
	match section:
		0:
			var def = Tactics.HEROES[i]
			var boost := "技能威力 +%.1f%%"%[(rank-1)*3.5]
			if i==2:
				boost = "超载持续 %.1f 秒"%(6*minf(1.5,1+(rank-1)*.035))
			data = [def.name,boost,i]
		1:
			data = [C.GUARDS[i].name,"伤害 +%.1f%%"%[(rank-1)*2.5],i]
		2: data = Growth.RESEARCH[i]
		3: data = Growth.GEAR[i]
		_: data = Growth.TALENTS[i]
	var active: bool = (is_talent and profile.p.talent==i+1) or (is_gear and i+1 in profile.p.slots)
	var row := Rect2(47,y-spacing*.5+5,626,spacing-10)
	panel(row,Color("1d365b") if active else Color("172c4e"),GOLD if active else Color("365179"),19)
	var x := 227.0 if is_gear else 303.0
	var w := 205.0 if is_gear else 264.0
	var sz := 80.0 if is_gear else (89.0 if section==1 else 113.0)
	sprite("leader" if section==0 else ("guard" if section==1 else "item"),data[2],Vector2(94 if is_gear else 117,y),sz)
	var suffix := "" if is_talent else ("   Lv.%d"%rank if rank else "   未解锁")
	label(data[0]+suffix,x,y-21,25,CREAM,w)
	label(data[1],x,y+22,22,TEAL,w+8)
	if is_talent:
		button("talent"+str(i),Rect2(455,y-42,193,91),"已选择" if active else "选用","mint" if active else "blue",26)
		return
	if is_gear:
		button("equip"+str(i),Rect2(343,y-39,121,82),"卸下" if active else "装备","mint" if active else ("blue" if rank else "off"),23)
	var price := Growth.cost(section,rank)
	var enough: bool = profile.p.gold>=price
	var rect := Rect2(475,y-39,183,82) if is_gear else Rect2(446,y-44,208,96)
	var key := "upgrade"+str(i)
	if rank==limit:
		button(key,rect,"已满级","off",25)
	else:
		button(key,rect,"","gold" if enough else "dark")
		var p := rect.get_center()
		label("解锁" if rank==0 else "升级",p.x,p.y-20,22,INK if enough else CREAM)
		icon(0,p.x-38,p.y+13,30)
		label(str(price),p.x+20,p.y+13,22,INK if enough else RED,92)

func workshop_action(key: String):
	var index := int(key.right(1))
	if key=="training_page":
		training_page=1-training_page
		return
	if key.begins_with("section"):
		training_page=0
		section = index
		return
	var msg := ""
	if key.begins_with("upgrade"):
		msg = Growth.train(profile,section,index)
	elif key.begins_with("equip"):
		msg = Growth.equip(profile,index)
	elif key.begins_with("talent"):
		if profile.update({"talent":index+1}):
			msg = "已选择"+Growth.TALENTS[index][0]
		else:
			msg = "保存失败"
	if msg.begins_with("已"):
		audio.play("merge")
	notify_player(msg,h*.5+412)
