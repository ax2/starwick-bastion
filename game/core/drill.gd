extends RefCounted

# Only the current session owns these settings and comparison results.
const START_MANA:=700
const NAMES:=["星桥潮涌","冰峡疾袭","魔龙吐息","沙隙伏兵"]
const GOALS:=["守住三路，结束时城防全满","拦截突袭，不让敌人通过","击退魔龙，打断两次施法","趁沙隙开启，在紫色路线合成一次"]
const SYMBOLS:=[0,2,8,11]
const PRESSURE:=["轻松","标准","强敌","极限"]
const MULTIPLIER:=[[.5,1.0,3.0,6.5],[.5,1.0,2.3,4.7],[.5,1.0,2.0,3.0],[.5,1.0,3.0,6.0]]
const FORCE:=[2.65,2.45,3.35,2.25]
const WAVES:=[
	[0,0,1,1,0,2,0,0,0,0,1,0,3,0,0,4,1,2,0,0,1,0,1,0,3,3,0,1,0,2],
	[2,1,2,5,1,2,1,2,1,1,4,5,2,1,2,2,5,1,1,2,2,5,1,2],
	[8,1,3,0,3,1,2,1,0,3,4,1],
	[11,0,10,12,11,2,10,12,11,0,11,2,12,10,2,11,10,3]
]
const SPACING:=[1.30,1.08,1.76,1.48]
const ROWS:=[[0,3,1,0,4,2],[5,1,4,2,3,5],[1,4,2,3,0,5],[3,2,0,5,1,4]]
var heights:=[4,4,4,4,4,4]
var past:Array=[]
var scene:=0
var pressure:=1
var records:={}
var previous:={}
var latest:={}

func stage(next:Array):
	if next==heights or next.size()!=6 or next.any(func(v):return not v is int or v<1 or v>4):
		return
	past.append(heights)
	if past.size()>32:
		past.pop_front()
	heights=next.duplicate()

func adjust(key:String):
	if key=="undo_ranks":
		if not past.is_empty():
			heights=past.pop_back()
		return
	var next:=heights.duplicate()
	var i:=int(key.right(1))
	if key.begins_with("ranks") and i in [1,2,3,4]:
		next.fill(i)
	elif key.begins_with("deeper") and i<6:
		next[i]=mini(4,heights[i]+1)
	elif key.begins_with("shorter") and i<6:
		next[i]=maxi(1,heights[i]-1)
	elif key.begins_with("course") and i<NAMES.size():
		scene=i
	elif key.begins_with("pressure") and i<PRESSURE.size():
		pressure=i
	stage(next)

func count(values:Array=heights) -> int:
	var total:=0
	for n in values:
		total+=n
	return total

static func member(roster:Array,col:int,row:int) -> int:
	return roster[ROWS[row][col]]

func place(g):
	var mask:=0
	for col in range(6):
		if heights[col]==1:
			mask|=1<<col
	g.ramp=g.Rampart.new(mask)
	for col in range(6):
		while g.ramp.heights[col]<heights[col]:
			if not g.ramp.add(col):
				break
	g.board.resize(g.ramp.cells.size())
	for i in range(g.board.size()):
		var p:Vector2i=g.ramp.cells[i]
		g.board[i]=g.new_unit(member(g.lineup,p.x,p.y))
	g.kind=g.Trials.Kind.DRILL
	g.total=1
	g.mana=START_MANA
	g.drill_pressure=pressure
	g.cast_limit=4.0

static func wave(g):
	g.queue=WAVES[g.region].duplicate()
	g.rate=FORCE[g.region]*MULTIPLIER[g.region][g.drill_pressure]

static func goal(g) -> bool:
	if g.state!="won":
		return false
	match g.region:
		0: return g.gate==g.max_gate
		1: return g.leaks==0
		2: return g.interrupted>=2
		3: return g.ambush.sealed>=1
	return false

func finish(g,party:int):
	if g.kind!=g.Trials.Kind.DRILL or g.reward_claimed or g.state not in ["won","lost"]:
		return
	g.reward_claimed=true
	var id:int=g.region*PRESSURE.size()+g.drill_pressure
	previous=records.get(id,{})
	latest={"count":count(),"party":party+1,"won":g.state=="won","met":goal(g),
		"gate":g.gate,"max_gate":g.max_gate,"seconds":g.elapsed,"kills":g.kills,
		"merges":g.merges,"stops":g.interrupted,"seals":g.ambush.sealed,"leaks":g.leaks}
	records[id]=latest
