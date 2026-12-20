extends "res://ui/formation.gd"
const Plan=Game.Deployment
var layout:=Plan.new()
var layout_drag:=-1
var layout_drop:=-1

func start_layout():
	layout.begin(deploy_drafts[editing],size_drafts[editing]==1)

func layout_cell_id(key:String) -> int:
	if key.begins_with("station"):
		var id:=int(key.trim_prefix("station"))
		if id>=0 and id<Game.Rampart.BASE:
			return id
	return -1

func drag_station(key:String,point:Vector2,delta:float):
	var src:=layout_cell_id(key)
	if src in layout.cells and (delta>18 or layout_drag>=0):
		layout_drag=src
		layout_drop=layout_cell_id(query(point))

func layout_action(key:String):
	if key.begins_with("station"):
		if layout.tap(layout_cell_id(key)):
			audio.play("deploy")
	elif key.begins_with("pattern"):
		var k:=int(key.right(1))
		if layout.replace(Plan.EXAMPLES[k]):
			audio.play("deploy")
	elif key in ["slim_start","wide_start"]:
		if layout.revise(layout.cells,key=="slim_start"):
			audio.play("deploy")
	elif key=="flip":
		layout.replace(Plan.flip(layout.cells))
	elif key=="undo":
		layout.undo()

func station_position(i:int,y:float) -> Vector2:
	var cell:Vector2i=Game.Rampart.START[i]
	return Vector2(105+cell.x*102,y+385+cell.y*120)

func lane_caption(lane:int,count:int,capacity:int,x:float,y:float):
	var tint:=GOLD if count else RED
	panel(Rect2(x-88,y-25,176,50),Color("091a34eb"),tint,15,2)
	label("%s  %d / %d"%[LANE_NAMES[lane],count,capacity],x,y,24,tint,162)

# The editor keeps fixed drop targets while the inset shows battle elevations.
func lane_inset(lane:int,slots:Array,shape:Game.Rampart,x:float,y:float):
	panel(Rect2(x-72,y-24,144,52),Color("09172cdb"),Color("577ca5"),12,1)
	for col in range(2*lane,2*lane+2):
		for row in range(shape.heights[col]):
			var seat:=Game.Rampart.START.find(Vector2i(col,row))
			var filled:=seat in slots
			var top:float=y+4-21*(shape.lane_rows[lane]-1-row)
			var cell:=Rect2(x-58+61*(col%2),top,55,16)
			var edge:=GOLD if filled else Color("627fa5")
			panel(cell,Color("ffbf51") if filled else Color("142744"),edge,5,2)

func layout_overview(slots:Array,y:float,focus:int,shape:Game.Rampart):
	var n:=layout.counts(slots)
	# Ghost markers use the pending layout. A cancelled drag never writes it.
	for lane in range(3):
		var x:=156+204*lane
		if lane>0:
			draw_dashed_line(Vector2(x-102,y+185),Vector2(x-102,y+566),Color("d4e4fe91"),2,10)
		var size:int=shape.heights[2*lane]+shape.heights[2*lane+1]
		lane_caption(lane,n[lane],size,x,y+223)
		if layout.compact:
			lane_inset(lane,slots,shape,x,y+278)
			continue
		for j in range(2):
			var v:=y+273+j*19+sin(t*4)*3
			var ink:=RED if n[lane]==0 else CREAM
			var arrow:=PackedVector2Array([Vector2(x-24,v-6),Vector2(x,v+5),Vector2(x+24,v-6)])
			draw_polyline(arrow,INK,8,true)
			draw_polyline(arrow,ink,4,true)
	for i in range(slots.size()):
		if roster[Plan.MEMBERS[i]]!=7:
			continue
		for j in range(slots.size()):
			if roster[Plan.MEMBERS[j]]==7 or not Plan.linked(shape,slots[i],slots[j]):
				continue
			var a:=station_position(slots[i],y)
			var b:=station_position(slots[j],y)
			var d:=a.direction_to(b)
			draw_line(a,b,INK,10,true)
			draw_line(a,b,TEAL,4,true)
			mark((a+b)*.5+d*2*sin(6*t),13,TEAL)
	for id in range(Game.Rampart.BASE):
		var p:=station_position(id,y)
		var r:=Rect2(p-Vector2(51,60),Vector2(102,120))
		interactive("station"+str(id),r)
		var selected_here:=focus==id and layout_drag<0
		var dest:=layout_drop==id and layout_drag>=0
		var member:=slots.find(id)
		var spot:=dest or selected_here
		var edge:=GOLD if selected_here else TEAL
		if spot:
			panel(r.grow(-3),Color(edge,.16),edge,17,3)
		if member<0:
			if Game.Rampart.START[id] not in shape.cells:
				var ghost:=TEAL if focus>=0 else Color("7292b8")
				panel(Rect2(p-Vector2(42,35),Vector2(84,70)),Color("0e203eaf"),Color(ghost,.48),19)
				label("+" if focus<0 else "移入",p.x,p.y,26 if focus<0 else 21,ghost,75)
				continue
			foothold(p,TEAL if focus>=0 else Color("87a5d1"),true,focus>=0)
			continue
		var kind:int=roster[Plan.MEMBERS[member]]
		var tint:=Color(C.GUARDS[kind].color)
		var linked:=false
		for k in range(slots.size()):
			if roster[Plan.MEMBERS[k]]==7 and kind!=7 and Plan.linked(shape,slots[k],id):
				linked=true
		glow(p,73,Color(tint,.58))
		foothold(p,edge if spot else (TEAL if linked else tint),false,spot)
		sprite("guard",kind,p-Vector2(0,11+int(spot)*sin(t*5)*3),90)
		if linked:
			gem(p+Vector2(34,-32),14,INK)
			mark(p+Vector2(34,-32),12,TEAL)
		label(C.GUARDS[kind].name,p.x,p.y+34,21,edge if spot else CREAM,90,5)

func layout_feedback(slots:Array,y:float,focus:int):
	var source:=layout.cells.find(focus)
	var unit:int=roster[0] if source<0 else roster[Plan.MEMBERS[source]]
	if source<0 and 7 in roster.slice(0,3):
		unit=7
	var n:=layout.counts(slots)
	var frontline:=0
	for id in slots:
		frontline+=int(layout.wall.row(id)==0)
	var detail:="前排 %d 人     ·     后排 %d 人"%[frontline,4-frontline]
	var tip:="前排射程更远，开战后可合成"
	var ink:=TEAL
	if 7 in roster.slice(0,3):
		detail="前排 %d 人    ·    潮歌可加速 %d 人"%[frontline,layout.neighbors(slots,roster)]
		tip="将潮歌与队友放在相邻位置" if layout.neighbors(slots,roster)==0 else "青色连线标记受到加速的队友"
		if layout.compact and frontline<4:
			tip="加速按实际墙高判定，见上方阵位图"
	if n.has(0):
		var empty:=PackedStringArray()
		for i in range(n.size()):
			if n[i]==0:
				empty.append(LANE_NAMES[i])
		tip="、".join(empty)+"空缺，跨路支援伤害较低"
		ink=RED
	if source>=0:
		var name:String=C.GUARDS[unit].name
		if layout_drag<0:
			detail=name+"    ·    选择目的地"
			tip="点空位移动，点另一人交换位置"
			ink=GOLD
		elif layout_drop==-1 or layout_drop==layout_drag:
			detail="松开取消"
		else:
			var target:=layout.cells.find(layout_drop)
			var dest:String=LANE_NAMES[layout.wall.lane(layout_drop)]+("前排" if layout.wall.row(layout_drop)==0 else "后排")
			detail=name+"移至"+dest
			if not n.has(0) and 7 in roster.slice(0,3):
				tip="潮歌相邻加速    %d 人   →   %d 人"%[layout.neighbors(layout.cells,roster),layout.neighbors(slots,roster)]
			if target>=0:
				detail=name+"与"+C.GUARDS[roster[Plan.MEMBERS[target]]].name+"交换位置"
	panel(Rect2(59,y+612,602,144),Color("0b1935"),EDGE,21)
	sprite("guard",unit,Vector2(135,y+682),117)
	label(detail,420,y+660,27,GOLD,435)
	label(tip,420,y+713,23,ink,441)

func layout_menu(cy:float,region:int):
	var y:=cy-548
	panel(Rect2(21,y,678,1096),NIGHT,GOLD,33,3)
	var active:=layout_drag if layout_drag>=0 else layout.selected
	var slots:=layout.arrange(layout_drag,layout_drop) if layout_drag>=0 else layout.cells
	var shape:=Plan.opening(slots,layout.compact)
	var title:String=["一队","二队","三队"][editing]+"布阵    ·    %d 位"%shape.cells.size()
	label(title,207,y+60,34,GOLD,333)
	button("slim_start",Rect2(389,y+23,130,75),"精简","mint" if layout.compact else "dark",26)
	button("wide_start",Rect2(527,y+23,135,75),"双排","mint" if not layout.compact else "dark",26)
	if layout_drag<0:
		var info:="精简只保留有人驻守的后排，拖入即可启用" if layout.compact else "拖动或点选调位    ·    点精简收起空后排"
		label(info,360,y+129,23,BLUE,601)
	else:
		var unit:int=roster[Plan.MEMBERS[layout.cells.find(layout_drag)]]
		var feedback:="松开取消"
		if layout_drop>=0 and layout_drop!=layout_drag:
			feedback="松开交换位置" if layout_drop in layout.cells else "松开移至"+LANE_NAMES[layout.wall.lane(layout_drop)]+("前排" if layout.wall.row(layout_drop)==0 else "后排")
		var x:=clampf(menu_point(pointer).x,274,446)
		sprite("guard",unit,Vector2(x-129,y+121),72)
		label(feedback,x+38,y+124,26,TEAL,250)
	var arena=gallery.sheet(Gallery.ARENAS[region])
	var scene:=Rect2(51,y+170,618,186)
	var width:float=arena.get_width()
	var cutoff:=186.0/618.0*width
	draw_texture_rect_region(arena,scene,Rect2(0,arena.get_height()-cutoff,width,cutoff))
	draw_rect(scene,Color("080f2445"))
	draw_texture_rect(gallery.sheet("rampart"),Rect2(51,y+306,618,278),false)
	draw_rect(Rect2(51,y+317,618,267),Color("0a174440"))
	draw_rect(Rect2(51,y+170,618,414),Color("b89556"),false,3)
	layout_overview(slots,y,active,shape)
	layout_feedback(slots,y,active)
	for i in range(4):
		var lit:bool=Plan.equivalent(slots,Plan.EXAMPLES[i])
		button("pattern"+str(i),Rect2(53+153*i,y+781,146,75),Plan.LABELS[i],"gold" if lit else "blue",26)
	button("flip",Rect2(53,y+866,297,74),"左右翻转","dark",25)
	button("undo",Rect2(363,y+866,297,74),"撤销上一步","off" if layout.past.is_empty() else "dark",25)
	label("返回编队保留草稿，启用时保存三队修改",360,y+968,22,BLUE,589)
	button("back",Rect2(50,y+1000,143,77),"取消","dark",26)
	button("keep_layout",Rect2(203,y+1000,209,77),"返回编队","blue",26)
	button("apply_layout",Rect2(422,y+1000,244,77),"启用"+["一队","二队","三队"][editing],"gold",27)
