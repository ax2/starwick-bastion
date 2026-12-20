extends "res://ui/aim_view.gd"

var training:=preload("res://ui/drill_view.gd").new()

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
			"rift":
				audio.play("alarm")
				continue
			"sealed","raid":
				e.life=.97
				audio.play("skill" if e.type=="sealed" else "break")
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
		if e.type!="wave" and (fx.size()<[54,100,200][quality] or e.type in ["merge","interrupt","hero","breach","sealed","raid"]):
			fx.append(e)
	game.events.clear()

func flare(pos: Vector2,ratio: float,radius: float,c: Color):
	var alpha := 1.0-ratio
	glow(pos,radius,Color(c,alpha*.79))
	ripple(pos,1+radius*ratio*.8,Color(c,alpha))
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

var popups:=preload("res://ui/damage_popups.gd").new()

func effects():
	var active: Dictionary={}
	popups.reset(game.cast_lane>=0 or game.ambush.group>=0)
	for e in fx:
		var a: float = e.age/e.life
		var c := Color(C.GUARDS[e.kind].color) if e.get("kind",C.HERO_SOURCE)<C.HERO_SOURCE else GOLD
		match e.type:
			"summon":
				if not folded:
					flare(rowpos(e.slot),a,74,c)
			"merge":
				var start:=rowpos(e.slot)
				var lane:int=game.ramp.lane(e.slot)
				var p:=Vector2(lane_x(lane),lane_y(lane)-5)
				draw_line(start,p,Color(c,1-a),7,true)
				var col := Rect2(p.x-92,114,184,p.y-114)
				draw_rect(col,Color(c,(1-a)*.28))
				for s in [-1,1]:
					var offset: Vector2 = Vector2.RIGHT*s*82*a
					draw_line(Vector2(p.x,114)+offset,p+offset,Color(c,1-a),4,true)
				var center := p.lerp(Vector2(p.x,114),minf(1,a*1.7))
				glow(center,154,Color(c,.9-a*.82))
				mark(center,42*(1-a),Color.WHITE)
				flare(start,a,121,c)
				label("%d 星  合成"%e.amount,p.x,p.y-30-40*a,28,Color(GOLD,1-a*.72),170,7)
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
				ripple(dest,30+18*a,Color(c,.7*(1-a)))
			"arc":
				bolt(track(e.x,e.y),track(e.lane,e.p),c,a)
			"hit":
				var p := track(e.lane,e.p)
				if a<.45:
					mark(p,(1-a)*23,Color.WHITE)
				if show_damage:
					var ink := GOLD if e.affinity==1 else (BLUE if e.affinity==-1 else c.lightened(.26))
					popups.add(e,p,a,lane_y(e.lane),ink)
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
			"sealed","raid":
				sand_result(e,a)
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

	popups.paint(self)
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

var foe_centers:=PackedVector2Array()
var foe_sizes:=PackedFloat32Array()

func draw_wave():
	var count:int=game.foes.size()
	if foe_centers.size()<count:
		foe_centers.resize(count)
		foe_sizes.resize(count)
	var front:=[0.0,0.0,0.0]
	for i in range(count):
		var f=game.foes[i]
		front[f.lane]=maxf(front[f.lane],f.p)
		var size:=159 if C.boss(f.kind) else (109 if f.kind in [3,5] else 97)
		var p:=track(f.lane,f.p)
		var phase:float=t*6+f.id*1.93
		p.x+=sin(phase)*3
		glyph(DISC,p+Vector2(0,size*.37),Vector2(size*.44,12),Color("040c2777"))
		p.y-=(13 if f.kind==2 else 6)*absf(sin(phase))
		foe_centers[i]=p
		foe_sizes[i]=size
		foe_aura(f,p,size)
	for i in range(count):
		var f=game.foes[i]
		sprite("rift",f.kind,foe_centers[i],foe_sizes[i]+f.flash*50,Color(1.6,1.45,1.6) if f.flash>.055 else Color.WHITE)
	for i in range(count):
		foe_signs(game.foes[i],foe_centers[i],foe_sizes[i])
	for lane in range(3):
		if front[lane]>=810:
			danger_bar(track(lane,992),front[lane]/1000.0)

func foe_aura(f,p:Vector2,size:int):
	if f.chill>0:
		glow(p,size*.86,Color("64eafa"))
		glyph(RING,p,Vector2.ONE*size*.50,Color("aef9ff"))
	if f.stun>0:
		mark(p+Vector2(cos(t*11)*27,-size*.56),17,GOLD)
	if f.venom>0 or f.burn>0:
		for j in range(4):
			var col := Color("abfe6e") if f.venom>0 else Color("ff7c2b")
			mark(p+Vector2(sin(j*5+t*4)*37,34-fposmod(t*92+j*20,75)),8,col)

func foe_signs(f,p:Vector2,size:float):
	var boss:bool=C.boss(f.kind)
	if not boss:
		var y:=p.y-size*.54
		draw_texture_rect_region(BATTLE_MASKS,Rect2(p.x-36,y,72,11),BAR_BG)
		var fill:float=68*clampf(f.hp/f.full,0,1)
		if fill>1:
			draw_texture_rect_region(BATTLE_MASKS,Rect2(p.x-34,y+2,fill,7),BAR_FG,Color("ff5a63") if f.armor<=0 else Color("ffae52"))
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

func header():
	panel(Rect2(0,-15,720,117),Color("091a35f5"),Color("c18f45"),12,2)
	icon(4,46,48,61)
	meter(Rect2(83,52,148,18),game.gate/float(game.max_gate),Color("59e3b4") if game.gate>3 else Color("ff7772"))
	label("城防  %d / %d"%[game.gate,game.max_gate],156,31,23,CREAM,159)
	var name := "第 %d / %d 波"%[game.wave,game.total] if game.total>0 else "无尽  %d 波"%game.wave
	if game.kind==Game.Trials.Kind.DRILL:
		name="演练 · "+training.PRESSURE[training.pressure]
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

func commands(sight:Dictionary):
	var y:=h-COMMAND_HEIGHT
	panel(Rect2(6,y,708,141),Color("0a1631"),Color("3c5384"),18)
	var full:bool=not game.board.has(null)
	var info:="点空位召唤   ·   点扩建增加阵位"
	var hint_color:=BLUE
	if deploying:
		info="拖到指定路线补位，拖回按钮取消" if folded else "拖到空位召唤，拖回按钮取消"
		if game.board.size()<Game.Rampart.BASE and (full or relief_column(0)>=0 or relief_column(1)>=0 or relief_column(2)>=0):
			info="拖到满路增援，只收召唤费" if folded else "拖至增援区加位，只收召唤费"
		hint_color=TEAL
	elif merge_tray.lane>=0:
		info="松开合成    ·    拖回城墙取消" if not sight.is_empty() else "拖至卡片合成    ·    松开取消"
		if merge_tray.choices.is_empty():
			info="松开取消    ·    点城墙可展开调位"
		hint_color=TEAL
	elif game.ambush.active():
		var route:String=LANE_NAMES[game.ambush.lane]
		info=("展开阵地，在%s合成" if folded else "在%s合成，封印沙隙")%route+"  +%d 晶石"%Game.Ambush.REWARD
		if folded and merge_routes&(1<<game.ambush.lane):
			info="从%s上滑合成，封印沙隙  +%d 晶石"%[route,Game.Ambush.REWARD]
		hint_color=VIOLET
	elif folded and merge_routes and (game.cast_lane>=0 or full or floori(t/4)%2==0):
		info="上滑带箭头的路线合成    ·    点按展开"
		if game.cast_lane>=0 and merge_routes&(1<<game.cast_lane):
			info="从%s上滑合成，打断首领施法"%LANE_NAMES[game.cast_lane]
		hint_color=TEAL
	elif selected>=0 and game.board[selected]!=null:
		var u=game.board[selected]
		var data=C.GUARDS[u.kind]
		info="%s  %d 星    %s"%[data.name,u.star,C.ELITE[u.kind] if u.star>=3 else data.hint]
		hint_color=Color(data.color)
	elif full and game.board.size()<Game.Rampart.BASE:
		info="召唤时免费加位   ·   还可增加 %d 位"%(Game.Rampart.BASE-game.board.size())
		hint_color=TEAL
	elif folded:
		info="拖动召唤补位    ·    点城墙展开阵地"
		if full:
			info="阵地已满，点城墙展开后合成或回收"
			hint_color=GOLD
	elif full:
		info="已满阵，合成或扩建可增加空位" if game.board.size()<Game.Rampart.LIMIT else "城墙已满，合成或回收可腾出空位"
		hint_color=GOLD
	elif game.kind==Game.Trials.Kind.DRILL and game.state=="live":
		info=training.GOALS[training.scene]
		hint_color=TEAL
	elif game.oaths and (game.state=="ready" or floori(t/4.0)%2==0):
		info="誓约   ·   "+Game.Pacts.labels(game.oaths)
		hint_color=GOLD
	elif game.kind==Game.Trials.Kind.VOYAGE and game.state=="live":
		var stop:=Game.Trials.Voyage.active(game)
		var clue:String=Game.Trials.Voyage.ISLES[stop][0]+"   "+Game.Trials.Voyage.ISLES[stop][2] if stop>=0 else "守住本波后选择航线"
		info="远征 %d 阶   ·   "%game.depth+clue
		hint_color=TEAL
	elif first_lesson and game.state=="ready" and game.merges>0:
		info="点空位召唤，准备好后点击迎战"
		hint_color=GOLD
	elif game.merges==0:
		info="拖动同星同伴合成   ·   也可依次点选"
		hint_color=GOLD
	elif game.state=="ready":
		info="可将召唤按钮拖到空位    ·    点击扩建加位"
	elif floori(t/5.0)%2==1:
		info="点选敌军集火    ·    再点一次取消"
	if not sight.is_empty() and not folded and not deploying and not game.ambush.active():
		var preview:=sight_summary(sight)
		if preview!="":
			info=preview
			hint_color=GOLD if sight.merging else (TEAL if sight.lock<=0 else RED)
	button("fold",Rect2(15,y+7,121,59),"展开" if folded else "收起","dark",24)
	if selected>=0 and not dragging and game.board[selected]!=null:
		# Keep the sell control off the road and the other action targets fixed.
		button("sell",Rect2(15,y+69,121,70),"回收 +%s"%game.refund(selected),"red",23)
		icon(1,169,y+26,38)
		label(str(game.mana),222,y+26,25,TEAL,70)
		label(info,485,y+25,23,hint_color,429)
	else:
		label(info,426,y+25,23,hint_color,539)
		icon(1,42,y+102,48)
		label(str(game.mana),96,y+101,30,TEAL,76)
	var summon_style:="gold" if game.mana>=game.price() and (not full or game.ramp.price()==0) else "off"
	button("summon",Rect2(145,y+50,223,84),"      召唤 %d"%game.price(),summon_style,28)
	sprite("guard",game.bag[0],Vector2(183,y+89),62)
	if game.next_star()==2:
		label("二星",183,y+114,18,TEAL,64,4)
	var can_build:bool=game.board.size()<Game.Rampart.LIMIT
	var lit:bool=can_build and game.ramp.price()<=game.mana
	button("rampart",Rect2(376,y+50,130,84),"","mint" if lit and full else "blue")
	label("扩建" if can_build else "阵地",441,y+76,25,CREAM,114,3)
	label("%d / %d"%[game.board.size()-game.board.count(null),game.board.size()],441,y+108,21,CREAM,114)
	if game.state=="ready":
		button("start",Rect2(514,y+50,189,84),"迎战","mint",30)
	else:
		var kit=game.tactics
		var ready:bool=kit.energy>=100.0
		var data=Tactics.HEROES[kit.hero]
		button("skill",Rect2(514,y+50,189,84),"","gold" if ready else "blue")
		sprite("leader",kit.hero,Vector2(550,y+88),70)
		label(data.skill if ready else "%d%%"%int(kit.energy),631,y+78,27,INK if ready else CREAM,109)
		meter(Rect2(579,y+103,102,13),kit.energy/100.0,TEAL)
		if ready:
			mark(Vector2(686,y+62),13+3*sin(t*5),GOLD)
		if kit.buff>0:
			label("超载 %.1f"%kit.buff,630,y+113,18,GOLD,127,4)

func hazard():
	if game.cast_lane < 0:
		return
	var lane: int = game.cast_lane
	var x := track(lane,0).x
	var stop:=lane_y(lane)
	var pulse := .18+.10*sin(t*12)
	draw_rect(Rect2(x-103,116,206,stop-116),Color(1,.17,.14,pulse))
	for s in [-1,1]:
		var xx: float = x+103*s
		draw_line(Vector2(xx,120),Vector2(xx,stop-10),RED,4,true)
	for j in range(6):
		var p := Vector2(x,152+fposmod(t*175+j*126,stop-205))
		draw_polyline(PackedVector2Array([p-Vector2(36,18),p,p+Vector2(36,-18)]),Color(1,.7,.35,pulse*2),6,true)

func warning_bar():
	if game.cast_lane < 0:
		return
	var r := Rect2(36,105,648,88)
	panel(r,Color("410f29eb"),RED,22,3)
	var spell: String = C.REGIONS[game.region].hazard
	label("%s     %.1f 秒"%[spell,game.cast_left],360,r.position.y+28,26,GOLD,568)
	label("在红色路线合成，或集中火力打断",360,r.position.y+62,24,CREAM,585)
	meter(Rect2(57,r.end.y-8,606,10),game.cast_left/game.cast_limit,RED)

func onboarding():
	if deploying or folded or not first_lesson or game.state!="ready" or dragging or selected>=0:
		return
	var period := fposmod(t*.82,1.0)
	var opening:Array=game.opening_pair()
	if not opening.is_empty():
		var start := rowpos(opening[1])
		var end := rowpos(opening[0])
		for k in opening:
			panel(tile(k).grow(2),Color.TRANSPARENT,GOLD,16,4)
		# The pair may span occupied tiles, slots or the free-build shortcut.
		# Keep the guide above the battlement on wide horizontal drags.
		var a:=start.lerp(end,.17)
		var b:=start.lerp(end,.83)
		if absf(start.x-end.x)>84:
			var top:=board_y-35
			var reach:float=signf(end.x-start.x)
			a=Vector2(start.x+10*reach,top)
			b=Vector2(end.x-10*reach,top)
			for target in [start,end]:
				var x:float=target.x
				var y:float=top+13+4*sin(6*t)
				var tip:=PackedVector2Array([Vector2(x-13,y-6),Vector2(x,y+4),Vector2(x+13,y-6)])
				draw_polyline(tip,INK,10,true)
				draw_polyline(tip,GOLD,5,true)
		draw_line(a,b,INK,9,true)
		draw_line(a,b,GOLD,3,true)
		var p:=a.lerp(b,.16+.84*period)
		var dir:=b.direction_to(a)
		var arrow:=PackedVector2Array([p+dir.rotated(-.65)*24,p,p+dir.rotated(.65)*24])
		draw_polyline(arrow,INK,12,true)
		draw_polyline(arrow,Color.WHITE,6,true)
	elif game.merges>0 and game.summons==0:
		var empty: int = game.board.find(null)
		if empty>=0 and game.mana>=game.price():
			draw_arc(rowpos(empty),22+22*period,0,TAU,36,Color(GOLD,1-period),5,true)
	else:
		mark(Vector2(663,h-98+6*sin(t*4)),16,GOLD)

func field_backdrop():
	var arena:=gallery.sheet(Gallery.ARENAS[game.region])
	var bounds:=visible_bounds()
	# Only scenery extends into the system insets. Lanes stay at x=138/360/582.
	if bounds.position.x<-.1 or bounds.end.x>720.1 or bounds.end.y>h+.1:
		backdrop(arena,bounds.grow(8))
	var top:=minf(0,bounds.position.y)
	var road:=Rect2(0,top,720,road_height()+16-top)
	draw_texture_rect(arena,road,false,Color("d5dcee") if game.region==3 else Color.WHITE)
	if top < -15:
		draw_rect(Rect2(0,top,720,1-top),Color("071636be"))
		if top < -56:
			# A pair of stars flanks the camera, away from the centre of the cutout.
			var y:=top*.48-9
			for x in [138,582]:
				for side in [-1,1]:
					draw_line(Vector2(x+side*20,y),Vector2(x+side*96,y),Color("dec391ac"),2,true)
					gem(Vector2(x+side*96,y),4,GOLD)
				glow(Vector2(x,y),37,Color("ffbb476e"))
				mark(Vector2(x,y),16,GOLD)
	var base:=h-COMMAND_HEIGHT
	draw_rect(Rect2(0,base,720,h-base),Color("060d1f"))

func draw_field(allow_sight:=true):
	var sight:=placement_sight() if allow_sight else {}
	field_backdrop()
	motes()
	hazard()
	sand_gate()
	for lane in range(2):
		var x:=249+222*lane
		var edge:=minf(lane_y(lane),lane_y(lane+1))
		draw_dashed_line(Vector2(x,120),Vector2(x,edge-26),Color("e6f5ff45"),2,13)
	aim_ground(sight)
	draw_wave()
	aim_cursor(sight)
	if game.focus_id>=0:
		for f in game.foes:
			if f.id==game.focus_id:
				targeting(f)
				break
	if not folded:
		battlement()
	effects()
	if folded:
		# Hide the start of projectiles behind the compact garrison labels.
		battlement()
	warning_bar()
	sand_alert()
	header()
	commands(sight)
	if merge_tray.lane>=0:
		merge_tray.paint(self,sight)
		return
	if game.state=="ready":
		if not deploying and not dragging and sight.is_empty():
			draw_forecast()
		onboarding()
	elif sight.is_empty() and intro>0 and game.cast_lane<0 and not game.ambush.active() and not fx.any(func(e):return e.type=="hero"):
		var boss: bool = game.boss_wave()
		var msg := "首领来袭" if boss else "第 %d 波"%game.wave
		panel(Rect2(215,board_y*.48,290,72),Color("0b1a36dd"),RED if boss else GOLD,30)
		label(msg,360,board_y*.48+35,31,RED if boss else GOLD)
	var avoid:=Vector2(-1000,-1000)
	if not sight.is_empty() and not sight.target.is_empty():
		avoid=track(sight.target.lane,sight.target.p)
	if deploying:
		summon_preview(avoid)
	elif drag>=0 and dragging and game.board[drag]!=null:
		drag_preview(avoid)

func draw_forecast():
	var y := board_y*.52
	var def = C.REGIONS[game.region]
	if game.kind==Game.Trials.Kind.DRILL:
		training.ready(self,y)
		return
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
	var sand:bool=game.mission>=17 and not game.ambush.classic
	if sand:
		y-=41
	panel(Rect2(71,y-155,578,424 if sand else 365),Color("0d203ef5"),GOLD,32,3)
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
	if sand:
		panel(Rect2(94,y+200,532,50),Color("342754"),VIOLET,14,1)
		label("沙隙出现时，在紫色路线合成阻止伏兵",360,y+224,23,VIOLET,507)
