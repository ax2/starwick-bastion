extends RefCounted

# Indices 0 to 8 match the guards. The final entry belongs to the keep.
const KEEP=9
const COST=[0,1,3,6]
const DATA=[
	["连矢","每四击追加一箭，威力为原攻击的 %d%%",[0,30,50,70]],
	["焦土","持续灼烧伤害 +%d%%",[0,15,30,45]],
	["霜痕","冰箭减速持续时间 +%.2f 秒",[0.0,.25,.50,.75]],
	["引雷","弹射伤害 +%d%%",[0,10,20,30]],
	["裂甲","破甲持续时间 +%.1f 秒",[0.0,.4,.8,1.2]],
	["萃毒","持续毒伤与毒爆中的毒素伤害 +%d%%",[0,15,30,45]],
	["破阵","长枪穿透的追加伤害 +%d%%",[0,10,20,30]],
	["和弦","邻格队友的冷却额外减少 %.2f 秒",[0.0,.02,.04,.06]],
	["长夜","标记持续时间 +%.1f 秒",[0.0,.4,.8,1.2]],
	["星泉","从第二波起，每波多获得 %d 晶石",[0,1,2,3]]
]

static func blank() -> Array:
	var result: Array=[]
	result.resize(DATA.size())
	result.fill(0)
	return result

static func expense(ranks: Array) -> int:
	var total:=0
	for value in ranks:
		total+=COST[value]
	return total

static func valid(ranks: Variant,available: int) -> bool:
	if not ranks is Array or ranks.size()!=DATA.size():
		return false
	for n in ranks:
		if not n is int or n<0 or n>=COST.size():
			return false
	return expense(ranks)<=available

static func change(ranks: Array,id: int,up: bool,total: int) -> bool:
	if id<0 or id>=DATA.size() or not valid(ranks,total):
		return false
	var next: int=ranks[id]+(1 if up else -1)
	if next<0 or next>=COST.size() or expense(ranks)+COST[next]-COST[ranks[id]]>total:
		return false
	ranks[id]=next
	return true

static func bonus(ranks: Array,id: int) -> float:
	return DATA[id][2][ranks[id]]

static func description(id: int,rank: int) -> String:
	return DATA[id][1]%DATA[id][2][rank] if rank else "尚未点亮"
