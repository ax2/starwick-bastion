extends "res://ui/canvas.gd"

# Cosmetic only. No RNG from the simulation, no scene instantiation per projectile.
func bolt(a: Vector2,b: Vector2,c: Color,phase: float):
	var pts := PackedVector2Array([a])
	var alpha := 1.0-phase*phase
	for j in range(1,8):
		pts.append(a.lerp(b,j/8.0)+Vector2(sin(phase*20+j*9),cos(j*7))*11)
	pts.append(b)
	draw_polyline(pts,Color(c,.52*alpha),12,true)
	draw_polyline(pts,Color(c.lightened(.72),alpha),3,true)
	if quality==2 and theme_fx and phase<.69:
		for j in [3,5]:
			var end := pts[j]+Vector2(31 if j==3 else -42,-52)
			draw_polyline(PackedVector2Array([pts[j],pts[j].lerp(end,.5)+Vector2(11,3),end]),Color(c.lightened(.48),alpha),2,true)

func ice_crystal(p: Vector2,d: Vector2,length: float,c: Color,alpha: float):
	if length<3:
		return
	var left := d.orthogonal()*length*.28
	var nose := p+d*length
	var tail := p-d*length*.7
	draw_colored_polygon(PackedVector2Array([nose,p+left,tail,p-left]),Color(c,alpha))
	draw_colored_polygon(PackedVector2Array([nose,p,tail,p-left]),Color(Color.WHITE,.91*alpha))
	draw_polyline(PackedVector2Array([nose,p+left,tail,p-left,nose]),Color(c.lightened(.6),alpha),2,true)

func missile(from: Vector2,to: Vector2,kind: int,star: int,a: float,c: Color):
	if kind==3:
		bolt(from,to,c,a)
		return
	var k := minf(1.0,a*1.35)
	var d := from.direction_to(to)
	if d==Vector2.ZERO:
		d=Vector2.UP
	var side := d.orthogonal()
	var at := from.lerp(to,k)
	var strong := star>=3
	var size := (1.16 if strong else 1.0)
	var opacity := clampf((1.0-a)*4,0,1)
	var tint := Color(c,opacity)
	if quality==0 or not theme_fx:
		draw_line(at-34*d,at,tint,5,true)
		draw_circle(at,6*size,Color(Color.WHITE,opacity))
		return
	var len := minf(100.0,from.distance_to(at))
	if kind in [4,5]:
		# Keep the curved arc inside this lane and let heavier shots travel higher.
		var curve := side*(64 if kind==4 else -40)
		at += curve*4.0*k*(1-k)
		d = (to-from+curve*4.0*(1-2*k)).normalized()
		if d==Vector2.ZERO:
			d=Vector2.UP
		side = d.orthogonal()
	glow(at,(47 if kind in [1,4] else 35)*size,tint)
	draw_line(at-d*len,at,Color(c,.37*opacity),9*size,true)
	draw_line(at-d*len*.6,at,Color(c.lightened(.25),opacity),3*size,true)
	match kind:
		0:
			var tail := at-d*32
			draw_line(tail,at,tint,7*size,true)
			draw_line(tail,at,Color(Color.WHITE,opacity),3,true)
			for sign_dir in [-1,1]:
				draw_line(at+16*d,at+side*10*sign_dir-d*3,tint,5,true)
				draw_line(tail+d*6,tail+side*8*sign_dir-d*7,tint,4,true)
			draw_line(at,at+d*16,Color(Color.WHITE,opacity),3,true)
		1:
			for j in range(5,0,-1):
				var ember := at-d*j*11+side*sin(j*9+a*10)*j*2
				draw_circle(ember,(12-j*1.64)*size,Color(c.lerp(GOLD,1.0-j*.2),opacity*(1-j*.14)))
			draw_circle(at,15*size,tint)
			draw_circle(at+d*3,10*size,Color("ffe070",opacity))
			draw_circle(at+d*6,6*size,Color(Color.WHITE,opacity))
		2:
			ice_crystal(at,d,24*size,c,opacity)
			if strong:
				for offset in [-1,1]:
					ice_crystal(at-d*22+side*offset*17,d,12,c,opacity)
		4:
			for j in range(1,5):
				draw_circle(at-d*j*15+side*cos(j*2+a)*6,5+j*2,Color("e9ddd6",(.45-j*.07)*opacity))
			draw_circle(at,16*size,tint)
			draw_circle(at,13*size,Color("362d49",opacity))
			draw_arc(at,9*size,d.angle()-1.0,d.angle()+.8,10,Color("fff3c7",opacity),4,true)
			mark(at-17*d,10,tint)
		5:
			for j in range(1,5):
				var pos := at-d*j*16+side*sin(j*12+a*4)*j*5
				draw_arc(pos,3+fposmod(j*.7+a*3,5),0,TAU,9,Color(c.lightened(.23),opacity*.74),2,true)
			draw_circle(at,13*size,tint)
			draw_circle(at,9*size,Color("418734",opacity))
			draw_circle(at+side*3+d*4,5*size,Color("f3ffb9",opacity))
			draw_line(at+13*d,at+19*d,Color(GOLD,opacity),11,true)
		6:
			draw_line(at-64*d,at+12*d,tint,8*size,true)
			draw_line(at-59*d,at+12*d,Color(Color.WHITE,opacity),3,true)
			ice_crystal(at+d*6,d,28*size,c,opacity)
			for wing in [-1,1]:
				draw_line(at-7*d,at+side*wing*16-19*d,tint,5,true)
		7:
			for j in range(3):
				var center := at-d*(21+j*16)
				draw_arc(center,(22+5*j)*size,d.angle()-.98,d.angle()+.98,16,Color(c.lightened(j*.23),opacity*(1-j*.15)),5,true)
			mark(at+6*d,13,Color(Color.WHITE,opacity))
		8:
			for wing in [-1,1]:
				for j in range(3):
					var start := at-d*j*11
					var end: Vector2 = start+side*wing*(26-4*j)-22*d
					draw_line(start,end,tint,6-j,true)
			ice_crystal(at,d,16*size,c,opacity)
	if strong and quality==2:
		for j in [-1,1]:
			mark(at-d*len*.8+side*18*j,6*opacity,Color(Color.WHITE,opacity))
	if k>=1.0:
		var end := (a-.74)/.26
		draw_arc(to,maxf(1,11+end*32),0,TAU,22,Color(c,.9*opacity),4,true)

func resonance(pos: Vector2,id: int,a: float):
	if not theme_fx or quality==0 or a>.94:
		return
	var alpha := 1-a
	var rad := 17.0+84*(1-pow(1-a,3))
	var pieces := 10 if quality==2 else 6
	match id:
		0:
			for i in range(pieces):
				var dir := Vector2.UP.rotated(i*TAU/pieces)
				ice_crystal(pos+dir*rad,dir,(15+9*(i%2))*alpha,Color("80e2ff"),alpha)
		1:
			for i in range(pieces):
				var dir := Vector2.UP.rotated(i*TAU/pieces+a*.4)
				var p: Vector2 = pos+dir*(rad*.83+14*(i%2))
				draw_circle(p,alpha*(17+7*(i%3)),Color("d2ee4f" if i%2 else "ff6931",alpha*.74))
				mark(p,alpha*16,Color(GOLD,alpha))
		2:
			for i in range(3):
				var d := Vector2.UP.rotated(i*TAU/3+a)
				bolt(pos-d*rad*.74,pos+d*rad*.74,Color("dfacff"),a)
			draw_arc(pos,rad*.76,0,TAU,32,Color("9ce5ff",alpha),3,true)
		3:
			for d in [Vector2(.74,-.67),Vector2(-.74,-.67)]:
				draw_line(pos-rad*d,pos+rad*d,Color("ff9854",alpha),18*alpha,true)
				draw_line(pos-rad*d,pos+rad*d,Color("fff5ce",alpha),6*alpha,true)
		4:
			# A pair of gilded streaks crossing the raven's violet sigil.
			for s in [-1,1]:
				var dir:=Vector2(s*.36,-1).normalized()
				var tip: Vector2=pos+dir*rad*1.17
				draw_line(pos-dir*rad,tip,Color("9d55e4",alpha*.8),19*alpha,true)
				draw_line(pos-dir*rad*.7,tip,Color("fff4ba",alpha),6*alpha,true)
				ice_crystal(tip,dir,26*alpha,GOLD,alpha)
				draw_arc(pos,rad*.62,s*PI*.5+a,s*PI*.5+a+2.35,20,Color("ef8dff",alpha),4*alpha,true)
		5:
			for j in range(5):
				var d:=Vector2.UP.rotated(j*TAU/5+2.2*a)
				var root:=pos+d*rad*.24
				var tip:=pos+d*rad
				var side:=d.orthogonal()*rad*.36
				draw_colored_polygon(PackedVector2Array([root,tip,root+side]),Color("b664dd",alpha*.7))
				draw_line(root,tip,Color("edffc4",alpha),4*alpha,true)
				ice_crystal(tip,d,20*alpha,Color("bcf269"),alpha)
		6:
			for j in range(3):
				var ring:=rad*(.48+j*.29)
				var phase:=a*5+j*.82
				draw_arc(pos,ring,phase,phase+PI*1.69,34,Color("70f7ed" if j%2 else "ff9458",alpha),5*alpha,true)
				mark(pos+Vector2.RIGHT.rotated(phase)*ring,18*alpha,Color("fff3ba",alpha))
			for i in range(pieces):
				var dir:=Vector2.UP.rotated(i*TAU/pieces+a)
				var point:=pos+dir*rad*.86-Vector2(0,70*a)
				draw_circle(point,alpha*(5+i%3),Color("b9f5fc",alpha*.79))
		7:
			for j in range(3):
				var center:=pos+Vector2(0,52-34*j-101*a)
				for s in [-1,1]:
					var tip:=center+Vector2(s*rad*.77,33)
					draw_line(center,tip,Color("3385e9",alpha*.67),18*alpha,true)
					draw_line(center,tip,Color("bcffed",alpha),5*alpha,true)
					ice_crystal(tip,Vector2(s*.6,-1).normalized(),15*alpha,GOLD,alpha)

func danger_bar(pos: Vector2,distance: float):
	var pulse := .75+.25*sin(t*15)
	var tint := Color(1,.18,.13,pulse)
	draw_rect(Rect2(pos.x-84,pos.y-16,168,16),Color(.93,.11,.11,.15+.41*pulse))
	draw_line(pos-Vector2(85,0),pos+Vector2(85,0),tint,7,true)
	for s in [-1,1]:
		var loc := pos+Vector2(71*s,-42+4*sin(t*14))
		draw_polyline(PackedVector2Array([loc-Vector2(11,10),loc,loc+Vector2(11,-10)]),INK,9,true)
		draw_polyline(PackedVector2Array([loc-Vector2(11,10),loc,loc+Vector2(11,-10)]),Color("ffbaa5"),5,true)
	if distance>.91:
		label("告急",pos.x,pos.y-23,23,Color("ffe2ac"),96,5)
