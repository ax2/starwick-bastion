extends RefCounted

# The compact bar stays in place. Sliding up only previews an order.
# A highlighted card must have been drawn before a release can commit it.
const STEP:=Vector2(170,121)
const SIZE:=Vector2(160,111)
var lane:=-1
var choices:Array=[]
var shown:=-1

func reset():
	lane=-1
	shown=-1
	choices.clear()

static func available(g) -> int:
	if not g.can_play():
		return 0
	var seen:={}
	var routes:=0
	for i in range(g.board.size()):
		var unit=g.board[i]
		if unit==null or unit.star>=g.CAP:
			continue
		var key:int=unit.kind*g.CAP+unit.star
		var bit:int=1<<g.ramp.lane(i)
		if key in seen:
			routes|=seen[key]|bit
		else:
			seen[key]=bit
	return routes

func begin(g,route:int):
	reset()
	if route<0 or route>2 or not g.can_play():
		return
	lane=route
	var counts:=[0,0,0]
	for i in range(g.board.size()):
		if g.board[i]!=null:
			counts[g.ramp.lane(i)]+=1
	# Keep a fixed order even when two walls were constructed differently.
	for row in range(g.ramp.lane_rows[lane]):
		for col in [lane*2,lane*2+1]:
			var dst:int=g.ramp.cells.find(Vector2i(col,row))
			if dst<0 or g.board[dst]==null:
				continue
			var src:=-1
			var best:=-1
			for i in range(g.board.size()):
				if not g.pair(i,dst):
					continue
				var side:int=g.ramp.lane(i)
				# Prefer a local twin, then a lane with a spare defender.
				# Within each group, keep the longer range of the front line.
				var tier:=2 if side==lane else int(counts[side]>1)
				var score:int=tier*32+g.ramp.row(i)*6+5-g.ramp.cells[i].x
				if score>best:
					src=i
					best=score
			if src>=0:
				var unit=g.board[dst]
				var origin:int=g.ramp.lane(src)
				choices.append({"src":src,"dst":dst,"kind":unit.kind,"star":unit.star,
					"a":g.ramp.cells[src],"b":g.ramp.cells[dst],"from":g.board[src],"to":unit,
					"loses_lane":origin!=lane and counts[origin]==1})

func rect(index:int,base:float) -> Rect2:
	var row:=index>>2
	var cols:=mini(choices.size()-4*row,4)
	var half:=STEP.x*cols*.5
	var x:=clampf(138+222*lane,18+half,702-half)
	var center:=Vector2(x-half+(index%4+.5)*STEP.x,base-94-row*STEP.y)
	return Rect2(center-SIZE*.5,SIZE)

func at(point:Vector2,base:float) -> int:
	for i in range(choices.size()):
		if rect(i,base).has_point(point):
			return i
	return -1

func current(g,i:int) -> bool:
	if i<0 or i>=choices.size() or not g.can_play():
		return false
	var c=choices[i]
	return g.pair(c.src,c.dst) and g.ramp.cells[c.src]==c.a and g.ramp.cells[c.dst]==c.b \
		and is_same(g.board[c.src],c.from) and is_same(g.board[c.dst],c.to) \
		and c.to.star==c.star and c.to.kind==c.kind

func preview(v) -> Dictionary:
	var i:=at(v.pointer,v.board_y)
	if not current(v.game,i):
		return {}
	var c=choices[i]
	return v.game.sight(lane,c.b.y,c.kind,c.star+1,true)

func release(g,p:Vector2,base:float) -> bool:
	var i:=at(p,base)
	if shown!=i or not current(g,i):
		return false
	var c=choices[i]
	return g.move(c.src,c.dst)

func post(v,cell:Vector2i) -> String:
	return "%s%d排%s"%[v.LANE_NAMES[cell.x>>1],cell.y+1,"左" if cell.x%2==0 else "右"]

func paint(v,sight:Dictionary):
	shown=at(v.pointer,v.board_y)
	if not current(v.game,shown):
		shown=-1
	var route:String=v.LANE_NAMES[lane]
	var title:=route+"合成    ·    滑到守卫上松手"
	var detail:="卡片显示升星结果，拖回城墙取消"
	var tint:Color=v.TEAL
	if choices.is_empty():
		title=route+"暂无可合成的守卫"
		detail="需要同种同星的两人，五星已满级"
		tint=v.BLUE
	elif shown>=0:
		var c=choices[shown]
		var effect:Array=v.hover_copy(c.src,c.dst)
		tint=effect[2]
		title="%s %d 星    ·    %s    ·    命中 %d 人"%[v.C.GUARDS[c.kind].name,c.star+1,effect[1],sight.get("hits",0)]
		detail=post(v,c.a)+"   →   "+post(v,c.b)
		if c.loses_lane:
			detail+="    ·    "+v.LANE_NAMES[c.a.x>>1]+"将无人驻守"
	var top:float=v.board_y-38-ceilf(choices.size()/4.0)*STEP.y
	v.panel(Rect2(43,top-96,634,91),Color("07152cfa"),tint,19,2)
	v.label(title,360,top-67,26,tint,603)
	var caution:bool=shown>=0 and choices[shown].loses_lane
	v.label(detail,360,top-31,23,v.RED if caution else v.CREAM,603)
	for i in range(choices.size()):
		paint_card(v,i)
	var x:float=v.lane_x(lane)
	v.gem(Vector2(x,v.board_y-17),11,tint)
	v.draw_line(Vector2(x-94,v.board_y-17),Vector2(x-16,v.board_y-17),tint,2.5,true)
	v.draw_line(Vector2(x+16,v.board_y-17),Vector2(x+94,v.board_y-17),tint,2.5,true)

func paint_card(v,i:int):
	var c=choices[i]
	var box:=rect(i,v.board_y)
	var p:=box.get_center()
	var active:=shown==i
	var edge:Color=v.GOLD if active else (v.RED if c.loses_lane else v.EDGE)
	v.panel(box,Color("1d485b" if active else "0a1935fa"),edge,15,4 if active else 2)
	var rank:int=c.star+1
	var star:Color=Color(v.C.RANK_COLOR[rank])
	var spot:=p+Vector2(-36,-17)
	v.glow(spot,54,Color(star,.41))
	v.sprite("elite" if rank>=3 else "guard",c.kind,spot,73)
	v.label(v.C.GUARDS[c.kind].name,p.x+36,p.y-32,22,v.CREAM,74)
	v.label("%d 星"%rank,p.x+36,p.y-4,23,star,74)
	var caption:="落点 %d 排%s"%[c.b.y+1,"左" if c.b.x%2==0 else "右"]
	v.label(caption,p.x,p.y+31,21,edge if active else v.BLUE,148)
