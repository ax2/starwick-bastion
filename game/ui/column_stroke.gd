extends RefCounted
# All gestures work in the already-transformed input rectangle. The source
# arrays and the battle model stay untouched until the user releases inside.
var bounds:=Rect2()
var start:Array=[]
var low:Array=[]
var draft:Array=[]
var visited:=0
var column:=-1
var level:=-1
var center_level:=-1
var previous:=Vector2.ZERO

func reset():
	bounds=Rect2()
	start=[]
	low=[]
	draft=[]
	column=-1
	level=-1
	center_level=-1
	visited=0

func active() -> bool:
	return bounds.has_area()

func begin(rect:Rect2,initial:Array,floor_ranks:Array,p:Vector2):
	reset()
	if not rect.has_point(p) or initial.size()!=6 or floor_ranks.size()!=6:
		return
	bounds=rect
	start=initial.duplicate()
	low=floor_ranks.duplicate()
	draft=start.duplicate()
	sample(p)

func set_level(col:int,depth:int):
	draft[col]=clampi(depth,low[col],4)
	visited|=1<<col

func sample(p:Vector2):
	if not active():
		return
	if not bounds.has_point(p):
		draft=start.duplicate()
		visited=0
		column=-1
		level=-1
		center_level=-1
		return
	var pos:Vector2=(p-bounds.position)/bounds.size*Vector2(6,4)
	var x:=clampi(floori(pos.x),0,5)
	var y:=clampi(1+floori(pos.y),1,4)
	# Intersect the finger path with column centres. Sampling at column exits
	# would produce different stairs at 30 Hz, 60 Hz or in the reverse direction.
	if column<0:
		center_level=y
	else:
		if x!=column:
			if center_level>=0:
				set_level(column,center_level)
			center_level=-1
		var delta:=pos-previous
		if absf(delta.x)>.0001:
			for col in range(mini(column,x),maxi(column,x)+1):
				var ratio:=(col+.5-previous.x)/delta.x
				if ratio<=0 or ratio>1.00001:
					continue
				var depth:=1+floori(lerpf(previous.y,pos.y,ratio)+.00001)
				if col==x:
					center_level=depth
				else:
					set_level(col,depth)
		if x==column and absf(delta.y)>absf(delta.x)*1.6:
			center_level=y
	previous=pos
	column=x
	level=y
	set_level(x,y)

func hint() -> String:
	if column<0:
		return "已移出选区，松开取消"
	if level<low[column]:
		return "第 %d 列有驻军，至少保留 %d 排"%[column+1,low[column]]
	return "第 %d 列   ·   保留 %d 排    ·    拖出取消"%[column+1,level]

func paint(v,grid:Rect2,practice:bool):
	if column<0:
		return
	var size:=grid.size/Vector2(6,4)
	var last:=Vector2.ZERO
	for col in range(6):
		var touched:bool=bool(visited&(1<<col))
		var lit:=column==col
		var bottom:int=draft[col]
		var color:Color=v.GOLD if lit else v.TEAL
		if lit and low[col]>level:
			color=v.RED
		var mid:=grid.position+size*Vector2(col+.5,bottom-.5)
		if practice:
			for i in range(4):
				var r:=Rect2(grid.position+size*Vector2(col,i),size).grow(-3)
				var edge:Color=v.EDGE
				var fill:=Color("07142ebc")
				if i<bottom:
					edge=Color(color,.9 if touched else .45)
					fill=Color("0c385bbf")
				if i==bottom-1:
					fill=Color("285394ea" if not touched else "0d666ce6")
				v.panel(r,fill,edge,12)
				v.label("%d 排"%(i+1),r.get_center().x,r.get_center().y,22,color if i+1==bottom else v.CREAM,85,3)
		if touched:
			var r:=Rect2(grid.position+size*Vector2(col,0),size*Vector2(1,bottom)).grow(-2)
			v.panel(r,Color(color,.06),color,13,4 if lit else 2)
			var anchor:=mid+Vector2(0,size.y*.5-5)
			if last!=Vector2.ZERO:
				var divider:=(last.x+anchor.x)*.5
				var path:=PackedVector2Array([last,anchor])
				if last.y!=anchor.y:
					path=PackedVector2Array([last,Vector2(divider,last.y),Vector2(divider,anchor.y),anchor])
				v.draw_polyline(path,v.INK,7,true)
				v.draw_polyline(path,v.TEAL,3,true)
			v.gem(anchor,11,v.INK)
			v.gem(anchor,7,color)
			last=anchor
