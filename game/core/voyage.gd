extends RefCounted

const C = preload("res://core/catalog.gd")
const MAX_DEPTH = 20
const SECTORS = ["云岸星桥","霜月冰峡","熔谷龙巢"]
# Name, benefit, challenge for the next two waves, reinforcements.
const ISLES = [
	["翡翠泉","城防上限 +2，修复 5 点","每波增援 3 只疾狼",[1,1,1]],
	["星银矿","立即补给 36 晶石","每波增援 2 名铁卫",[3,3]],
	["月轮塔","能量补满，击杀蓄能 +35%","每波增援 2 名骨医",[4,4]],
	["熔心炉","本局守卫攻击伤害 +16%","敌军生命提高 25%",[]],
	["风暴哨","本局守卫攻速 +18%","敌军速度提高 20%",[]],
	["宝藏湾","击破本区首领额外 +100 金币","每波增援铁卫、夜翼、骨医和冰像",[3,2,4,5]]
]
const LAYOUT = [0,2,4,1,3,4,2,3,4]

static func highest(p: Dictionary) -> int:
	return mini(MAX_DEPTH,1+p.voyage_clear)

static func scale(depth: int) -> float:
	var n := depth-1
	return 1.0+.08*n+.007*n*n

static func assign(b,depth: int):
	b.total = LAYOUT.size()
	b.depth = clampi(depth,1,MAX_DEPTH)
	b.mana += 14

static func active(b) -> int:
	if b.wave%3==1 or b.routes.is_empty():
		return -1
	return b.routes.back()

static func tune(b):
	var n: int = b.wave-1
	b.region = int(n/3.0)
	var area = C.REGIONS[b.region]
	b.queue = C.WAVES[LAYOUT[n]].duplicate()
	for i in range(b.queue.size()):
		b.queue[i] = area.boss if C.boss(b.queue[i]) else area.order[b.queue[i]]
	if b.region>0:
		b.queue.append_array(area.group)
	b.rate = (1.15+.32*n+.019*n*n)*scale(b.depth)
	b.cast_limit = maxf(2.4,4.0-.12*n-.035*(b.depth-1))
	var stop := active(b)
	if stop>=0:
		b.queue.append_array(ISLES[stop][3])
		if stop==3:
			b.rate *= 1.25

static func offer(b):
	b.choices.clear()
	for base in [0,3]:
		var pool := []
		for id in range(base,base+3):
			if id not in b.routes:
				pool.append(id)
		b.choices.append(pool[b.tactics.rng.randi_range(0,pool.size()-1)])
	b.state = "route"

static func visit(b,index: int) -> bool:
	if b.state!="route" or index<0 or index>=b.choices.size():
		return false
	var id: int = b.choices[index]
	if id in b.routes:
		return false
	b.routes.append(id)
	b.choices.clear()
	match id:
		0:
			b.max_gate += 2
			b.gate = mini(b.max_gate,b.gate+5)
		1: b.mana += 36
		2:
			b.tactics.add_energy(100)
			b.energy_mod *= 1.35
		3: b.power_mod *= 1.16
		4: b.speed_mod *= 1.18
	b.state="live"
	b.advance_wave()
	return true

static func receipt(p: Dictionary,b) -> Dictionary:
	var victory: bool = b.state=="won"
	var first: bool = victory and b.depth>p.voyage_clear
	var waves: int = b.total if victory else maxi(0,b.wave-1)
	var bosses := int(waves/3.0)
	var prize := bosses*30
	var island: int = b.routes.find(5)
	if island>=0 and island<bosses:
		prize += 100
	for id in b.routes:
		p.charted |= 1<<id
	p.voyage_waves = maxi(p.voyage_waves,waves)
	var summary := "第 %d 阶    ·    已守住 %d / 9 波"%[b.depth,waves]
	if victory:
		p.voyage_clear = maxi(p.voyage_clear,b.depth)
		p.voyage_wins += 1
		prize += 55+25*b.depth
		if first and b.depth<MAX_DEPTH:
			summary = "远征凯旋    ·    已解锁第 %d 阶"%(b.depth+1)
		else:
			summary = "第 %d 阶凯旋    ·    累计获胜 %d 次"%[b.depth,p.voyage_wins]
	return {"summary":summary,"first":first,"bonus":prize}
