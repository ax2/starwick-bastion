extends RefCounted

const C = preload("res://core/catalog.gd")
const Stars = preload("res://core/constellations.gd")
const Marks=preload("res://core/engravings.gd")
const Deployment=preload("res://core/deployment.gd")
const PARTIES = ["lineup","lineup_b","lineup_c"]
const DEFAULTS = [C.DEFAULT_LINEUP,[4,2,0,3,6,8],[5,1,7,2,4,8]]
const GROUPS = ["leaders","units","research","gear"]
const SIZES = [3,C.HERO_SOURCE,3,6]
const LIMITS = [30,20,8,5]
const RESEARCH = [
	["城墙加固","城防上限 +1",4],
	["星矿储备","开局晶石 +3",1],
	["星炬引擎","初始英雄能量 +5",2]
]
const GEAR = [
	["赤金剑","全体伤害 +4%",5],
	["星穹盾","城防上限 +1",4],
	["裂空靴","攻速 +3%",8],
	["寒月石","冰霜持续时间 +12%",9],
	["雷鸣核","合成冲击 +15%",11],
	["旧王典","击杀能量 +20%",6]
]
const TALENTS = [
	["锋刃","前排守卫伤害 +18%",5],
	["回响","每次合成额外获得 6 能量",3],
	["庇护","每过两波恢复 1 城防",14]
]

static func blank() -> Dictionary:
	# Allocate anew so validating a rejected edit never mutates an active save.
	var layouts:=[]
	for _team in PARTIES:
		layouts.append_array(Deployment.DEFAULT)
	return {"leaders":[1,1,1],"units":[1,1,1,1,1,1,1,1,1],"party":0,"marks":Marks.blank(),
		"deployments":layouts,"compact_start":[0,0,0],
		"lineup":DEFAULTS[0].duplicate(),"lineup_b":DEFAULTS[1].duplicate(),"lineup_c":DEFAULTS[2].duplicate(),"research":[0,0,0],"gear":[1,0,0,0,0,0],"slots":[1,0],"talent":0,
		"constellations":[0,0,0,0,0,0,0,0,0]}

static func party(data: Dictionary) -> Array:
	return data[PARTIES[data.party]]

static func slot_limit(key: String) -> int:
	if key=="compact_start":
		return 1
	if key=="deployments":
		return Deployment.Wall.BASE-1
	if key in PARTIES:
		return C.GUARDS.size()-1
	if key=="constellations":
		return 2
	if key=="slots":
		return GEAR.size()
	var group := GROUPS.find(key)
	return LIMITS[group] if group>=0 else 3

static func cost(group: int, rank: int) -> int:
	match group:
		0: return 45+rank*14+rank*rank*2
		1: return 32+rank*11+rank*rank*2
		2: return 100+rank*85+rank*rank*7
		3: return 140+rank*230
	return 0

static func equipped(p: Dictionary, idx: int) -> int:
	return p.gear[idx] if idx+1 in p.slots else 0

static func train(save,group: int,id: int) -> String:
	if group<0 or group>=GROUPS.size() or id<0 or id>=SIZES[group]:
		return "无效选择"
	var key: String = GROUPS[group]
	var rank: int = save.p[key][id]
	if rank>=LIMITS[group]:
		return "已达到最高等级"
	var price := cost(group,rank)
	if price>save.p.gold:
		return "金币不足，参与战役可获得金币"
	var next: Dictionary = save.p.duplicate(true)
	next.gold -= price
	next[key][id] += 1
	if not save.commit(next):
		return "保存失败，已取消升级"
	return "已提升至 Lv.%d"%(rank+1)

static func equip(save,idx: int) -> String:
	if idx<0 or idx>=GEAR.size() or save.p.gear[idx]<1:
		return "请先解锁这件遗物"
	var slots: Array = save.p.slots.duplicate()
	var equipped_here := slots.find(idx+1)
	var empty := slots.find(0)
	if equipped_here>=0:
		slots[equipped_here] = 0
	elif empty>=0:
		slots[empty] = idx+1
	else:
		return "已装备两件，请先卸下一件"
	if not save.update({"slots":slots}):
		return "保存失败"
	return "已卸下" if equipped_here>=0 else "已装备"

static func prepare(b,p: Dictionary):
	b.tactics.level = p.leaders[b.tactics.hero]
	var start: int = b.tactics.hero*3
	b.sigils = p.constellations.slice(start,start+3)
	b.max_gate += p.research[0]+equipped(p,1)
	b.gate = b.max_gate
	b.mana += p.research[1]*3
	b.tactics.add_energy(p.research[2]*5.0)
	b.mastery = p.units.duplicate()
	b.marks=p.marks.duplicate()
	b.power_mod = 1+equipped(p,0)*.04
	b.speed_mod = 1+equipped(p,2)*.03
	b.cold_mod = 1+equipped(p,3)*.12
	b.pulse_mod = 1+equipped(p,4)*.15
	b.energy_mod = 1+equipped(p,5)*.2
	b.talent = p.talent if b.tactics.level>=3 else 0
