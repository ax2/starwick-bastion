extends RefCounted

# Positions use a track of length 1000, from north (0) to the gate (1000).
# Damage multipliers correspond to the stable FOES identifiers below.
const GUARDS = [
	{"name":"青羽", "role":"迅射猎手", "hint":"连续射击，专克飞翼", "damage":12, "delay":0.54, "color":"8ff89e",
	"vs":[1.0,1.3,2.2,0.46,1.0,0.65,0.9,1.2,1.4,0.82,0.65,1.3,1.0]},
	{"name":"烬火", "role":"焰术师", "hint":"范围灼烧，融化冰盾", "damage":23, "delay":1.24, "color":"ff8355",
	"vs":[1.35,1.0,0.7,0.92,1.0,2.1,0.62,1.1,0.75,0.72,1.18,0.8,1.32]},
	{"name":"霜铃", "role":"冰术师", "hint":"延缓进军，压制疾狼", "damage":14, "delay":0.98, "color":"8eeeff",
	"vs":[1.0,1.8,1.0,1.0,1.1,0.55,1.45,0.8,1.2,1.25,1.0,1.92,0.96]},
	{"name":"苍雷", "role":"唤雷者", "hint":"跨线弹射，扫清蝠群", "damage":19, "delay":1.15, "color":"daacff",
	"vs":[1.0,1.0,1.6,1.25,0.8,0.8,1.0,1.0,1.25,1.62,1.1,1.06,1.18]},
	{"name":"铜锤", "role":"重炮手", "hint":"重击破甲，克制铁卫", "damage":34, "delay":1.55, "color":"ffc353",
	"vs":[1.0,0.77,0.35,2.3,1.0,1.18,1.28,0.86,1.0,1.1,2.1,0.65,0.9]},
	{"name":"荆棘", "role":"炼金师", "hint":"持续剧毒，封锁治疗", "damage":12, "delay":0.92, "color":"bcf269",
	"vs":[0.76,1.0,0.8,1.25,2.0,1.0,1.0,1.15,1.0,1.15,0.9,0.84,1.9]},
	{"name":"逐光", "role":"金翎枪卫", "hint":"穿透同路后方两名敌人", "damage":22, "delay":1.17, "color":"ffdc73",
	"vs":[1.54,0.92,0.5,1.42,1.05,0.80,1.22,0.85,1.05,1.13,1.50,0.89,1.0]},
	{"name":"潮歌", "role":"珊瑚琴师", "hint":"相邻队友冷却减 0.14 秒", "damage":12, "delay":1.03, "color":"7ff6eb",
	"vs":[1.0,1.10,1.44,0.78,1.42,0.85,0.84,1.38,0.95,0.95,0.78,1.2,1.61]},
	{"name":"夜鸦", "role":"暗羽弩手", "hint":"标记目标，守卫直伤 +18%", "damage":18, "delay":1.10, "color":"e89bff",
	"vs":[0.88,1.02,1.52,0.75,1.3,0.88,1.06,1.36,1.28,1.44,0.62,1.48,1.3]}
]
const DEFAULT_LINEUP = [0,1,2,3,4,5]
const HERO_SOURCE = 9 # Always follows the last guard.

static func valid_lineup(picks: Variant) -> bool:
	if not picks is Array or picks.size()!=DEFAULT_LINEUP.size():
		return false
	for id in picks:
		if not id is int or id<0 or id>=GUARDS.size() or picks.count(id)!=1:
			return false
	return true

static func best_affinity(picks: Array,foe: int) -> int:
	var best: int=picks[0]
	for k in picks:
		if GUARDS[k].vs[foe]>GUARDS[best].vs[foe]:
			best=k
	return best

const ELITE = [
	"追猎 · 对低于三成生命的敌人伤害 +50%",
	"炎心 · 引燃的主目标受到双倍灼烧",
	"冰牢 · 每三击将主目标短暂冻结",
	"惊雷 · 连锁额外弹射一次",
	"重轰 · 同路爆炸范围增加 65%",
	"蚀骨 · 主目标中毒伤害增加 60%",
	"贯日 · 穿透伤害从 58% 升至 82%",
	"返潮 · 攻击时邻格冷却改减 0.23 秒",
	"蚀夜 · 标记易伤从 18% 升至 28%"
]

const FOES = [
	{"name":"暮泥", "hp":54, "speed":72, "hit":1, "weak":1, "hint":"成群出现"},
	{"name":"疾狼", "hp":63, "speed":119, "hit":1, "weak":2, "hint":"快速冲阵"},
	{"name":"夜翼", "hp":60, "speed":101, "hit":1, "weak":0, "hint":"闪避炮火"},
	{"name":"铁卫", "hp":153, "speed":53, "hit":2, "weak":4, "hint":"重甲挡箭"},
	{"name":"骨医", "hp":94, "speed":62, "hit":2, "weak":5, "hint":"治疗友军"},
	{"name":"冰像", "hp":146, "speed":61, "hit":2, "weak":1, "hint":"抵抗冰箭"},
	{"name":"熔山巨像","boss":true, "hp":1120, "speed":40, "hit":7, "weak":2, "hint":"重拳攻城"},
	{"name":"长夜女皇","boss":true, "hp":1350, "speed":39, "hit":8, "weak":0, "hint":"召唤亡灵"},
	{"name":"赤渊魔龙","boss":true, "hp":1600, "speed":46, "hit":10, "weak":0, "hint":"烈焰吐息"},
	{"name":"日蚀狮王","boss":true,"hp":1830,"speed":44,"hit":11,"weak":3,"hint":"日蚀损伤城墙并召唤甲虫"},
	{"name":"砂甲虫","hp":115,"speed":52,"hit":2,"weak":4,"hint":"双层甲壳，重炮一次击碎"},
	{"name":"流沙狐","hp":74,"speed":89,"hit":1,"weak":2,"hint":"中途突进，寒霜可阻止"},
	{"name":"鸣砂祭司","hp":112,"speed":64,"hit":2,"weak":5,"hint":"周围敌军加速，施毒可阻止"}
]

static func boss(id: int) -> bool:
	return id>=0 and id<FOES.size() and FOES[id].get("boss",false)

const RANK_POWER = [0.0,1.0,2.18,4.74,10.2,22.0]
const RANK_COLOR = ["","b5daf8","69f2ca","67bdff","d89cff","ffcc56"]
const REGIONS = [
	{"name":"星桥初战", "difficulty":"入门", "hp":1.0, "speed":1.0, "group":[0,1,0], "order":[0,1,2,3,4,5], "boss":6, "hazard":"震地 · 城防受损", "tip":"霜铃压制巨像，铜锤击破铁卫"},
	{"name":"霜月冰峡", "difficulty":"进阶", "hp":1.92, "speed":1.09, "group":[5,2,4], "order":[2,5,1,3,0,4], "boss":7, "hazard":"招魂 · 城防 -1，增援三路", "tip":"烬火融冰，青羽射落夜翼"},
	{"name":"熔谷龙巢", "difficulty":"挑战", "hp":2.30, "speed":1.10, "group":[3,4,1], "order":[1,3,4,0,5,2], "boss":8, "hazard":"龙息 · 灼伤并封路", "tip":"铜锤破甲，荆棘封锁治疗"},
	{"name":"曜沙古城","difficulty":"大师","hp":2.72,"speed":1.11,"group":[10,11,12],"order":[0,11,2,10,12,3],"boss":9,"hazard":"日蚀 · 伤城并召唤砂甲虫","tip":"铜锤碎壳，霜铃阻止突进"}
]
const REACTIONS = [
	["碎冰",2,4,"重炮击碎寒冰，追加高额伤害"],
	["毒爆",5,1,"引燃剧毒，波及同列敌人"],
	["雷缚",2,3,"冰霜导电，短暂定身"],
	["穿甲",4,0,"箭矢穿透脆甲，精准暴击"],
	["逐影",8,6,"枪击标记，残血时追击更强"],
	["蚀心",5,8,"弩箭追击中毒目标，延长禁疗"],
	["沸歌",1,7,"音波击中灼烧目标，补充能量"],
	["震潮",4,7,"击退脆甲敌人一次，首领受重创"]
]

# A hero's skill can supply the prerequisite, never the finishing blow.
static func primer(id: int, team: Array, hero: int, sunmark: bool) -> int:
	var need: int=REACTIONS[id][1]
	if need in team:
		return need
	if (need==2 and hero==1) or (need==4 and hero==0 and sunmark):
		return HERO_SOURCE
	return -1

static func active_links(team: Array, hero: int, sunmark:=false) -> Array:
	var links:=[]
	for i in range(REACTIONS.size()):
		if REACTIONS[i][2] in team and primer(i,team,hero,sunmark)>=0:
			links.append(i)
	return links

static func blank_reactions() -> Array:
	var counts:=[]
	counts.resize(REACTIONS.size())
	counts.fill(0)
	return counts

const WAVES = [
	[0,0,0,1,0,0,0,1,0],
	[1,0,2,2,1,0,2,1,0,2,1],
	[3,0,0,1,5,0,2,3,0,4,1,1],
	[4,3,2,2,5,1,3,4,1,0,5,2,3,1],
	[6,0,1,3,1,2,2,5,4,0,3,1,1,2,1]
]
