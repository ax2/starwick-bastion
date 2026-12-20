extends "res://core/construction.gd"

func handle(key:String,g):
	if key.begins_with("raise_wall"):
		resize_column(int(key.right(1)),1)
	elif key.begins_with("trim_wall"):
		resize_column(int(key.right(1)),-1)
	elif key=="fit_budget":
		stage(balanced(g.mana))
	elif key=="return_all":
		stage(trim_extensions())
	elif key=="compact_wall":
		stage(minimum)
	elif key=="reset_wall":
		stage(g.ramp.heights)
	elif key=="undo_wall":
		undo()

func cell(v,col:int,row:int,x:float,y:float,values:Array):
	var b=v.game
	var slot:int=b.ramp.cells.find(Vector2i(col,row))
	var r:=Rect2(x-46,y-40,92,80)
	if slot<0 and row>=values[col]:
		v.draw_line(Vector2(x-17,y),Vector2(x+17,y),Color("324868"),3)
		return
	if slot>=0 and b.board[slot]!=null:
		var guard=b.board[slot]
		v.panel(r,Color("162b48"),v.EDGE,15)
		v.sprite("elite" if guard.star>=3 else "guard",guard.kind,Vector2(x,y-4),69)
		v.label("%d 星"%guard.star,x,y+25,18,v.CREAM,83,4)
		return
	var caption:="空位"
	var edge:Color=v.BLUE
	if slot<0:
		caption="新增"
		edge=v.TEAL
	elif row>=values[col]:
		caption="移出"
		edge=v.RED
	v.panel(r,Color(edge,.13),Color(edge,.54),15)
	v.label(caption,x,y,22,edge,83)

func paint(v,cy:float):
	var b=v.game
	var y:=cy-565
	var drawing:bool=v.stroke.active()
	var values:Array=v.stroke.draft if drawing else proposal
	var size:=capacity(values)
	var payment:=quote(values)
	var after:int=b.mana-payment
	var changed:bool=values!=b.ramp.heights
	var ready:bool=changed and after>=0
	var remaining:=balanced(b.mana)
	v.panel(Rect2(23,y,674,1130),v.NIGHT,v.GOLD,32,3)
	v.label("多列调整",151,y+58,38,v.GOLD,189)
	v.button("plans",Rect2(286,y+25,163,72),"阵型册","mint",24)
	v.button("undo_wall",Rect2(460,y+25,186,72),"撤销一步","off" if past.is_empty() else "blue",24)
	v.label("阵位  %d  →  %d"%[b.board.size(),size],200,y+133,27,v.CREAM,266)
	v.icon(1,381,y+133,48)
	var wallet:="%d  →  %d"%[b.mana,after] if after>=0 else "还差 %d 晶石"%(-after)
	v.label(wallet,529,y+133,28,v.TEAL if after>=0 else v.RED,235)
	for lane in range(3):
		var n:int=values[2*lane]+values[2*lane+1]
		var high:bool=n!=b.ramp.heights[lane*2]+b.ramp.heights[lane*2+1]
		v.label("%s  %d / %d"%[v.LANE_NAMES[lane],v.lane_count(lane),n],152+208*lane,y+207,24,v.GOLD if high else v.CREAM,183)
		if lane>0:
			v.draw_line(Vector2(48+208*lane,y+196),Vector2(48+208*lane,y+757),Color("395071"),2)
	for col in range(Wall.WIDTH):
		var x:=152+208*(col>>1)+(-49 if col%2==0 else 49)
		var up:bool=values[col]<Wall.HEIGHT
		var down:bool=values[col]>minimum[col]
		v.button("raise_wall"+str(col),Rect2(x-46,y+244,92,78),"+" if up else "已满","mint" if up else "off",32 if up else 20)
		for row in range(Wall.HEIGHT):
			cell(v,col,row,x,y+375+86*row,values)
		var reason:="首排" if minimum[col]==1 else "驻守"
		v.button("trim_wall"+str(col),Rect2(x-46,y+685,92,78),"−" if down else reason,"blue" if down else "off",32 if down else 20)
	var grid:=Rect2(48,y+332,624,344)
	v.interactive("stroke_wall",grid)
	if drawing:
		v.stroke.paint(v,grid,false)
	v.button("fit_budget",Rect2(48,y+789,175,78),"按余额扩建","blue" if remaining!=proposal else "off",23)
	v.button("return_all",Rect2(230,y+789,151,78),"收至两排","blue" if trim_extensions()!=proposal else "off",23)
	v.button("compact_wall",Rect2(388,y+789,155,78),"最少阵位","mint" if minimum!=proposal else "off",23)
	v.button("reset_wall",Rect2(550,y+789,122,78),"复原","dark" if changed else "off",24)
	var add:=0
	var drop:=0
	for col in range(Wall.WIDTH):
		var delta:int=values[col]-b.ramp.heights[col]
		add+=maxi(0,delta)
		drop+=maxi(0,-delta)
	var info:="划过格子选排数，也可用 + 或 − 逐列调整"
	var hint:="战斗已暂停    ·    每列 1 至 4 排，前 12 位免费"
	var text:="确认调整"
	if changed:
		var cost:="免费移位" if add==drop else "免费调整"
		if payment!=0:
			cost=("花费" if payment>0 else "退回")+" %d 晶石"%absi(payment)
		info="新增 %d 位    ·    移出 %d 位    ·    %s"%[add,drop,cost]
		hint="前 12 位免费，首排和已驻守位置保留"
		if payment==0 and add==drop:
			hint="相同数量的空位可免费移到其他列"
		if after<0:
			hint="晶石不足，可以减少新增位置或收回空位"
		text="确认调整" if payment==0 else (("确认花费" if payment>0 else "确认退回")+"  %d"%absi(payment))
	if drawing:
		hint=v.stroke.hint()
	v.label(info,360,y+909,26,v.GOLD,604)
	v.label(hint,360,y+968,22,v.BLUE if after>=0 else v.RED,597)
	v.button("back",Rect2(53,y+1012,155,87),"单列调整","dark",24)
	v.button("cancel_plan",Rect2(215,y+1012,130,87),"取消","blue",26)
	v.button("apply_plan",Rect2(354,y+1012,312,87),text,"gold" if ready else "off",27,1 if changed and payment!=0 else -1)
