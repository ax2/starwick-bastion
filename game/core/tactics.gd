extends RefCounted

# Batched choices use their own PRNG so presentation and menu visits never reroll spawns.
const HEROES = [
	{"name":"希芙", "title":"曙光骑士", "skill":"破晓","color":"ffcb67","icon":5,
	"passive":"城防上限 +2，开战时补满。", "active":"光刃横扫三路，并额外重创首领。"},
	{"name":"露弥", "title":"弦月术师", "skill":"霜月","color":"80dcff","icon":9,
	"passive":"所有寒霜减速延长 50%。","active":"全场冻结 3 秒，首领减半。附加寒霜。"},
	{"name":"菲洛", "title":"发条工匠", "skill":"超载","color":"ffaa6b","icon":12,
	"passive":"每次合成返还 3 晶石。","active":"补充 12 晶石，守卫攻速提升 85%，持续 6 秒。"}
]
const CARDS = [
	["星钢锻刃","守卫基础伤害 +18%",5],
	["羽风祝福","全体守卫攻击速度 +22%",8],
	["辉金壁垒","城防上限 +3，并恢复 5 点",4],
	["连携战阵","跨路支援从 60% 提至 90%",15],
	["共鸣水晶","合成冲击翻倍，额外获得 10 能量",1],
	["灵魂熔炉","击败敌军时额外获得 1 晶石",7],
	["极光之眼","守卫有 20% 概率造成双倍伤害",3],
	["狩王令","对首领的直接攻击伤害 +55%",13],
	["冰海回响","攻击受寒敌人追加 50% 伤害",9],
	["薪火传承","三星或更高星级的攻击伤害 +38%",10],
	["暮星典籍","英雄每秒额外获得 2.5 能量",6],
	["雷鸣契约","雷电多弹射 2 次，弹射伤害提高",11]
]
var hero := 0
var level := 1
var energy := 32.0
var charge := 1.0
var buff := 0.0
var earned: Array[int] = []
var offered: Array[int] = []
var rng := RandomNumberGenerator.new()
var uses := 0
var automatic := false

func _init(seed_value: int, who: int):
	hero = who
	rng.seed = seed_value + 89613

func offer(lineup := [0,1,2,3,4,5]):
	offered.clear()
	var pool := []
	for n in range(CARDS.size()):
		if (n==11 and 3 not in lineup) or (n==8 and 2 not in lineup and hero!=1):
			continue
		if n not in earned:
			pool.append(n)
	if pool.size()<3:
		return
	for i in range(3):
		offered.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))

func has(id: int) -> bool:
	return earned.has(id)

func add_energy(amount: float):
	energy = minf(100.0,energy+amount*charge)

func step(dt: float):
	buff = maxf(0,buff-dt)
	add_energy((1.75+(2.5 if has(10) else 0.0))*dt)

func attack_factor() -> float:
	return (1.22 if has(1) else 1.0) * (1.85 if buff>0 else 1.0)

func attack_power(star: int, away: bool) -> float:
	var factor := 1.18 if has(0) else 1.0
	if away:
		factor *= 0.90 if has(3) else 0.60
	if has(6) and rng.randf()<0.20:
		factor *= 2.0
	if star>=3 and has(9):
		factor *= 1.38
	return factor
