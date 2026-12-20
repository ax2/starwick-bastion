extends "res://ui/trial_view.gd"

var scout := 0

func sea_line(a: Vector2,b: Vector2,side: int):
	var turn := a.lerp(b,.5)+a.direction_to(b).orthogonal()*side*84
	var last := a
	for i in range(1,23):
		var p := a.bezier_interpolate(turn,turn,b,i/22.0)
		if i%2:
			draw_line(last,p,Color("0d193b"),7,true)
			draw_line(last,p,Color("ffe294"),3,true)
		last=p
	var phase := fposmod(t*.31,1.0)
	var pos := a.bezier_interpolate(turn,turn,b,phase)
	glow(pos,26,Color("ffbc55"))
	mark(pos,10,GOLD)

func voyage_menu():
	var foot := h-449.0
	var full := foot*1.08
	draw_texture_rect(gallery.sheet("sea"),Rect2(0,0,720,full),false)
	var points := [Vector2(517,full*.54),Vector2(191,full*.36),Vector2(562,full*.194)]
	var origin := Vector2(149,full*.799)
	for i in range(3):
		sea_line(origin,points[i],1 if i==1 else -1)
		origin=points[i]
	label("星 海 远 征",360,64,56,CREAM,430,11)
	label("S T A R W I C K    V O Y A G E",360,120,20,GOLD,420,5)
	button("back",Rect2(26,26,82,80),"<","dark",39)
	for i in range(3):
		var p: Vector2 = points[i]
		interactive("scout"+str(i),Rect2(p.x-125,p.y-64,250,181))
		var current := i==scout
		if current:
			var radius := 45.0+fposmod(t*18,23)
			draw_arc(p,radius,0,TAU,42,Color(GOLD,1-(radius-45)/24),3,true)
		var edge := GOLD if current else Color("7996c2")
		panel(Rect2(p.x-112,p.y+46,224,55),Color("0c1b35e6"),edge,24,2)
		gem(p+Vector2(-82,74),18,edge)
		label(str(i+1),p.x-82,p.y+73,21,INK)
		label(Voyage.SECTORS[i],p.x+17,p.y+73,26,edge,160)
	var total := 0
	for j in range(Voyage.ISLES.size()):
		total += (profile.p.charted>>j)&1
	panel(Rect2(251,foot-83,435,63),Color("06142ddc"),Color("5778ae"),26)
	label("已访 %d / 6 岛   ·   最高通关 %d 阶"%[total,profile.p.voyage_clear],469,foot-52,23,TEAL,406)
	panel(Rect2(21,foot,678,425),Color("0b1e3afa"),Color("d7b671"),32,3)
	sprite("rift",6+scout,Vector2(118,foot+80),123)
	label("第 %d 至 %d 波     ·     "%[1+scout*3,3+scout*3]+C.FOES[6+scout].name,420,foot+50,31,GOLD,447)
	label(C.REGIONS[scout].tip,420,foot+103,24,CREAM,453)
	title_rule(foot+158,574)
	var highest := Voyage.highest(profile.p)
	button("lower_depth",Rect2(55,foot+185,92,83),"<","blue" if expedition_depth>1 else "off",35)
	button("raise_depth",Rect2(573,foot+185,92,83),">","blue" if expedition_depth<highest else "off",35)
	label("第 %d 阶   ·   敌军生命 × %.2f"%[expedition_depth,Voyage.scale(expedition_depth)],360,foot+204,28,CREAM,403)
	label("每区选航线和赐福，首领突破即失败",360,foot+251,22,BLUE,405)
	button("trial4",Rect2(64,foot+292,592,105),"起航   ·   守住九波","gold",34,15)

func route_menu(cy: float):
	var y := cy-510
	draw_texture_rect(gallery.sheet("sea"),Rect2(0,0,720,h),false,Color("52678a"))
	panel(Rect2(29,y,662,1020),Color("081b37f4"),GOLD,31,3)
	label("选 择 航 线",360,y+70,42,GOLD)
	label("%s    ·    第 %d 阶    ·    已守住 %d 波"%[Voyage.SECTORS[game.region],game.depth,game.wave],360,y+137,25,CREAM)
	title_rule(y+185)
	for i in range(3):
		var x := 152+208*i
		var has_route: bool = i<game.routes.size()
		var selected_now: bool = i==game.region
		var color := GOLD if selected_now else (TEAL if has_route else EDGE)
		if i<2:
			draw_dashed_line(Vector2(x+55,y+268),Vector2(x+153,y+268),color,3,11,true)
		draw_circle(Vector2(x,y+268),49,INK)
		draw_arc(Vector2(x,y+268),49,0,TAU,48,color,3,true)
		if has_route:
			sprite("isle",game.routes[i],Vector2(x,y+265),88)
		else:
			label("?" if selected_now else str(i+1),x,y+268,39,color)
		label(Voyage.ISLES[game.routes[i]][0] if has_route else Voyage.SECTORS[i],x,y+355,22,color,173)
	for i in range(2):
		var ymid := y+522+i*251
		var id: int = game.choices[i]
		var data = Voyage.ISLES[id]
		var bounds := Rect2(62,ymid-111,596,222)
		var key := "isle"+str(i)
		interactive(key,bounds)
		var c := TEAL if i==0 else GOLD
		panel(bounds,Color("284d6a") if pressed==key else Color("142f4e" if i==0 else "352b44"),c,27,3)
		glow(Vector2(169,ymid),102,Color(c,.4))
		sprite("isle",id,Vector2(164,ymid-3),174)
		label(data[0],437,ymid-60,33,c,285)
		label(data[1],444,ymid,26,CREAM,373)
		label(data[2],444,ymid+55,23,RED,367)
		label(">",619,ymid-61,30,c)
	icon(4,99,y+951,54)
	label("红字威胁持续两波，随后进入下个战区",383,y+950,24,BLUE,510)
