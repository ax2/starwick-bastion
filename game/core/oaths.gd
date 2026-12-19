extends RefCounted
const Map=preload("res://core/campaign.gd")
enum { PLATE=1, SEAL=2, LONELY=4, SCARCITY=8, ECLIPSE=16, RUIN=32 }
const RULES=[
	["铁甲","每组三名敌人的第二名获得双层甲壳","铜锤一击碎壳"],
	["暗锁","每波轮流封锁一列 6 秒","在该列合成可提前解封"],
	["断援","五星前，跨路支援伤害再减半","在三路均衡分配战力"],
	["贫矿","每次召唤额外消耗 3 晶石","收益不足时回收低星守卫"],
	["暮蚀","战斗中英雄能量获取减少 40%","携带满月露水补充初始能量"],
	["危城","每名突破城门的敌人多扣 1 城防","留意快速突进的敌人"]
]
const SCALE=[1.0,1.18,1.48,1.85]

static func tier(mask: int) -> int:
	var n:=0
	for i in range(RULES.size()):
		n+=int(mask & (1<<i)!=0)
	return n

static func valid(mask: int) -> bool:
	return mask>=0 and mask<(1<<RULES.size()) and tier(mask)<=3

static func labels(mask: int) -> String:
	var names:=PackedStringArray()
	for i in range(RULES.size()):
		if mask & (1<<i):
			names.append(RULES[i][0])
	return "  ·  ".join(names)

static func total(awards: Array) -> int:
	var count:=0
	for completed in awards:
		count+=tier(completed)
	return count

static func blank() -> Array:
	return Map.new_stars()

static func unlocked(p: Dictionary,idx: int) -> bool:
	return idx>=0 and idx<p.stars.size() and p.stars[idx]>0

static func setup_wave(b):
	if not b.oaths:
		return
	b.rate*=SCALE[tier(b.oaths)]
	if b.oaths & SEAL:
		b.blocked[(b.wave-1)%3]=6.0
	if b.oaths & ECLIPSE:
		b.tactics.charge=.60

static func record(p: Dictionary,b) -> Dictionary:
	var current:=tier(b.oaths)
	var old:=tier(p.honors[b.mission])
	var improved:=0
	var win: bool=b.state=="won"
	var prize:=0
	if win:
		improved=maxi(0,current-old)
		if improved:
			p.honors[b.mission]=b.oaths
		prize=40+current*25+80*improved
	var summary: String="%d 重誓约    ·    最高 %d 重"%[current,maxi(old,current) if win else old]
	if improved:
		summary="印记 +%d    ·    累计 %d / %d"%[improved,total(p.honors),Map.max_stars()]
	return {"summary":summary,"bonus":prize,"improved":improved}
