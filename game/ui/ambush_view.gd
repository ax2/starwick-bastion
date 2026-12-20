extends "res://ui/rampart_view.gd"

func track(lane: int,progress: float) -> Vector2:
	# Keep movement continuous while the alert comes and goes. Reserve
	# the banner strip for the whole affected wave, even after a seal.
	var entry:=155.0
	if game!=null:
		if game.boss_wave():
			entry=268
		elif game.ambush.group>=0:
			entry=238
	return Vector2(lane_x(lane),entry+(lane_y(lane)-22-entry)*progress/1000.0)

func sand_gate():
	var a=game.ambush
	if not a.active():
		return
	var p:=track(a.lane,Game.Ambush.ENTRY)
	var stop:=lane_y(a.lane)
	var pulse:=sin(t*6.0)
	var k:=1.0+pulse*.05
	var edge:=GOLD if a.ticks>45 else RED
	var box:=Rect2(p.x-104,p.y+8,208,stop-p.y-10)
	draw_rect(box,Color("5a209a27"))
	for side in [-1,1]:
		var x:float=p.x+102*side
		draw_line(Vector2(x,p.y+4),Vector2(x,stop-6),Color(VIOLET,.65),3,true)
		if theme_fx and quality>0:
			var length:=stop-p.y-64
			for j in range(3):
				var sy:=p.y+31+fposmod(t*129+j*length/3,length)
				gem(Vector2(x,sy),6,edge)
	glow(p,166,Color("ed73f895"))
	glyph(DISC,p,Vector2(77,50)*k,Color("2e1a5ccc"))
	glyph(DISC,p,Vector2(70,40)*k,Color("120c32"))
	glyph(RING,p,Vector2(81,55)*k,edge)
	glyph(RING,p,Vector2(70,46)*k,Color("b868ff"))
	for i in range(4):
		var direction:=Vector2.RIGHT.rotated(i*PI*.5-t*1.8)
		var scale_xy:=Vector2(69,45)
		gem(p+direction*scale_xy*k,9,edge)
		mark(p+direction*scale_xy*k,6,Color.WHITE)
	if theme_fx and quality>0:
		for i in range(14 if quality==2 else 7):
			var rise:=fposmod(t*.89+i*.39,1.0)
			var orbit:=Vector2.RIGHT.rotated(t*4.0+i*9.0)
			var pos:=p+orbit*Vector2(55,26)*(1-rise*.57)-Vector2(0,87*rise)
			mark(pos,9-6*rise,Color(edge if i%2 else VIOLET,1-rise*.81))
		glow(p,60,VIOLET)
	gem(p,24,INK)
	gem(p,19,edge)
	gem(p,12,Color("742fa4"))
	mark(p,11,Color.WHITE)

func sand_alert():
	var a=game.ambush
	if not a.active():
		return
	var edge:=VIOLET if a.ticks>45 else RED
	var lane:=lane_x(a.lane)
	panel(Rect2(34,108,652,72),Color("211839f5"),edge,17,2)
	label("%s沙隙"%LANE_NAMES[a.lane],131,141,29,edge,166)
	label("此路合成，阻止 %d 名伏兵"%a.GROUPS[a.group].size(),369,141,24,CREAM,301)
	label("%.1f 秒"%a.seconds(),603,141,29,GOLD,136)
	meter(Rect2(53,169,614,11),a.ticks/float(a.WINDOW),edge)
	draw_colored_polygon(PackedVector2Array([Vector2(lane-14,181),Vector2(lane+14,181),Vector2(lane,193)]),edge)

func sand_result(e,a:float):
	var success:bool=e.type=="sealed"
	var p:=track(e.lane,Game.Ambush.ENTRY)
	var ink:=TEAL if success else RED
	var radius:=85.0*(1.0-a) if success else 100.0*a
	var color:=Color(ink,1-a)
	glow(p,140,color)
	glyph(RING,p,Vector2(1,.65)*maxf(1,radius),color)
	if theme_fx:
		for i in range([0,6,12][quality]):
			var d:=Vector2.RIGHT.rotated(i*PI/6+2*a)
			mark(p+d*radius,11*(1-a),color)
	var msg:="封印成功  +%d 晶石"%Game.Ambush.REWARD if success else "%s  伏兵 × %d"%[LANE_NAMES[e.lane],e.amount]
	var x:=clampf(p.x,168,552)
	var y:=151.0-17.0*a
	label(msg,x,y,28,Color(ink,clampf((1-a)*3,0,1)),315,6)
