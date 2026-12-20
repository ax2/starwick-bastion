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

const VIOLET:=Color("e7adff")
const COMMAND_HEIGHT:=146.0
const LANE_NAMES:=["左路","中路","右路"]
var folded:=false
const MergeTray=preload("res://ui/merge_tray.gd")
var merge_tray:=MergeTray.new()
var merge_routes:=0
var deploying:=false
var blueprint:=preload("res://ui/construction_view.gd").new()
var build_col:=-1
var reclaim_col:=-1

var pitch:float:
	get:
		if game==null or game.ramp.rows<=2:
			return 84.0
		return 78.0 if game.ramp.rows==3 else 73.0

var wall_height:float:
	get:
		if folded:
			return 78.0
		return 19.0+pitch*(game.ramp.rows if game!=null else 2)

var board_y:float:
	get: return h-COMMAND_HEIGHT-wall_height

func lane_y(lane:int) -> float:
	if folded or game==null:
		return board_y
	return h-COMMAND_HEIGHT-19.0-game.ramp.lane_rows[lane]*pitch

func road_height() -> float:
	if folded:
		return board_y
	var minimum:=mini(2,game.ramp.lane_rows.min())
	return h-COMMAND_HEIGHT-19.0-minimum*pitch

func lane_x(lane: int) -> float:
	return 138+222*lane

func col_x(col: int) -> float:
	return lane_x(col>>1)+(-54 if col%2==0 else 54)

func rowpos(i: int) -> Vector2:
	var cell:Vector2i=game.ramp.cells[i]
	if folded:
		return Vector2(lane_x(cell.x>>1),board_y+38)
	return Vector2(col_x(cell.x),lane_y(cell.x>>1)+17+pitch*(cell.y+.5))

func tile(i: int) -> Rect2:
	return Rect2(rowpos(i)-Vector2(54,pitch*.5),Vector2(108,pitch))

func slot_at(p: Vector2,snap:=false) -> int:
	if folded or game==null or p.y<board_y+10 or p.y>=h-COMMAND_HEIGHT:
		return -1
	if snap:
		# For an intentional drag only, share each six-unit lane divider
		# equally between its two cells. Empty wall edges stay inert.
		for x in [249,471]:
			if absf(p.x-x)<=3.0:
				p.x=x+(-3.5 if p.x<x else 3.5)
	for i in range(game.board.size()):
		if tile(i).has_point(p):
			return i
	return -1

func lane_count(lane: int) -> int:
	var n:=0
	for i in range(game.board.size()):
		n+=int(game.ramp.lane(i)==lane and game.board[i]!=null)
	return n

func draw_small_wall():
	merge_routes=MergeTray.available(game)
	interactive("open_front",Rect2(0,board_y,720,wall_height))
	for lane in range(3):
		var x:=lane_x(lane)
		var v:=board_y+43
		var cells:int=game.ramp.heights[lane*2]+game.ramp.heights[lane*2+1]
		var best=null
		var arrived:=false
		for j in range(fx.size()-1,-1,-1):
			var e=fx[j]
			if e.type in ["summon","merge"] and game.ramp.lane(e.slot)==lane and game.board[e.slot]!=null:
				best=game.board[e.slot]
				arrived=true
				panel(Rect2(x-108,v-36,216,68),Color(TEAL,.21),TEAL,14,3)
				glow(Vector2(x-65,v),63,TEAL)
				break
		for i in range(0 if arrived else game.board.size()):
			var unit=game.board[i]
			if unit!=null and game.ramp.lane(i)==lane and (best==null or unit.star>best.star):
				best=unit
		if best!=null:
			sprite("elite" if best.star>=3 else "guard",best.kind,Vector2(x-65,v),62)
			if best.star>1:
				glyph(BADGE,Vector2(x-92,v-16),Vector2(16,16),Color(C.RANK_COLOR[best.star]))
				label(str(best.star),x-92,v-16,17,INK,19)
		else:
			icon(4,x-65,v,47)
		var can_merge:bool=(merge_routes&(1<<lane))!=0
		if can_merge and not deploying:
			var hint:=VIOLET if game.ambush.warns(lane) else (GOLD if game.cast_lane==lane else TEAL)
			var top:=Vector2(x+93,v-3+sin(t*5)*3)
			glow(top,24,Color(hint,.4))
			for dy in [0,11]:
				var p:=top+Vector2(0,dy)
				draw_polyline(PackedVector2Array([p+Vector2(-8,3),p+Vector2(0,-5),p+Vector2(8,3)]),hint,3,true)
		var lock:float=game.blocked[lane]
		var detail: String="封锁 %.1f"%lock if lock>0 else "%s  %d / %d"%[LANE_NAMES[lane],lane_count(lane),cells]
		var centered:=x+(22 if can_merge else 31)
		var room:=107 if can_merge else 132
		if game.ambush.warns(lane):
			label("%s %.1f"%[LANE_NAMES[lane],game.ambush.seconds()],centered,v,24,VIOLET,room,4)
			panel(Rect2(x-108,v-36,216,68),Color.TRANSPARENT,VIOLET,14,3)
		else:
			label(detail,centered,v,23,RED if lock>0 else CREAM,room,3)

func foothold(p:Vector2,edge:Color,empty:bool,highlight:bool):
	var center:=p+Vector2(0,5 if empty else 18)
	var half:=Vector2(39,17) if empty else Vector2(44,12)
	glyph(DISC,center+Vector2(0,4),half+Vector2(2,2),Color("070e22d9"))
	glyph(DISC,center,half,Color("0b1935ba") if empty else Color(edge.darkened(.68),.86))
	glyph(VACANT if empty else PLATFORM,center,Vector2(56,27),edge)
	if empty:
		glyph(CROSS,center,Vector2(12,12),TEAL if highlight else Color("9ebde1a9"))

func lane_masonry(lane:int):
	var y:=lane_y(lane)
	var base:=h-COMMAND_HEIGHT
	var texture=gallery.sheet("rampart")
	var left:float=[0,249,471][lane]
	var right:float=[249,471,720][lane]
	var src:=Rect2(left*texture.get_width()/720,0,(right-left)*texture.get_width()/720,texture.get_height())
	draw_texture_rect_region(texture,Rect2(left,y-8,right-left,base-y+8),src)
	var x:=lane_x(lane)
	var danger:bool=game.cast_lane==lane
	var rift:bool=game.ambush.warns(lane)
	var line_color:=RED if danger else (VIOLET if rift else GOLD)
	draw_line(Vector2(x-100,y+5),Vector2(x+100,y+5),INK,7,true)
	draw_line(Vector2(x-100,y+5),Vector2(x+100,y+5),line_color,2.5,true)
	gem(Vector2(x,y+5),8,line_color)
	if danger or rift:
		panel(Rect2(x-108,y+10,216,base-y-12),Color("ed404026") if danger else Color("ac4bee36"),line_color,14,3)
	if lane==0:
		return
	var prev:=lane_y(lane-1)
	var top:=minf(prev,y)
	var joint:=maxf(prev,y)
	if joint>top:
		draw_line(Vector2(left,top),Vector2(left,joint+13),INK,9)
		draw_line(Vector2(left,top),Vector2(left,joint+12),Color("be9860"),4)
		gem(Vector2(left,top+5),6,GOLD)
	draw_line(Vector2(left,joint+12),Vector2(left,base-7),Color("8db3e060"),2)
	gem(Vector2(left,joint+12),5,GOLD)
	gem(Vector2(left,base-7),5,GOLD)

func gap_area(col:int) -> Rect2:
	var row:int=game.ramp.heights[col]
	var lane:=col>>1
	if row>=game.ramp.lane_rows[lane]:
		return Rect2()
	var center:=Vector2(col_x(col),lane_y(lane)+17+pitch*(row+.5))
	return Rect2(center-Vector2(49,pitch*.44),Vector2(98,pitch*.88))

func build_shortcuts():
	for col in range(6):
		var row:int=game.ramp.heights[col]
		var lane:=col>>1
		if row>=game.ramp.lane_rows[lane]:
			continue
		var r:=gap_area(col)
		var p:=r.get_center()
		var key:="extend"+str(col)
		interactive(key,r)
		var ink:=TEAL if game.mana>=game.ramp.price() else BLUE
		panel(r.grow(-4),Color("173c4e9c") if pressed!=key else Color("245f76"),Color(ink,.43),13)
		label("增援" if deploying and game.ramp.price()==0 else "扩建",p.x,p.y-11,18,ink,84,3)
		if game.ramp.price()>0:
			icon(1,p.x-17,p.y+12,23)
			label(str(game.ramp.price()),p.x+10,p.y+12,20,ink,51,3)
		else:
			label("免费",p.x,p.y+12,20,ink,82,3)
		for gap in range(1,game.ramp.lane_rows[lane]-row):
			var anchor:=p+Vector2(0,pitch*gap)
			gem(anchor,13,Color("557290ac"))
			gem(anchor,8,INK)

func seal_target(i:int) -> bool:
	if not game.ambush.warns(game.ramp.lane(i)) or game.board[i]==null:
		return false
	if selected>=0:
		return game.pair(selected,i)
	for index in range(game.board.size()):
		if game.pair(i,index):
			return true
	return false

func battlement():
	if folded:
		draw_texture_rect(gallery.sheet("rampart"),Rect2(0,board_y-8,720,wall_height+8),false)
		draw_rect(Rect2(0,board_y+4,720,wall_height-4),Color("07122c58"))
		draw_small_wall()
		return
	var target:=slot_at(pointer,true) if dragging else -1
	for lane in range(3):
		lane_masonry(lane)
	build_shortcuts()
	var singer:bool=selected>=0 and game.board[selected]!=null and game.board[selected].kind==7
	for i in range(game.board.size()):
		var p:=rowpos(i)
		var u=game.board[i]
		var moving:=drag==i and dragging
		var active:=selected==i or target==i
		var matchable:bool=game.pair(selected,i)
		var suggested:bool=game.ambush.active() and seal_target(i)
		var lit:=active or matchable or suggested
		if lit:
			var color:=VIOLET if suggested else (TEAL if matchable else GOLD)
			panel(tile(i).grow(-2),Color(color,.13+.04*sin(7*t)),color,18,3)
			glow(p,59,Color(color,.32))
		if singer and not lit and game.ramp.adjacent(selected,i):
			var color:=TEAL if u!=null and u.kind!=7 else BLUE
			panel(tile(i).grow(-3),Color(color,.1),color,16,2)
			mark(p+Vector2(38,-pitch*.24),8,color)
		if u==null or moving:
			foothold(p,TEAL if selected>=0 else Color("537499c4"),true,selected>=0)
			continue
		var grade:=Color(C.RANK_COLOR[u.star])
		var ink:=Color(C.GUARDS[u.kind].color)
		foothold(p,GOLD if active else (TEAL if matchable else grade),false,lit)
		glow(p,50,Color(ink,.43))
		if u.star>=3:
			for side in [-1,1]:
				mark(p+Vector2(side*35,4+6*sin(t*3+i+side)),5+u.star,grade)
	# Keep bases, characters, badges and text in distinct draw passes.
	# Atlas quads within each pass can share a single rendering command.
	for i in range(game.board.size()):
		var u=game.board[i]
		if u==null or (drag==i and dragging):
			continue
		var p:=rowpos(i)
		var lift:float=(u.kick*35 if u.kick>0 else 0)+sin(t*3+i)*1.6
		var height:=minf(pitch+1,71+2*u.star)
		sprite("elite" if u.star>=3 else "guard",u.kind,p-Vector2(0,4+lift),height)
	for i in range(game.board.size()):
		var u=game.board[i]
		if u==null or (drag==i and dragging):
			continue
		var p:=rowpos(i)
		var badge:=p+Vector2(-37,-pitch*.22)
		glyph(BADGE,badge,Vector2(17,17),Color(C.RANK_COLOR[u.star]))
		for n in range(game.marks[u.kind]):
			gem(p+Vector2(38,9-11*n),5,TEAL)
		if not game.pair(selected,i) and not (game.ambush.active() and seal_target(i)):
			for j in range(u.star):
				var spot:=p+Vector2((j-(u.star-1)*.5)*13,pitch*.28)
				glyph(LEVEL_STAR,spot,Vector2(8,8),Color.WHITE)
	for i in range(game.board.size()):
		var u=game.board[i]
		if u==null or (drag==i and dragging):
			continue
		var p:=rowpos(i)
		label(str(u.star),p.x-37,p.y-pitch*.22,18,INK,22)
		if game.ambush.active() and seal_target(i):
			label("封印",p.x,p.y+20,21,VIOLET,86,5)
		elif game.pair(selected,i):
			label("合成",p.x,p.y+20,21,TEAL,86,5)
	for lane in range(3):
		if game.blocked[lane]>0:
			var x:=lane_x(lane)
			var y:=lane_y(lane)
			var height:=h-COMMAND_HEIGHT-y
			draw_rect(Rect2(x-108,y+12,216,height-14),Color("620d2773"))
			label("封锁 %.1f"%game.blocked[lane],x,y+height*.5,26,RED,182,6)

func hover_copy(src:int,dst:int) -> Array:
	if dst<0 or src==dst:
		return ["松开取消","守卫留在原位",BLUE]
	var lane:int=game.ramp.lane(dst)
	var route:String=LANE_NAMES[lane]
	if game.pair(src,dst):
		var verb:="冲击"+route
		if game.ambush.warns(lane):
			return ["合成  %d 星"%(game.board[src].star+1),"封印%s +%d"%[route,Game.Ambush.REWARD],VIOLET]
		if game.cast_lane==lane:
			verb="打断"+route+"施法"
		elif game.blocked[lane]>0:
			verb="解除"+route+"封锁"
		return ["合成  %d 星"%(game.board[src].star+1),verb,TEAL]
	if game.board[dst]==null:
		return ["移至"+route,"前排射程更远" if game.ramp.row(dst)==0 else "移到空位",GOLD]
	var other=game.board[dst]
	return ["交换位置","%s · %d 星%s"%[route,other.star,C.GUARDS[other.kind].name],GOLD]

func drag_preview(avoid:Vector2):
	var unit=game.board[drag]
	var dst:=slot_at(pointer,true)
	var target:=tile(dst).grow(-5) if dst>=0 else Rect2()
	var preview_star:int=unit.star+int(game.pair(drag,dst))
	float_guard(unit.kind,preview_star,hover_copy(drag,dst),target,avoid)

func receive_zone(lane:int) -> Rect2:
	# The extra band only exists while pulling a recruit from the command bar.
	return Rect2(lane_x(lane)-111,board_y-62,222,wall_height+62)

func relief_zone(lane:int) -> Rect2:
	return Rect2(lane_x(lane)-106,lane_y(lane)-80,212,78)

func relief_column(lane:int) -> int:
	if game.ramp.lane_vacancy(game.board,lane)>=0:
		return -1
	return game.ramp.free_column(lane)

func summon_target(p:Vector2) -> Dictionary:
	var result:={"slot":-1,"lane":-1,"column":-1,"gap":false,"allowed":false,"reason":"松开取消"}
	if folded:
		for lane in range(3):
			if receive_zone(lane).has_point(p):
				result.lane=lane
				result.slot=game.ramp.lane_vacancy(game.board,lane)
				if result.slot<0:
					result.column=game.ramp.free_column(lane)
				break
	else:
		result.slot=slot_at(p,true)
		if result.slot>=0:
			result.lane=game.ramp.lane(result.slot)
		elif game.board.size()<Game.Rampart.BASE:
			for i in range(Game.Rampart.WIDTH):
				if gap_area(i).has_point(p):
					result.lane=i>>1
					result.column=i
					result.gap=true
					break
			for lane in range(3):
				if not relief_zone(lane).has_point(p):
					continue
				var col:=relief_column(lane)
				if col>=0:
					result.column=col
					result.lane=lane
				break
	if result.lane<0:
		return result
	if result.slot<0 and result.column<0:
		result.reason=LANE_NAMES[result.lane]+"已满"
	elif result.slot>=0 and game.board[result.slot]!=null:
		result.reason="已有守卫"
	elif not game.can_play():
		result.reason="暂不可用"
	elif game.mana<game.price():
		result.reason="还差 %d 晶石"%(game.price()-game.mana)
	else:
		result.allowed=true
		result.reason=""
	return result

func summon_preview(avoid:Vector2):
	var drop:=summon_target(pointer)
	var dst:int=drop.slot
	var route:int=drop.lane
	var id:int=game.bag[0]
	var star:int=game.next_star()
	var ink:=TEAL if drop.allowed else (BLUE if route<0 else RED)
	var copy:=[drop.reason,"不会消耗晶石",ink]
	if drop.allowed:
		copy[0]="%s  %d 星"%[C.GUARDS[id].name,star]
		if drop.column>=0:
			copy[1]="%s增援 · %d 晶石"%[LANE_NAMES[route],game.price()]
		else:
			copy[1]="%s第%d排 · %d 晶石"%[LANE_NAMES[route],game.ramp.row(dst)+1,game.price()]
	var target:=Rect2()
	if folded:
		for lane in range(3):
			var n:int=game.ramp.heights[lane*2]+game.ramp.heights[lane*2+1]-lane_count(lane)
			var free:bool=n==0 and game.ramp.free_column(lane)>=0
			var edge:=ink if lane==route else (TEAL if n>0 or free else RED)
			var r:=receive_zone(lane).grow(-4)
			panel(r,Color(edge,.13 if route==lane else .04),edge,19,3 if route==lane else 1)
			panel(Rect2(r.position,Vector2(r.size.x,52)),Color("0c1b39f2"),edge,16)
			var text:="可放 %d 人"%n if n>0 else ("免费加位" if free else "已满")
			label(text,lane_x(lane),r.position.y+25,23,edge,186)
			if lane==route:
				target=r
	elif dst>=0:
		target=tile(dst).grow(-4)
		panel(target,Color(ink,.19),ink,14,2)
		if drop.allowed:
			sprite("guard",id,rowpos(dst)-Vector2(0,6),minf(74,pitch),Color(1,1,1,.75))
	if drop.gap:
		target=gap_area(drop.column)
	if not folded and game.board.size()<Game.Rampart.BASE:
		for lane in range(3):
			if relief_column(lane)<0:
				continue
			var active:bool=route==lane and drop.column>=0 and not drop.gap
			var edge:=ink if active else TEAL
			var area:=relief_zone(lane).grow(-3)
			var center:=area.get_center()
			panel(area,Color("125361f2") if active else Color("091b33ed"),edge,17,3 if active else 2)
			label(LANE_NAMES[lane]+"增援",center.x,center.y-14,25,edge,195)
			label("免费加 1 位",center.x,center.y+15,20,CREAM,195)
			if active:
				target=area
	float_guard(id,star,copy,target,avoid)

func float_guard(kind:int,star:int,copy:Array,r:Rect2,avoid:Vector2):
	var tint:Color=copy[2]
	var here:=r.get_center() if r.has_area() else pointer
	var limit:=board_y-(129 if folded else 73)
	if deploying and not folded and game.board.size()<Game.Rampart.BASE:
		limit=board_y-145
	var anchor:=Vector2(clampf(here.x,159,561),clampf(minf(limit,here.y-111),170,limit))
	if absf(anchor.x-avoid.x)<232 and absf(anchor.y-avoid.y)<144:
		if avoid.x==lane_x(1):
			anchor.y=maxf(170,avoid.y-145)
		else:
			anchor.x=avoid.x+238 if avoid.x<360 else avoid.x-238
	if r.has_area():
		draw_dashed_line(anchor+Vector2(0,36),Vector2(here.x,r.position.y),Color(tint,.86),4,12)
		for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
			var point:Vector2=here+r.size*.5*corner
			var line:=PackedVector2Array([point-Vector2(17*corner.x,0),point,point-Vector2(0,14*corner.y)])
			draw_polyline(line,INK,8,true)
			draw_polyline(line,tint,4,true)
	else:
		glow(here,62,Color(tint,.45))
		gem(here,10,tint)
	# A finger covers the destination. Keep the result and its effect above it.
	panel(Rect2(anchor-Vector2(149,52),Vector2(298,104)),Color("091730f8"),tint,22,3)
	var portrait:=anchor-Vector2(91,0)
	glow(portrait,55,Color(tint,.25))
	sprite("elite" if star>=3 else "guard",kind,portrait,93)
	label(copy[0],anchor.x+45,anchor.y-18,29,tint,177)
	label(copy[1],anchor.x+45,anchor.y+19,21,CREAM,177)

func next_column() -> int:
	var best:=-1
	for col in range(Game.Rampart.WIDTH):
		if game.ramp.can_add(col) and (best==-1 or game.ramp.heights[col]<game.ramp.heights[best]):
			best=col
	return best

func build_name(col:int) -> String:
	return LANE_NAMES[col>>1]+("左列" if col%2==0 else "右列")

func layout_cell(p:Vector2i,pos:Vector2):
	var index:int=game.ramp.cells.find(p)
	var rect:=Rect2(pos-Vector2(45,41),Vector2(90,82))
	if index<0:
		if build_col==p.x and p.y==game.ramp.heights[p.x]:
			panel(rect,Color("624a26"),GOLD,15,3)
			label("+1",pos.x,pos.y,29,GOLD,83,3)
		else:
			draw_line(pos-Vector2(20,0),pos+Vector2(20,0),Color("273c5a"),2)
		return
	var unit=game.board[index]
	if unit==null and game.ramp.end_slot(p.x)==index:
		var active:=p.x==reclaim_col
		button("reclaim"+str(p.x),rect,"移出" if active else "移 / 退","red" if active else "blue",21)
		return
	panel(rect,Color("142946"),EDGE,14)
	if unit==null:
		label("空位",pos.x,pos.y,21,BLUE,81)
	else:
		sprite("elite" if unit.star>=3 else "guard",unit.kind,pos-Vector2(0,5),68)
		label("%d 星"%unit.star,pos.x,pos.y+25,18,Color(C.RANK_COLOR[unit.star]),86,4)

func preview_lane(lane:int,y:float):
	var cx:=152+208*lane
	var cap:int=game.ramp.lane_rows[lane]
	var high:=build_col>=0 and (build_col>>1)==lane
	var source:=reclaim_col>=0 and (reclaim_col>>1)==lane
	var count:int=game.ramp.heights[lane*2]+game.ramp.heights[lane*2+1]
	label("%s  %d / %d"%[LANE_NAMES[lane],lane_count(lane),count],cx,y+237,25,GOLD if high else (RED if source else CREAM),185)
	if lane>0:
		draw_line(Vector2(cx-104,y+235),Vector2(cx-104,y+735),Color("5c79a499"),2)
	if high:
		cap=maxi(cap,game.ramp.heights[build_col]+1)
	for offset in range(2):
		var col:=lane*2+offset
		var x:=cx+(-49 if offset==0 else 49)
		var box:=Rect2(x-45,y+272,90,83)
		if col==reclaim_col:
			button("skip_move",box,"退回","gold" if build_col==-1 else "dark",22)
		elif game.ramp.can_add(col):
			button("grow_col"+str(col),box,"+" if col!=build_col else "+1","gold" if col==build_col else "mint",30)
		else:
			panel(box.grow(-3),Color("142946"),EDGE,14)
			label("已满",x,y+312,21,BLUE,83)
		for j in range(4):
			layout_cell(Vector2i(col,j-4+cap),Vector2(x,y+409+j*91))

func rampart_menu(cy:float):
	var y:=cy-519
	panel(Rect2(24,y,672,1038),NIGHT,GOLD,30,3)
	label("调整阵地",216,y+58,41,GOLD,286)
	button("multi_wall",Rect2(436,y+22,204,74),"多列调整","mint",25)
	var used:int=game.board.size()-game.board.count(null)
	label("出战 %d / %d    ·    最多 %d 人    ·    本局有效"%[used,game.board.size(),Game.Rampart.LIMIT],360,y+116,24,BLUE,588)
	icon(1,271,y+173,49)
	label("晶石   %d"%game.mana,391,y+173,28,TEAL,240)
	for lane in range(3):
		preview_lane(lane,y)
	var info:="所有列都已建满"
	var detail:="合成或回收守卫后，末排空位可以撤回"
	var action:=""
	var key:=""
	var style:="gold"
	var currency:=-1
	var ink:=BLUE
	if reclaim_col>=0:
		if build_col>=0:
			info=build_name(reclaim_col)+"    →    "+build_name(build_col)
			detail="移走空位，原阵位上的其他守卫保持不变"
			action="免费移位"
			key="remodel_cell"
			style="mint"
		else:
			info="%s    ·    撤回一位后还可部署 %d 人"%[build_name(reclaim_col),game.board.size()-1]
			detail="点其他列的 + 免费移位，或确认退回晶石"
			action="撤回    +%d"%game.ramp.rebate()
			key="remodel_cell"
			currency=1
			if game.ramp.rebate()==0:
				detail="前 12 位免费，撤回时不返还晶石"
				action="免费撤回"
				currency=-1
	elif build_col>=0:
		var cost:int=game.ramp.price()
		info="%s    ·    第 %d 排新增 1 个空位"%[build_name(build_col),game.ramp.heights[build_col]+1]
		detail="点 + 选列    ·    多列调整可收至单排"
		if game.ramp.rows>2:
			detail="点 + 选列    ·    点「移 / 退」可调整末排空位"
		if game.mana<cost:
			detail="还差 %d 晶石，击退敌军或回收守卫可获得晶石"%(cost-game.mana)
			style="off"
			ink=RED
		action="扩建    %d"%cost
		key="build_cell"
		currency=1
		if cost==0:
			detail="还有 %d 个免费阵位可用，可选任一未满列"%(Game.Rampart.BASE-game.board.size())
			action="免费扩建"
			currency=-1
	label(info,360,y+791,27,GOLD,599)
	label(detail,360,y+851,23,ink,597)
	if action=="":
		button("back",Rect2(86,y+901,548,91),"返回战斗","blue",29)
	else:
		button("back",Rect2(67,y+901,209,91),"取消","dark",28)
		button(key,Rect2(294,y+901,355,91),action,style,28,currency)
