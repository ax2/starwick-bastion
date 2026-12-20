extends "res://ui/hero_effects.gd"
const Game = preload("res://core/battle.gd")
const Tactics = preload("res://core/tactics.gd")
const Sounds = preload("res://ui/sound.gd")
var audio := Sounds.new()
var game
var selected := -1
var drag := -1
var dragging := false
var pointer := Vector2.ZERO
var speed := 1
var shake := 0.0
var fx := []
var show_damage := true
var rumble := true
var intro := 0.0
var first_lesson := false
var board_y: float:
	get: return h-541

func rowpos(i: int) -> Vector2:
	return Vector2(168+192*(i%3),board_y+78+int(i/3.0)*111)

func track(lane: int,progress: float) -> Vector2:
	# The boss wave reserves a strip for cast instructions, even if the
	# hero triggers a phase change immediately at the spawn point.
	var entry := 268.0 if game!=null and game.boss_wave() else 155.0
	return Vector2(168+lane*192,entry+(board_y-22-entry)*progress/1000.0)

func tile(i: int) -> Rect2:
	return Rect2(rowpos(i)-Vector2(91,52),Vector2(182,104))

func slot_at(p: Vector2) -> int:
	for i in range(9):
		if tile(i).grow(3).has_point(p):
			return i
	return -1

func process_effects(delta: float):
	intro = maxf(0,intro-delta)
	shake = maxf(0,shake-delta*32)
	for i in range(fx.size()-1,-1,-1):
		fx[i].age += delta
		if fx[i].age >= fx[i].life:
			fx.remove_at(i)
	if game == null:
		return
	var recent := {}
	for old in fx:
		if old.type=="hit" and old.age<.14:
			recent[old.id]=old
	for e in game.events:
		e.age = 0.0
		e.life = .35
		match e.type:
			"wave":
				intro = 1.35
				if game.boss_wave():
					audio.play("alarm")
			"summon":
				audio.play("deploy")
			"merge":
				audio.play("merge")
				e.life = .72
				if rumble:
					shake = 3.5
					if OS.has_feature("mobile"):
						Input.vibrate_handheld(35)
			"hero":
				audio.play("ultimate"+str(e.hero))
				e.life = 1.1
				if rumble:
					shake = 5
			"haste","shatter","dash","pin":
				e.life=.54
			"reaction":
				e.life = .69
				audio.play("deploy")
			"warning":
				e.life = .56
				audio.play("alarm")
			"interrupt":
				e.life = .91
				audio.play("skill")
			"shot":
				audio.play("attack"+str(e.kind))
				e.life = .20
			"arc":
				e.life = .21
			"hit":
				if e.amount==0:
					continue
				if recent.has(e.id):
					var note = recent[e.id]
					if e.amount>note.top:
						note.kind=e.kind
						note.top=e.amount
						note.affinity=e.affinity
					note.amount+=e.amount
					note.p=e.p
					continue
				e.top=e.amount
				recent[e.id]=e
				audio.play("impact")
				e.life = .48
			"breach":
				audio.play("break")
				if rumble:
					shake = 7
			"kill":
				if not theme_fx:
					continue
			"heal":
				e.life = .56
		if quality==0 and e.type in ["kill","heal"]:
			continue
		if e.type!="wave" and (fx.size()<[54,100,200][quality] or e.type in ["merge","interrupt","hero","breach"]):
			fx.append(e)
	game.events.clear()

func flare(pos: Vector2,ratio: float,radius: float,c: Color):
	var alpha := 1.0-ratio
	glow(pos,radius,Color(c,alpha*.79))
	draw_arc(pos,1+radius*ratio*.8,0,TAU,40,Color(c,alpha),4,true)
	if theme_fx:
		for j in range([0,5,11][quality]):
			var point := pos+Vector2.UP.rotated(j*TAU/11+ratio*.4)*radius*(.1+ratio)*(.68+.25*sin(j*80))
			mark(point,2+8*alpha,Color(c.lightened(.45),alpha))

func motes():
	if not theme_fx:
		return
	var region: int = game.region
	var rising := -1 if region==2 else 1
	var span := board_y-128
	for j in range([0,10,24][quality]):
		var p := Vector2(fposmod(j*97.4+sin(t*.8+j)*18,720),112+fposmod(109.0*j+t*(24+6*(j%6))*rising,span))
		var size := 2.4+1.5*sin(j+t*2)
		match region:
			0:
				if p.x<115 or p.x>605:
					mark(p,size*1.9,Color("ffeb96e0"))
					glow(p,18,Color("ffda6757"))
				else:
					draw_line(p,p+Vector2(6,4),Color("ffe49096"),size,true)
			1:
				mark(p,size*1.4,Color("c1edffd8"))
				draw_circle(p,size*.65,Color("ffffffdf"))
			3:
				var drift := Vector2(fposmod(p.x+t*72,720),p.y)
				draw_line(drift,drift+Vector2(8+4*size,2),Color("fff2a5a8"),size,true)
			2:
				glow(p,17,Color("ff77009f"))
				draw_line(p,p+Vector2(-3,6),Color("ffce63d3"),size,true)

func targeting(f):
	var p := track(f.lane,f.p)
	var outer := 77.0 if C.boss(f.kind) else 58.0
	for j in range(4):
		var angle := j*PI/2+t*1.8
		draw_arc(p,outer,angle,angle+.86,12,INK,8,true)
		draw_arc(p,outer,angle,angle+.86,12,GOLD,4,true)
		gem(p+Vector2.RIGHT.rotated(angle+.43)*outer,7,GOLD)
	label("集火",p.x,p.y+outer+15,24,GOLD,108,5)

func target_at(p: Vector2) -> int:
	var nearest := -1
	var best := INF
	for f in game.foes:
		var dist := p.distance_to(track(f.lane,f.p))
		if dist<best and dist<(94 if C.boss(f.kind) else 75):
			nearest = f.id
			best = dist
	return nearest

func effects():
	var active: Dictionary={}
	for e in fx:
		var a: float = e.age/e.life
		var c := Color(C.GUARDS[e.kind].color) if e.get("kind",C.HERO_SOURCE)<C.HERO_SOURCE else GOLD
		match e.type:
			"summon":
				flare(rowpos(e.slot),a,74,c)
			"merge":
				var p := rowpos(e.slot)
				var col := Rect2(p.x-86,114,172,p.y-114)
				draw_rect(col,Color(c,(1-a)*.28))
				for s in [-1,1]:
					var offset: Vector2 = Vector2.RIGHT*s*82*a
					draw_line(Vector2(p.x,114)+offset,p+offset,Color(c,1-a),4,true)
				var center := p.lerp(Vector2(p.x,114),minf(1,a*1.7))
				glow(center,154,Color(c,.9-a*.82))
				mark(center,42*(1-a),Color.WHITE)
				flare(p,a,134,c)
				label("%d 星  合成"%e.amount,p.x,p.y-63-40*a,28,Color(GOLD,1-a*.72),170,7)
			"shot":
				var from := rowpos(e.slot)-Vector2(0,22)
				var dest := track(e.lane,e.p)
				missile(from,dest,e.kind,e.star,a,c)
			"echo":
				var origin:=rowpos(e.slot)+Vector2(28,-30)
				missile(origin,track(e.lane,e.p),0,e.star,a,TEAL)
			"pierce":
				var begin := track(e.lane,e.y)
				var end := track(e.lane,e.p)
				draw_line(begin,end,Color(c,.45*(1-a)),15,true)
				draw_line(begin,end,Color(Color.WHITE,1-a),4,true)
				mark(begin.lerp(end,minf(1,a*1.7)),16*(1-a),GOLD)
			"inspire":
				var origin := rowpos(e.slot)
				var dest := rowpos(e.other)
				var note := origin.lerp(dest,minf(1,a*1.4))
				note.y-=sin(a*PI)*28
				glow(note,41,Color(c,.84*(1-a)))
				mark(note,13*(1-a),c)
				draw_arc(dest,30+18*a,0,TAU,18,Color(c,.7*(1-a)),3,true)
			"arc":
				bolt(track(e.x,e.y),track(e.lane,e.p),c,a)
			"hit":
				var p := track(e.lane,e.p)
				if a<.45:
					mark(p,(1-a)*23,Color.WHITE)
				if show_damage:
					var x: float = p.x+sin(e.id*42)*36
					var y: float = maxf(119,p.y-18-64*a)
					var ink := GOLD if e.affinity==1 else (BLUE if e.affinity==-1 else c.lightened(.26))
					var amount := str(e.amount)
					if e.affinity==1:
						amount+="!"
					elif e.affinity==-1:
						amount="↓"+amount
					label(amount,x,y,31 if e.affinity==1 else (26 if e.amount>=40 else 23),Color(ink,1-a*a),117,6)
			"hero":
				active=e
				hero_burst(e.hero,a)
			"reaction":
				var p := track(e.lane,e.p)
				resonance(p,e.combo,a)
				flare(p,a,97,c)
				label(C.REACTIONS[e.combo][0],p.x,p.y-60-a*75,30,Color(CREAM,1-a*.7),166,6)
			"haste","shatter","dash","pin":
				var pos := track(e.lane,e.p)
				var word: String = {"haste":"疾行","shatter":"碎壳","dash":"突进","pin":"阻止突进"}[e.type]
				var color := Color("dfa8ff") if e.type=="haste" else (TEAL if e.type=="pin" else GOLD)
				if e.type=="dash":
					var end := track(e.lane,e.p+155)
					for j in [-1,1]:
						draw_line(pos+Vector2(15*j,0),end+Vector2(15*j,0),Color(GOLD,1-a),7,true)
				else:
					flare(pos,a,108,color)
				label(word,pos.x,maxf(123,pos.y-44-a*54),26,Color(color,1-a*.7),146,6)
			"interrupt":
				flare(track(e.lane,500),a,188,TEAL)
				label("施法打断",360,board_y*.62-60*a,47,TEAL,420,8)
			"kill":
				flare(track(e.lane,e.p),a,63,GOLD)
			"heal":
				label("+",track(e.lane,e.p).x,track(e.lane,e.p).y-a*55,41,TEAL,64,5)
			"breach":
				draw_rect(Rect2(0,0,720,h),Color(.95,.15,.1,(1.0-a)*.32))
				flare(track(e.lane,1000),a,100,RED)

	if not active.is_empty() and game.cast_lane<0:
		hero_title(active.hero,active.age/active.life)

func hero_burst(which: int,a: float):
	var def = Tactics.HEROES[which]
	var color := Color(def.color)
	var center := Vector2(360,(board_y+110)*.5)
	var radius := (board_y-100)*.72*a
	if theme_fx and quality>0:
		draw_rect(Rect2(0,101,720,board_y-100),Color(color,.2*(1-a)))
		for i in range(3):
			var pos := track(i,1000*(1-minf(1,a*1.5)))
			glow(pos,186,Color(color,1-a))
			match which:
				0:
					var tip_at_y := Vector2(pos.x+52*sin(6*a),pos.y)
					draw_line(tip_at_y,track(i,1000),Color(color,(1-a)*.72),22,true)
					draw_line(tip_at_y,track(i,1000),Color(1,1,1,1-a),6,true)
					dawn_blade(tip_at_y,a,color)
				1:
					if i==0:
						frost_rune(center,radius,a,color)
				2:
					bolt(rowpos(i),pos,color,a)
					if i==0:
						drive_ring(center,radius*.98,a,color)
		draw_arc(center,maxf(1,radius),0,TAU,72,Color(color,(1-a)*.67),8,true)
		for j in range(17):
			mark(center+Vector2.RIGHT.rotated(j*TAU/17+a)*radius,16*(1-a),Color.WHITE)

func hero_title(which: int,a: float):
	var def=Tactics.HEROES[which]
	var color:=Color(def.color)
	var center := Vector2(360,(board_y+110)*.5)
	if a<.78:
		var p := center+Vector2(0,32)
		var slide: float = 1.0-pow(1.0-minf(1.0,a*7),3.0)
		var x: float = p.x-117-255*(1-slide)
		panel(Rect2(p.x-258,p.y-55,516,121),Color("0c193d"),color,39)
		draw_line(Vector2(8,p.y+65),Vector2(712,p.y+65),color,3,true)
		sprite("portrait",which,Vector2(x,p.y-52),232)
		label(def.title+"   ·   "+def.name,p.x+116,p.y-23,22,CREAM,248,3)
		label(def.skill,p.x+116,p.y+22,49,color,220,5)

func monster(f):
	var p := track(f.lane,f.p)
	var size := 109 if f.kind in [3,5] else 97
	var boss: bool = C.boss(f.kind)
	if boss:
		size = 159
	var phase: float = t*6+f.id*1.93
	p.x += sin(phase)*3
	ground_shadow(p+Vector2(0,size*.37),Vector2(size*.44,12),Color("040c2777"))
	p.y -= (13 if f.kind==2 else 6)*absf(sin(phase))
	if f.chill>0:
		glow(p,size*.86,Color("64eafa"))
		draw_arc(p,0.47*size,0,TAU,40,Color("aef9ff"),3,true)
	if f.stun>0:
		mark(p+Vector2(cos(t*11)*27,-size*.56),17,GOLD)
	if f.venom>0 or f.burn>0:
		for j in range(4):
			var col := Color("abfe6e") if f.venom>0 else Color("ff7c2b")
			mark(p+Vector2(sin(j*5+t*4)*37,34-fposmod(t*92+j*20,75)),8,col)
	sprite("rift",f.kind,p,size+f.flash*50,Color(1.6,1.45,1.6) if f.flash>.055 else Color.WHITE)
	var y := p.y-size*.54
	if not boss:
		meter(Rect2(p.x-36,y,72,11),f.hp/f.full,Color("ff5a63") if f.armor<=0 else Color("ffae52"))
	if f.kind==4:
		mark(p+Vector2(-35,-24),9,TEAL)
	if f.shell>0:
		draw_arc(p,50,0,TAU,38,Color("1a5d73"),6,true)
		draw_arc(p,50,0,TAU,38,Color("8afaf3"),3,true)
		for j in range(f.shell):
			var loc := p+Vector2(-13+j*26,44)
			gem(loc,11,INK)
			gem(loc,8,TEAL)
	if f.mark>0:
		var seal := p+Vector2(0,44 if not boss else 63)
		var purple := Color("eb96ff")
		gem(seal,16,INK)
		gem(seal,12,purple)
		gem(seal,7,INK)
		mark(seal,5,Color.WHITE)
		for side in [-1,1]:
			draw_line(seal+Vector2(11*side,0),seal+Vector2(side*25,-7),purple,4,true)
	if f.haste>0:
		for j in [-1,1]:
			var loc := p+Vector2(49*j,13+fposmod(t*83,18))
			draw_polyline(PackedVector2Array([loc+Vector2(-9,-10),loc,loc+Vector2(9,-10)]),INK,7,true)
			draw_polyline(PackedVector2Array([loc+Vector2(-9,-10),loc,loc+Vector2(9,-10)]),Color("eb96ff"),4,true)

func ground_shadow(p: Vector2,radii: Vector2,c: Color):
	draw_set_transform(p,0,radii)
	draw_circle(Vector2.ZERO,1,c)
	draw_set_transform(Vector2.ZERO)

func battlement():
	var y := board_y
	draw_rect(Rect2(0,y,720,h-y),NIGHT)
	draw_line(Vector2(0,y),Vector2(720,y),Color("ffd783"),6)
	for i in range(12):
		panel(Rect2(i*60+2,y-11,56,28),Color("344977"),Color("7085a7"),5,2)
	for x in [35,685]:
		panel(Rect2(x-25,y+4,50,351),Color("17294b"),Color("3c5480"),13)
		for j in range(3):
			var d := Vector2(x,y+79+111*j)
			gem(d,18,Color("536894"))
			gem(d,14,INK)
			mark(d,11,GOLD)
		icon(15,x,y-5,70)
	var target := slot_at(pointer) if dragging else -1
	for i in range(9):
		var r := tile(i)
		var p := rowpos(i)
		var u = game.board[i]
		var active: bool = selected==i or i==target
		var combo: bool = game.pair(selected,i)
		var edge := GOLD if active else (TEAL if combo else EDGE)
		if u != null and not active and not combo:
			edge = Color(C.RANK_COLOR[u.star]).darkened(.12)
		var base := Color("162747") if u==null else Color(C.GUARDS[u.kind].color).lerp(INK,.75)
		panel(r,base,edge,16,4 if active or combo else 2)
		panel(r.grow(-7),Color.TRANSPARENT,Color(edge,.35),12,1)
		if u==null:
			draw_circle(p,20,Color("273e65"))
			draw_line(p+Vector2(-11,0),p+Vector2(11,0),EDGE,4)
			draw_line(p+Vector2(0,-11),p+Vector2(0,11),EDGE,4)
			continue
		var color := Color(C.GUARDS[u.kind].color)
		if active or combo:
			glow(p,84,Color(edge,.28+.14*sin(t*5)))
		if drag==i and dragging:
			continue
		var lift: float = (u.kick*45 if u.kick>0 else 0)+sin(t*3+i)*2
		glow(p,52+u.star*5,Color(color,.55))
		if u.star==5:
			for j in range(8):
				var ang := t+j*PI*.25
				var arm := Vector2(cos(ang)*70,sin(ang)*40)
				draw_line(p+arm*.65,p+arm,Color("ffc460aa"),5,true)
		sprite("elite" if u.star>=3 else "guard",u.kind,p+Vector2(0,-4-lift),89+u.star*4)
		var grade := Color(C.RANK_COLOR[u.star])
		gem(p+Vector2(-67,-28),19,INK)
		gem(p+Vector2(-67,-28),16,grade)
		label(str(u.star),p.x-67,p.y-28,19,INK,26)
		for n in range(game.marks[u.kind]):
			gem(p+Vector2(-69,34-15*n),6,TEAL)
		for j in range(u.star):
			mark(p+Vector2(68,36-j*17),9,GOLD)
		if u.star>=3:
			for j in range(u.star):
				mark(p+Vector2(cos(j*2+t)*57,sin(j*2+t)*37),6,grade)
		if combo:
			label("合成",p.x,p.y+28,22,TEAL,120,5)

func header():
	panel(Rect2(0,-15,720,117),Color("091a35f5"),Color("c18f45"),12,2)
	icon(4,46,48,61)
	meter(Rect2(83,52,148,18),game.gate/float(game.max_gate),Color("59e3b4") if game.gate>3 else Color("ff7772"))
	label("城防  %d / %d"%[game.gate,game.max_gate],156,31,23,CREAM,159)
	var name := "第 %d / %d 波"%[game.wave,game.total] if game.total>0 else "无尽  %d 波"%game.wave
	var progress := float(game.spawned)/maxi(1,game.spawned+game.queue.size())
	var color := Color("fcb453")
	for f in game.foes:
		if C.boss(f.kind):
			progress=f.hp/f.full
			name=C.FOES[f.kind].name+" %d%%"%ceili(progress*100.0)
			color=Color("ff5e62")
			break
	label(name,355,35,30,GOLD,195)
	meter(Rect2(258,62,194,16),progress,color)
	button("speed",Rect2(472,13,103,77),"%d×"%speed,"blue",29)
	button("pause",Rect2(585,13,118,77),"暂停","dark",26)

func commands():
	var y := h-184
	panel(Rect2(11,y,698,173),Color("0a1631"),Color("3c5384"),20)
	if selected>=0 and game.board[selected]!=null:
		var u = game.board[selected]
		var data = C.GUARDS[u.kind]
		label("%s  %d 星    %s"%[data.name,u.star,C.ELITE[u.kind] if u.star>=3 else data.hint],360,y+32,24,Color(data.color),655)
	elif game.oaths and (game.state=="ready" or floori(t/4.0)%2==0):
		label("誓约    ·    "+Game.Pacts.labels(game.oaths),360,y+32,24,GOLD,652)
	elif game.kind==Game.Trials.Kind.VOYAGE and game.state=="live":
		var stop := Game.Trials.Voyage.active(game)
		var info: String = Game.Trials.Voyage.ISLES[stop][0]+"    ·    "+Game.Trials.Voyage.ISLES[stop][2] if stop>=0 else "守住本波后选择航线"
		label("远征 %d 阶    ·    "%game.depth+info,360,y+32,23,TEAL,662)
	elif first_lesson and game.state=="ready" and game.merges>0:
		label("再点空格召唤，准备好后点击迎战",360,y+31,24,GOLD,663)
	elif game.merges==0:
		label("拖动同星同伴合成   ·   也可依次点选",360,y+31,24,GOLD,660)
	else:
		var clue := "点选敌军集中火力   ·   再点一次取消" if floori(t/5.0)%2==1 else "点击空位召唤   ·   拖动不同守卫可换位"
		label(clue,360,y+31,23,BLUE,661)
	icon(1,54,y+109,54)
	label(str(game.mana),128,y+107,35,TEAL,84)
	button("summon",Rect2(185,y+62,282,94),"       召唤   %d"%game.price(),"gold" if game.mana>=game.price() else "off",31)
	sprite("guard",game.bag[0],Vector2(232,y+104),67)
	if game.next_star()==2:
		label("二星",232,y+131,20,TEAL,73,4)
	if selected>=0 and game.board[selected]!=null:
		button("sell",Rect2(471,board_y-111,209,80),"回收 +%s"%game.refund(selected),"red",25)
	if game.state=="ready":
		button("start",Rect2(480,y+62,214,94),"迎战","mint",32)
	else:
		var kit = game.tactics
		var ready: bool = kit.energy>=100.0
		var data = Tactics.HEROES[kit.hero]
		button("skill",Rect2(480,y+62,214,94),"","gold" if ready else "blue")
		sprite("leader",kit.hero,Vector2(526,y+103),79)
		var msg: String = data.skill if ready else "%d%%"%int(kit.energy)
		label(msg,619,y+96,28,INK if ready else CREAM,120)
		meter(Rect2(566,y+120,102,14),kit.energy/100.0,TEAL)
		if ready:
			mark(Vector2(688,y+67),13+3*sin(t*5),GOLD)
		if kit.buff>0:
			label("超载 %.1f"%kit.buff,610,y+145,20,GOLD,132,3)

func hazard():
	if game.cast_lane < 0:
		return
	var lane: int = game.cast_lane
	var x := track(lane,0).x
	var pulse := .18+.10*sin(t*12)
	draw_rect(Rect2(x-88,116,176,board_y-116),Color(1,.17,.14,pulse))
	for s in [-1,1]:
		var xx: float = x+88*s
		draw_line(Vector2(xx,120),Vector2(xx,board_y-20),RED,4,true)
	for j in range(6):
		var p := Vector2(x,152+fposmod(t*175+j*126,board_y-205))
		draw_polyline(PackedVector2Array([p-Vector2(36,18),p,p+Vector2(36,-18)]),Color(1,.7,.35,pulse*2),6,true)

func warning_bar():
	if game.cast_lane < 0:
		return
	var r := Rect2(36,105,648,88)
	panel(r,Color("410f29eb"),RED,22,3)
	var spell: String = C.REGIONS[game.region].hazard
	label("%s     %.1f 秒"%[spell,game.cast_left],360,r.position.y+28,26,GOLD,568)
	label("在红色列合成，或集中火力打断",360,r.position.y+62,24,CREAM,585)
	meter(Rect2(57,r.end.y-8,606,10),game.cast_left/game.cast_limit,RED)

func onboarding():
	if not first_lesson or game.state!="ready" or dragging or selected>=0:
		return
	var period := fposmod(t*.82,1.0)
	if game.pair(0,4):
		var start := rowpos(4)
		var end := rowpos(0)
		for k in [0,4]:
			panel(tile(k).grow(2),Color.TRANSPARENT,GOLD,16,4)
		var a := start.lerp(end,.22)
		var b := start.lerp(end,.75)
		draw_line(a,b,INK,11,true)
		draw_line(a,b,GOLD,5,true)
		var p := start.lerp(end,.25+.5*period)
		draw_polyline(PackedVector2Array([p+Vector2(9,24),p,p+Vector2(25,-6)]),INK,14,true)
		draw_polyline(PackedVector2Array([p+Vector2(9,24),p,p+Vector2(25,-6)]),Color.WHITE,7,true)
	elif game.merges>0 and game.summons==0:
		var empty: int = game.board.find(null)
		if empty>=0 and game.mana>=game.price():
			draw_arc(rowpos(empty),22+22*period,0,TAU,36,Color(GOLD,1-period),5,true)
	else:
		mark(Vector2(663,h-126+6*sin(t*4)),16,GOLD)

func draw_field():
	var road := Rect2(0,0,720,board_y+16)
	draw_texture_rect(gallery.sheet(Gallery.ARENAS[game.region]),road,false,Color("d5dcee") if game.region==3 else Color.WHITE)
	motes()
	hazard()
	for x in [264,456]:
		draw_dashed_line(Vector2(x,120),Vector2(x,board_y-35),Color("e6f5ff45"),2,13)
	for i in range(3):
		var p := track(i,992)
		draw_line(p+Vector2(-74,0),p+Vector2(74,0),Color("ffd693"),3,true)
		gem(p,8,GOLD)
	var front := [0.0,0.0,0.0]
	for f in game.foes:
		monster(f)
		front[f.lane]=maxf(front[f.lane],f.p)
	for i in range(3):
		if front[i]>=810:
			danger_bar(track(i,992),front[i]/1000.0)
	if game.focus_id>=0:
		for f in game.foes:
			if f.id==game.focus_id:
				targeting(f)
				break
	battlement()
	for lane in range(3):
		if game.blocked[lane]>0:
			var p := rowpos(3+lane)
			draw_rect(Rect2(p-Vector2(93,165),Vector2(186,330)),Color("620d2788"))
			label("封锁 %.1f"%game.blocked[lane],p.x,p.y,29,RED,178,6)
	effects()
	warning_bar()
	header()
	commands()
	if game.state=="ready":
		draw_forecast()
		onboarding()
	elif intro>0 and game.cast_lane<0 and not fx.any(func(e):return e.type=="hero"):
		var boss: bool = game.boss_wave()
		var msg := "首领来袭" if boss else "第 %d 波"%game.wave
		panel(Rect2(215,board_y*.48,290,72),Color("0b1a36dd"),RED if boss else GOLD,30)
		label(msg,360,board_y*.48+35,31,RED if boss else GOLD)
	if drag>=0 and dragging and game.board[drag]!=null:
		glow(pointer,100,GOLD)
		sprite("elite" if game.board[drag].star>=3 else "guard",game.board[drag].kind,pointer-Vector2(0,28),133)

func draw_forecast():
	var y := board_y*.52
	var def = C.REGIONS[game.region]
	if game.kind!=0:
		var headline: String = Game.Trials.NAMES[game.kind]
		var desc: String = ["","每 5 波切换战区，暂停可撤离","连续击退三位首领，突破即失败",Game.Trials.DAILY_RULES[game.start_day%4][1],"守住九波，首领突破即失败"][game.kind]
		if game.kind==Game.Trials.Kind.VOYAGE:
			headline += "    第 %d 阶"%game.depth
		panel(Rect2(66,y-169,588,362),Color("0d203ef5"),GOLD,32,3)
		label(headline,360,y-116,39,GOLD)
		sprite("leader",game.tactics.hero,Vector2(193,y+7),113)
		label(Tactics.HEROES[game.tactics.hero].name,193,y+88,23,TEAL)
		label("迎战",356,y+7,26,BLUE)
		var boss: int = def.boss if game.kind!=2 else 6
		sprite("rift",boss,Vector2(524,y+7),115)
		label(C.FOES[boss].name,524,y+88,23,RED)
		label(desc,360,y+150,24,CREAM,548)
		return
	panel(Rect2(71,y-155,578,365),Color("0d203ef5"),GOLD,32,3)
	var heading: String=game.contract[0]
	if game.oaths:
		heading+="   ·   %d 重誓约"%Game.Pacts.tier(game.oaths)
	label(heading,360,y-102,38,GOLD,527)
	title_rule(y-57,348)
	for i in range(3):
		var x := 200+i*160
		var k: int = def.group[i] if i<2 else def.boss
		sprite("rift",k,Vector2(x,y+7),92)
		label(C.FOES[k].name,x,y+75,24,CREAM)
		var best := C.best_affinity(game.lineup,k)
		var rate: float = C.GUARDS[best].vs[k]
		label("%s ×%.2f"%[C.GUARDS[best].name,rate],x,y+112,22,TEAL,154)
	var tip_text: String=game.contract[1]
	if game.mission%5==0:
		tip_text="上方列出已编队守卫中的最高克制倍率"
	label(tip_text,360,y+166,23,BLUE,540)
