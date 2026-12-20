extends RefCounted
# A saved formation contains only the six column heights. No occupants,
# wallet, stage, or training state cross between sessions.
const Plan=preload("res://core/construction.gd")
const Wall=Plan.Wall
const SLOTS:=3
const FIRST:=[1,1,1,1,1,1]
const MAX_ID:=1<<(2*Wall.WIDTH)
var selected:=0
var source:=""
var original:=[]
var mirror:=false
var confirm:=""
var message:=""
var failure:=false

static func pack_shape(shape:Array) -> int:
	if not Plan.allowed(shape,FIRST):
		return 0
	var code:=0
	for col in range(Wall.WIDTH):
		code|=(shape[col]-1)<<(col*2)
	return code+1

static func unpack_shape(code:int) -> Array:
	if code<=0 or code>MAX_ID:
		return []
	var result:=[]
	for col in range(Wall.WIDTH):
		result.append(1+(((code-1)>>(2*col))&3))
	return result

# A bad optional preference should never cost the player campaign progress.
static func read_ids(raw:Variant) -> Array:
	var result:=[0,0,0]
	if raw is Array and raw.size()==SLOTS:
		for i in range(SLOTS):
			var x=raw[i]
			if (x is int or x is float) and x>=0 and x<=MAX_ID and floorf(x)==x:
				result[i]=int(x)
	return result

static func protect(shape:Array,minimum:Array) -> Array:
	var result:=shape.duplicate()
	for col in range(result.size()):
		result[col]=maxi(result[col],minimum[col])
	return result

# Reserve all occupied positions, then minimize the squared difference from
# the target. Each +1 step is most valuable in the column furthest behind.
# On ties keep existing cells, then prefer the least crowded route.
static func affordable(target:Array,plan:Plan,current:Array,mana:int) -> Array:
	var next:=plan.minimum.duplicate()
	var limit:=plan.investment+mana
	var count:=Plan.capacity(next)
	while count<Wall.LIMIT and Wall.invested(count+1-Wall.BASE)<=limit:
		var best:=-1
		var score:=-1
		for col in range(Wall.WIDTH):
			var gap:int=target[col]-next[col]
			if gap<=0:
				continue
			var keep:=int(current[col]>next[col])
			var route:int=next[col]+next[col^1]
			var value:int=1000*gap+100*keep-10*route+target[col]
			if value>score:
				best=col
				score=value
		if best<0:
			break
		next[best]+=1
		count+=1
	return next

func begin(menu:String,shape:Array):
	source=menu
	original=shape.duplicate()
	select_slot(selected)

func select_slot(id:int):
	if id<0 or id>=SLOTS:
		return
	selected=id
	mirror=false
	confirm=""
	failure=false
	message=""

func choice(profile) -> Array:
	var target:=unpack_shape(profile.p.wall_plans[selected])
	if mirror:
		target.reverse()
	return target

func store_slot(profile,erase:bool) -> bool:
	var id:=0 if erase else pack_shape(original)
	if id==0 and not erase:
		return false
	var ids:Array=profile.p.wall_plans.duplicate()
	ids[selected]=id
	confirm=""
	failure=not profile.update({"wall_plans":ids})
	if failure:
		message="保存失败，原有阵型已保留"
		return false
	mirror=false
	message="已清空方案 %d"%(selected+1) if erase else "已将当前阵型存入方案 %d"%(selected+1)
	return true
