extends RefCounted

# Two narrow channels sit beside each lane. Keep the center clear for foes,
# health bars, skill effects and reaction names. A reading lasts under 0.5 s.
const FACE=preload("res://fonts/StarwickSC.ttf")
const GAP:=36.0
const SHADE=Color("081430")
var lines:=[[],[],[],[],[],[]]
var entries:Array=[]
var top:=124.0

func reset(casting:bool):
	entries.clear()
	top=220.0 if casting else 124.0
	for line in lines:
		line.clear()

func reserve(id:int,lane:int,preferred:float,bottom:float) -> Vector2:
	var target:=clampf(preferred,top,bottom)
	var side:=id&1
	for step in range(36):
		var distance:=ceili(step*.5)*GAP
		var y:float=target+(-distance if step%2==1 else distance)
		if y<top or y>bottom:
			continue
		for alt in range(2):
			var index:=side^alt
			var row:Array=lines[lane*2+index]
			var free:=true
			for taken in row:
				if absf(taken-y)<GAP-.5:
					free=false
					break
			if free:
				row.append(y)
				return Vector2(-56 if index==0 else 56,y)
	# Extremely dense stacks can fill both channels. Do not cover the HUD.
	return Vector2.ZERO

func add(e:Dictionary,p:Vector2,age:float,bottom:float,c:Color):
	var point:=reserve(e.id,e.lane,p.y-20-64*age,bottom-32)
	if point==Vector2.ZERO:
		return
	if e.get("last_amount",-1)!=e.amount:
		var text:=str(e.amount)
		var size:=31 if e.affinity==1 else (26 if e.amount>=40 else 23)
		if e.affinity==1:
			text+="!"
		elif e.affinity==-1:
			text="↓"+text
		var width:=FACE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		if width>94:
			size=maxi(10,floori(size*94.0/width))
			width=FACE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		e.last_amount=e.amount
		e.caption=text
		e.pixels=size
		e.metrics=Vector2(-width*.5,(FACE.get_ascent(size)-FACE.get_descent(size))*.5)
	e.text_pos=(point+Vector2(p.x,0)+e.metrics).round()
	e.tint=Color(c,1.0-age*age)
	entries.append(e)

func paint(canvas:CanvasItem):
	# Keep the two font passes together, avoiding a material change per hit.
	for e in entries:
		canvas.draw_string_outline(FACE,e.text_pos,e.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,e.pixels,5,Color(SHADE,e.tint.a))
	for e in entries:
		canvas.draw_string(FACE,e.text_pos,e.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,e.pixels,e.tint)
