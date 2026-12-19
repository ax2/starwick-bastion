extends "res://ui/report_view.gd"

const Stars = Growth.Stars
const GLYPHS = ["solar","lunar","cog"]

func star_menu(cy: float,who: int):
	var y := cy-562
	var hero = Tactics.HEROES[who]
	var lv: int = profile.p.leaders[who]
	var color := Color(hero.color)
	var path: Array = profile.p.constellations.slice(3*who,3*who+3)
	panel(Rect2(24,y,672,1124),Color("0b1934"),color,33,3)
	glow(Vector2(142,y+158),144,Color(color,.30))
	for j in range([5,14,28][quality]):
		var p := Vector2(54+fposmod(139*j,625),y+30+fposmod(j*65,226))
		mark(p,3+1.5*sin(t*1.6+j),Color(color,.59))
	sprite("portrait",who,Vector2(159,y+140),224)
	label(hero.name+"的星盘",445,y+63,39,color,342,5)
	icon(0,317,y+127,47)
	label(str(profile.p.gold),389,y+127,26,GOLD,95)
	label("Lv.%d / 30"%lv,560,y+127,26,CREAM,177)
	if lv<Growth.LIMITS[0]:
		var price := Growth.cost(0,lv)
		button("star_train",Rect2(270,y+167,370,83),"升级   %d 金币"%price,"gold" if profile.p.gold>=price else "dark",26)
	else:
		panel(Rect2(273,y+167,365,76),Color("153452"),GOLD,24)
		label("已达满级",456,y+204,27,GOLD)
	for i in range(3):
		var ready: bool = lv>=Stars.LEVELS[i]
		var yy := y+294+233*i
		var status := "未解锁" if not ready else ("请选择" if path[i]==0 else "已点亮")
		draw_line(Vector2(71,yy),Vector2(211,yy),EDGE,2)
		draw_line(Vector2(509,yy),Vector2(649,yy),EDGE,2)
		label("Lv.%d    ·    "%Stars.LEVELS[i]+status,360,yy,23,TEAL if ready else BLUE,280)
		for col in range(2):
			var idx := i*2+col
			var x := 205+310*col
			var def = Stars.DATA[who*6+idx]
			var active: bool = path[i]==col+1
			var r := Rect2(x-146,yy+33,292,163)
			var key := "star_pick"+str(idx)
			interactive(key,r)
			var shade := Color("24486b") if active or pressed==key else (Color("172e51") if ready else Color("162640"))
			panel(r,shade,color if active else EDGE,22,3 if active else 2)
			var pos := Vector2(x-78,yy+88)
			if active:
				glow(pos,94,Color(color,.45+.12*sin(t*3)))
				mark(Vector2(x+116,yy+60),15,GOLD)
			sprite(GLYPHS[who],idx,pos,91,Color.WHITE if ready else Color("bdc9e6"))
			label(def[0],x+39,yy+83,30,GOLD if active else (CREAM if ready else BLUE),117)
			label(def[1],x,yy+159,21,CREAM if ready else BLUE,271)
	label("每行选一项，免费切换    ·    每日挑战不生效",360,y+990,22,TEAL,606)
	button("back",Rect2(72,y+1020,576,79),"返回英雄","blue",28)

func star_action(key: String,who: int):
	var msg := ""
	if key=="star_train":
		msg=Growth.train(profile,0,who)
		if msg.begins_with("已") and profile.p.leaders[who] in Stars.LEVELS:
			msg="已解锁新星位！选择一颗星点亮"
	elif key.begins_with("star_pick"):
		msg=Stars.choose(profile,who,int(key.right(1)))
	if msg!="":
		if msg.begins_with("已"):
			audio.play("deploy")
		notify_player(msg,h*.5-301)
