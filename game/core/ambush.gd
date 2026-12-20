extends RefCounted
# One opening per qualifying non-boss wave. This clock runs on 30 Hz battle
# steps only. It never advances the wave's RNG or changes the normal queue.
const ENTRY:=415.0
const DELAY:=55
const WINDOW:=135
const REWARD:=12
const CLASSIC_HP:=[1.30,1.53,1.80]
const GROUPS:=[
	[10,11],
	[12,10,11],
	[10,11,12,10]
]
var sealed:=0
var opened:=0
var classic:=false
var lane:=-1
var ticks:=0
var group:=-1

func setup(g):
	lane=-1
	ticks=0
	group=-1
	if classic or g.boss_wave():
		return
	if g.kind in [g.Trials.Kind.STORY,g.Trials.Kind.DRILL] and g.mission>=17:
		if g.mission==17 and g.wave==1:
			return
		group=g.mission-17
	elif g.kind==g.Trials.Kind.ENDLESS and g.region==3:
		group=mini(2,1+int((g.wave-16)/20.0))
	if group>=0:
		lane=(g.wave+group+3)%3
		ticks=DELAY+WINDOW

func active() -> bool:
	return lane>=0 and ticks>0 and ticks<=WINDOW

func warns(route:int) -> bool:
	return active() and lane==route

func seconds() -> float:
	return ceilf(ticks/3.0)/10.0 if active() else 0.0

func tick(g):
	if ticks<=0:
		return
	ticks-=1
	if ticks==WINDOW:
		g.emit({"type":"rift","lane":lane})
	if ticks==0:
		var enemies:Array=GROUPS[group]
		for i in range(enemies.size()):
			g.spawn(enemies[i],lane,ENTRY-74.0*i)
		opened+=1
		g.emit({"type":"raid","lane":lane,"amount":enemies.size()})
		lane=-1

func seal(g,route:int):
	if not active() or route!=lane:
		return
	sealed+=1
	g.mana+=REWARD
	g.emit({"type":"sealed","lane":route})
	lane=-1
	ticks=0

func snapshot() -> Array:
	return [sealed,opened,int(classic)]

func restore(g,values:Array):
	sealed=values[0]
	opened=values[1]
	classic=values[2]==1
	# In-progress pre-update runs retain their original tuning when reopened.
	if classic and g.kind==g.Trials.Kind.STORY and g.mission>=17:
		g.contract=g.contract.duplicate()
		g.contract[2]=CLASSIC_HP[g.mission-17]
