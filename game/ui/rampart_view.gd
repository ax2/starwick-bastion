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

const COMMAND_HEIGHT:=146.0
const LANE_NAMES:=["左路","中路","右路"]
var folded:=false
var build_col:=-1

var pitch:float:
	get:
		if game==null or game.ramp.rows==2:
			return 84.0
		return 78.0 if game.ramp.rows==3 else 73.0

var wall_height:float:
	get:
		if folded:
			return 78.0
		return 19.0+pitch*(game.ramp.rows if game!=null else 2)

var board_y:float:
	get: return h-COMMAND_HEIGHT-wall_height

func lane_x(lane: int) -> float:
	return 138+222*lane

func col_x(col: int) -> float:
	return lane_x(col>>1)+(-54 if col%2==0 else 54)

func rowpos(i: int) -> Vector2:
	var cell:Vector2i=game.ramp.cells[i]
	if folded:
		return Vector2(lane_x(cell.x>>1),board_y+38)
	return Vector2(col_x(cell.x),board_y+17+pitch*(cell.y+.5))

func tile(i: int) -> Rect2:
	return Rect2(rowpos(i)-Vector2(54,pitch*.5),Vector2(108,pitch))

func slot_at(p: Vector2) -> int:
	if folded or game==null or p.y<board_y+10 or p.y>=h-COMMAND_HEIGHT:
		return -1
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
	interactive("open_front",Rect2(0,board_y,720,wall_height))
	for lane in range(3):
		var x:=lane_x(lane)
		var v:=board_y+43
		var cells:int=game.ramp.heights[lane*2]+game.ramp.heights[lane*2+1]
		var best=null
		for i in range(game.board.size()):
			var unit=game.board[i]
			if unit!=null and game.ramp.lane(i)==lane and (best==null or unit.star>best.star):
				best=unit
		if best!=null:
			sprite("elite" if best.star>=3 else "guard",best.kind,Vector2(x-65,v),62)
		else:
			icon(4,x-65,v,47)
		var lock:float=game.blocked[lane]
		var detail: String="封锁 %.1f"%lock if lock>0 else "%s  %d / %d"%[LANE_NAMES[lane],lane_count(lane),cells]
		label(detail,x+31,v,23,RED if lock>0 else CREAM,132,3)

func ellipse_points(center:Vector2,rx:float,ry:float) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for n in range(21):
		var a:=TAU*n/20.0
		points.append(center+Vector2(rx*cos(a),ry*sin(a)))
	return points

func foothold(p:Vector2,edge:Color,empty:bool,highlight:bool):
	var radius:=39.0 if empty else 44.0
	var center:=p+Vector2(0,5 if empty else 18)
	var depth:=17.0 if empty else 12.0
	var rim:=ellipse_points(center,radius,depth)
	draw_polyline(ellipse_points(center+Vector2(0,4),radius,depth),Color("070e22d9"),5,true)
	draw_colored_polygon(rim,Color("0b1935ba") if empty else Color(edge.darkened(.68),.86))
	draw_polyline(rim,edge,3 if highlight else 2,true)
	for side in [-1,1]:
		gem(center+Vector2(side*radius,0),5 if highlight else 3.5,edge)
	if empty:
		var glyph:=TEAL if highlight else Color("9ebde1a9")
		draw_line(center-Vector2(10,0),center+Vector2(10,0),glyph,3.2,true)
		draw_line(center-Vector2(0,10),center+Vector2(0,10),glyph,3.2,true)

func battlement():
	var y:=board_y
	draw_texture_rect(gallery.sheet("rampart"),Rect2(0,y-8,720,wall_height+8),false)
	if folded:
		draw_rect(Rect2(0,y+4,720,wall_height-4),Color("07122c58"))
		draw_small_wall()
		return
	var target:=slot_at(pointer) if dragging else -1
	var danger:int=game.cast_lane
	for lane in range(3):
		var x:=lane_x(lane)
		var width:=200.0
		var glow_color:=RED if lane==danger else Color("ffd998")
		draw_line(Vector2(x-width*.5,y+5),Vector2(x+width*.5,y+5),INK,7,true)
		draw_line(Vector2(x-width*.5,y+5),Vector2(x+width*.5,y+5),glow_color,2.5,true)
		gem(Vector2(x,y+5),8,glow_color)
		if lane>0:
			var cut:=x-111
			draw_line(Vector2(cut,y+18),Vector2(cut,h-COMMAND_HEIGHT-7),Color("8db3e060"),2,true)
			gem(Vector2(cut,y+18),5,GOLD)
			gem(Vector2(cut,h-COMMAND_HEIGHT-7),5,GOLD)
	for i in range(game.board.size()):
		var p:=rowpos(i)
		var u=game.board[i]
		var moving:=drag==i and dragging
		var active:=selected==i or target==i
		var matchable:bool=game.pair(selected,i)
		var lit:=active or matchable
		if lit:
			var color:=TEAL if matchable else GOLD
			panel(tile(i).grow(-2),Color(color,.13+.04*sin(7*t)),color,18,3)
			glow(p,59,Color(color,.32))
		if u==null or moving:
			foothold(p,TEAL if selected>=0 else Color("537499c4"),true,selected>=0)
			continue
		var grade:=Color(C.RANK_COLOR[u.star])
		var ink:=Color(C.GUARDS[u.kind].color)
		foothold(p,GOLD if active else (TEAL if matchable else grade),false,lit)
		var lift:float=(u.kick*35 if u.kick>0 else 0)+sin(t*3+i)*1.6
		var height:=minf(pitch+1,71+2*u.star)
		glow(p,50,Color(ink,.43))
		if u.star>=3:
			for side in [-1,1]:
				mark(p+Vector2(side*35,4+6*sin(t*3+i+side)),5+u.star,grade)
		sprite("elite" if u.star>=3 else "guard",u.kind,p-Vector2(0,4+lift),height)
		var badge:=p+Vector2(-37,-pitch*.22)
		gem(badge,16,INK)
		gem(badge,13.5,grade)
		label(str(u.star),badge.x,badge.y,18,INK,22)
		for n in range(game.marks[u.kind]):
			gem(p+Vector2(38,9-11*n),5,TEAL)
		if matchable:
			label("合成",p.x,p.y+20,21,TEAL,86,5)
		else:
			for j in range(u.star):
				var spot:=p+Vector2((j-(u.star-1)*.5)*13,pitch*.28)
				mark(spot,8,INK)
				mark(spot,6,GOLD)
	for lane in range(3):
		if game.blocked[lane]>0:
			var x:=lane_x(lane)
			draw_rect(Rect2(x-108,y+12,216,wall_height-14),Color("620d2773"))
			label("封锁 %.1f"%game.blocked[lane],x,y+wall_height*.5,26,RED,182,6)

func next_column() -> int:
	var best:=-1
	for col in range(Game.Rampart.WIDTH):
		if game.ramp.can_add(col) and (best==-1 or game.ramp.heights[col]<game.ramp.heights[best]):
			best=col
	return best

func rampart_menu(cy:float):
	var y:=cy-519
	panel(Rect2(24,y,672,1038),NIGHT,GOLD,30,3)
	label("阵 地 扩 建",360,y+63,42,GOLD)
	var used:int=game.board.size()-game.board.count(null)
	label("出战 %d / %d    ·    最多 %d 人    ·    本局有效"%[used,game.board.size(),Game.Rampart.LIMIT],360,y+129,25,BLUE,588)
	icon(1,271,y+197,53)
	label("晶石   %d"%game.mana,391,y+196,29,TEAL,240)
	for lane in range(3):
		var cx:=152+208*lane
		var cap:int=game.ramp.heights[lane*2]+game.ramp.heights[lane*2+1]
		var high:=build_col>=0 and (build_col>>1)==lane
		label("%s  %d / %d"%[LANE_NAMES[lane],lane_count(lane),cap],cx,y+267,25,GOLD if high else CREAM,185)
		if lane>0:
			draw_line(Vector2(cx-104,y+264),Vector2(cx-104,y+730),Color("5c79a499"),2)
	for col in range(6):
		var x:=152+208*(col>>1)+(-49 if col%2==0 else 49)
		for row in range(4):
			var p:=Vector2(x,y+351+row*110)
			var r:=Rect2(p-Vector2(45,50),Vector2(90,100))
			var slot:int=game.ramp.cells.find(Vector2i(col,row))
			if slot>=0:
				var u=game.board[slot]
				panel(r,Color("142946"),EDGE,14)
				if u!=null:
					sprite("elite" if u.star>=3 else "guard",u.kind,p-Vector2(0,9),75)
					label("%d 星"%u.star,x,p.y+32,18,Color(C.RANK_COLOR[u.star]),86)
				else:
					label("空位",x,p.y,21,BLUE,81)
			elif row==game.ramp.heights[col]:
				var picked:=build_col==col
				button("grow_col"+str(col),r,"+" if not picked else "+1","gold" if picked else "mint",31)
			else:
				panel(r,Color("0b1932"),Color("2b405e"),14)
				draw_arc(p+Vector2(0,-3),10,PI,TAU,12,EDGE,4,true)
				panel(Rect2(p-Vector2(15,4),Vector2(30,22)),EDGE,Color.TRANSPARENT,5)
	var at_limit:=build_col<0
	var cost:int=game.ramp.price()
	var affordable:bool=game.mana>=cost
	var info:="所有列都已建满" if at_limit else "%s  %s列    ·    第 %d 排新增 1 个空位"%[LANE_NAMES[build_col>>1],"左" if build_col%2==0 else "右",game.ramp.heights[build_col]+1]
	label(info,360,y+791,27,GOLD,599)
	var detail:="点 + 选列    ·    前排射程更远    ·    战斗已暂停"
	if at_limit:
		detail="拖动同种同星守卫合成，或回收腾出空位"
	elif not affordable:
		detail="还差 %d 晶石，击退敌军或回收守卫可获得晶石"%(cost-game.mana)
	label(detail,360,y+851,23,BLUE if affordable or at_limit else RED,597)
	if at_limit:
		button("back",Rect2(86,y+901,548,91),"返回战斗","blue",29)
	else:
		button("back",Rect2(67,y+901,209,91),"取消","dark",28)
		button("build_cell",Rect2(294,y+901,355,91),"扩建    %d"%cost,"gold" if affordable else "off",28,1)
