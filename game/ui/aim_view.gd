extends "res://ui/ambush_view.gd"

# Only attempt a preview during an intentional placement gesture. The model
# reasons about track progress, so stepped lanes can have different lengths.
func placement_sight() -> Dictionary:
	if game==null or not game.can_play():
		return {}
	if folded:
		return merge_tray.preview(self) if merge_tray.lane>=0 else {}
	if deploying:
		var order:=summon_target(pointer)
		if not order.allowed:
			return {}
		var rank:int=game.ramp.heights[order.column] if order.column>=0 else game.ramp.row(order.slot)
		return game.sight(order.lane,rank,game.bag[0],game.next_star())
	var src:=drag if dragging else selected
	if src<0 or src>=game.board.size() or game.board[src]==null:
		return {}
	var dst:=slot_at(pointer,true) if dragging else src
	if dst<0:
		return {}
	var guard=game.board[src]
	var merge:bool=game.pair(src,dst)
	return game.sight(game.ramp.lane(dst),game.ramp.row(dst),guard.kind,guard.star+int(merge),merge)

func sight_summary(s:Dictionary) -> String:
	var name:String=C.GUARDS[s.kind].name
	if s.merging:
		return "%s  %d 星    ·    %s冲击 %d 名敌人"%[name,s.star,LANE_NAMES[s.lane],s.hits]
	if s.lock>0:
		return "%s封锁中    ·    %.1f 秒后可进攻"%[LANE_NAMES[s.lane],s.lock]
	if s.target.is_empty():
		return ""
	var id:int=s.target.kind
	var rate:float=C.GUARDS[s.kind].vs[id]
	return "%s  %d 星    ·    瞄准%s    兵种 ×%.2f"%[name,s.star,C.FOES[id].name,rate]

# Find a clear place near the boundary without hiding a foe or a health bar.
# If a crowded lane has no room, leave the range line visible by itself.
func sight_label_y(lane:int,boundary:float) -> float:
	var low:=128.0
	if game.cast_lane>=0 or game.ambush.active():
		low=219.0
	var high:=lane_y(lane)-33
	var up:=boundary-28
	var down:=boundary+28
	var zones:=[]
	for foe in game.foes:
		if foe.lane!=lane or foe.hp<=0:
			continue
		var center:=track(lane,foe.p).y
		var span:=115 if C.boss(foe.kind) else 86
		zones.append(Vector2(center-span,center+span-9))
	zones.sort()
	for i in range(zones.size()):
		var above:Vector2=zones[-1-i]
		var below:Vector2=zones[i]
		if up>above.x and up<above.y:
			up=above.x
		if down>below.x and down<below.y:
			down=below.y
	if down>high or down-boundary>186:
		down=-1
	if up>=low and boundary-up<=186 and (down<0 or boundary-up<=down-boundary):
		return up
	return down if down>=low else -1.0

func aim_band(lane:int,first:float,main:bool,caption:String,tint:Color):
	var p:=track(lane,first)
	var end:=lane_y(lane)-5
	var half:=104.0 if main else 100.0
	# A fine transverse line marks the exact edge of direct-fire range.
	var west:=p-Vector2(half,0)
	var east:=p+Vector2(half,0)
	var base_l:=Vector2(west.x,end)
	var base_r:=Vector2(east.x,end)
	var top:=Color(tint,.22 if main else .115)
	var bottom:=Color(tint,.09 if main else .03)
	draw_polygon(PackedVector2Array([west,east,base_r,base_l]),PackedColorArray([top,top,bottom,bottom]))
	draw_line(west,east,Color(INK,.9),7,true)
	if main:
		draw_line(west,east,tint,3,true)
	else:
		draw_dashed_line(west,east,tint,2.5,13,true)
	for side in [-1,1]:
		var edge:=p+Vector2(half*side,0)
		draw_line(edge,Vector2(edge.x,end),Color(tint,.62 if main else .35),2,true)
		gem(edge,9,INK)
		gem(edge,6,tint)
		if main and theme_fx and quality>0:
			var ray:=Vector2(edge.x,lerpf(end,p.y,fposmod(t*.75,1.0)))
			glow(ray,25,Color(tint,.75))
			gem(ray,5,tint)
	if merge_tray.lane>=0:
		# The tray already shows the hit count away from damage numbers.
		return
	var y:=sight_label_y(lane,p.y)
	if y<0:
		return
	panel(Rect2(p.x-84,y-19,168,38),Color("0a1833ee"),tint,15,2)
	label(caption,p.x,y,21,tint,153)

func aim_ground(s:Dictionary):
	if s.is_empty():
		return
	if s.merging:
		var color:=VIOLET if game.ambush.warns(s.lane) else GOLD
		aim_band(s.lane,0,true,"冲击  %d 人"%s.hits,color)
		for f in game.foes:
			if f.lane==s.lane and f.hp>0:
				var center:=track(f.lane,f.p)+Vector2(0,28)
				glyph(RING,center,Vector2(77,31) if C.boss(f.kind) else Vector2(56,20),color)
		return
	for lane in range(3):
		var main:bool=lane==s.lane
		if s.lock>0 and not main:
			continue
		var reach:=Game.range_start(s.row,s.kind,absi(s.lane-lane))
		var caption:="支援  %d%%"%roundi(100*s.support)
		var ink:=BLUE
		if main:
			caption="前排  ·  本路" if s.row==0 else "第 %d 排  ·  本路"%(s.row+1)
			ink=TEAL
		if s.lock>0:
			ink=RED
			caption="封锁中"
		aim_band(lane,reach,main,caption,ink)

func aim_cursor(s:Dictionary):
	if s.is_empty() or s.target.is_empty() or s.target.id==game.focus_id:
		return
	var foe=s.target
	var loc:=track(foe.lane,foe.p)
	var radius:float=(80 if C.boss(foe.kind) else 56)+sin(t*5)*3
	var ink:=TEAL if s.lane==foe.lane else BLUE
	# Compact corner sights keep enemy art, health and status icons legible.
	for i in range(4):
		var direction:=Vector2.RIGHT.rotated(TAU*(i+.5)/4.0)
		var tip:=loc+direction*radius
		var points:=PackedVector2Array([tip-direction.rotated(.78)*19,tip,tip-direction.rotated(-.78)*19])
		draw_polyline(points,INK,8,true)
		draw_polyline(points,ink,4,true)
