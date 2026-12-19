extends "res://ui/projectiles.gd"

# Playfield effects have no gameplay side effects. The outer banner is drawn last.
func dawn_blade(at: Vector2,phase: float,c: Color):
	var opacity:=minf(1.0,(1.0-phase)*2.6)
	var light:=Color(Color.WHITE,opacity)
	var tint:=Color(c,opacity)
	glow(at,129,Color(c,opacity))
	for side in [-1,1]:
		# The wings turn outwards behind a rising lance of light.
		for j in range(3 if quality==2 else 2):
			var p:=at+Vector2(13*side,20+j*13)
			var dir:=Vector2(side*(.82+j*.04),-.53+j*.19).normalized()
			var tip:=p+dir*(57-j*8)*opacity
			var crest:=p+dir*19+Vector2(0,6)
			draw_polyline(PackedVector2Array([p,crest,tip]),Color(c,.55*opacity),11,true)
			draw_polyline(PackedVector2Array([p,crest,tip]),light,3,true)
	var bottom:=at+Vector2(0,106)
	draw_line(bottom,at,tint,13,true)
	draw_line(bottom,at,light,5,true)
	draw_line(at+Vector2(-27,24),at+Vector2(27,24),light,6,true)
	ice_crystal(at-Vector2(0,16),Vector2.UP,51*opacity,c,opacity)
	gem(at+Vector2(0,19),14,tint)
	gem(at+Vector2(0,19),7,light)

func frost_rune(center: Vector2,radius: float,phase: float,c: Color):
	var opacity: float=1-phase
	var white:=Color("eaffff",opacity)
	var tint:=Color(c,.75*opacity)
	var r:=clampf(68+radius*.82,64,300)
	var level:=2 if quality==2 else 1
	for j in range(6):
		var d:=Vector2.UP.rotated(j*PI/3+.55*phase)
		var head:=center+d*r
		draw_line(center,head,tint,10,true)
		draw_line(center,head,white,3,true)
		for n in range(level):
			var fork:=center+d*r*(.67-.24*n)
			for s in [-1,1]:
				var tip:=fork+d.rotated(s*.92)*r*(.24-.06*n)
				draw_line(fork,tip,white,4,true)
				mark(tip,10*opacity,c)
		glow(head,65,Color(c,opacity))
		ice_crystal(head,d,27*opacity,c,opacity)
		var between:=d.rotated(PI/6)
		var pos:=center+between*(r*.86)
		draw_arc(center,r*.86,d.angle()+.12,d.angle()+PI/3-.12,12,tint,4,true)
		gem(pos,12*opacity,white)
	draw_arc(center,r*.6,0,TAU,48,tint,2,true)

func drive_ring(center: Vector2,radius: float,phase: float,c: Color):
	var opacity:=1-phase
	var r:=maxf(65,radius)
	var tint:=Color(c,.83*opacity)
	var light:=Color("fff6c9",opacity)
	var rim:=PackedVector2Array()
	for i in range(14):
		var base:=TAU*i/14+phase*1.84
		for j in range(4):
			var d:=Vector2.RIGHT.rotated(base+TAU*[.00,.17,.50,.68][j]/14)
			var outside: bool=j==1 or j==2
			rim.append(center+d*(r+(15 if outside else 0)))
		if i%2==0:
			draw_line(center+Vector2.RIGHT.rotated(base)*r*.26,center+Vector2.RIGHT.rotated(base)*r*.86,tint,5,true)
			mark(center+Vector2.RIGHT.rotated(base)*r*.83,12*opacity,light)
	rim.append(rim[0])
	draw_polyline(rim,Color(c,.33*opacity),16,true)
	draw_polyline(rim,light,4,true)
	draw_arc(center,r*.84,0,TAU,70,tint,6,true)
	draw_arc(center,r*.78,0,TAU,70,light,2,true)
	if quality==2:
		for i in range(4):
			var start:=i*PI*.5-phase*5
			draw_arc(center,r*.65,start,start+1.2,16,tint,10,true)
