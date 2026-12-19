extends RefCounted

# Positions use a track of length 1000, from north (0) to the gate (1000).
# Damage multipliers correspond to the nine entries of FOES in atlas order.
const GUARDS = [
	{"name":"青羽", "role":"迅射猎手", "hint":"连续射击，专克飞翼", "damage":12, "delay":0.54, "color":"8ff89e",
	"vs":[1.0,1.3,2.2,0.46,1.0,0.65,0.9,1.2,1.4]},
	{"name":"烬火", "role":"焰术师", "hint":"范围灼烧，融化冰盾", "damage":23, "delay":1.24, "color":"ff8355",
	"vs":[1.35,1.0,0.7,0.92,1.0,2.1,0.62,1.1,0.75]},
	{"name":"霜铃", "role":"冰术师", "hint":"延缓进军，压制疾狼", "damage":14, "delay":0.98, "color":"8eeeff",
	"vs":[1.0,1.8,1.0,1.0,1.1,0.55,1.45,0.8,1.2]},
	{"name":"苍雷", "role":"唤雷者", "hint":"跨线弹射，扫清蝠群", "damage":19, "delay":1.15, "color":"daacff",
	"vs":[1.0,1.0,1.6,1.25,0.8,0.8,1.0,1.0,1.25]},
	{"name":"铜锤", "role":"重炮手", "hint":"重击破甲，克制铁卫", "damage":34, "delay":1.55, "color":"ffc353",
	"vs":[1.0,0.77,0.35,2.3,1.0,1.18,1.28,0.86,1.0]},
	{"name":"荆棘", "role":"炼金师", "hint":"持续剧毒，封锁治疗", "damage":12, "delay":0.92, "color":"bcf269",
	"vs":[0.76,1.0,0.8,1.25,2.0,1.0,1.0,1.15,1.0]}
]

const ELITE = [
	"追猎 · 对低于三成生命的敌人伤害 +50%",
	"炎心 · 引燃的主目标受到双倍灼烧",
	"冰牢 · 每三击将主目标短暂冻结",
	"惊雷 · 连锁额外弹射一次",
	"重轰 · 同路爆炸范围增加 65%",
	"蚀骨 · 主目标中毒伤害增加 60%"
]

const FOES = [
	{"name":"暮泥", "hp":54, "speed":72, "hit":1, "weak":1, "hint":"成群出现"},
	{"name":"疾狼", "hp":63, "speed":119, "hit":1, "weak":2, "hint":"快速冲阵"},
	{"name":"夜翼", "hp":60, "speed":101, "hit":1, "weak":0, "hint":"闪避炮火"},
	{"name":"铁卫", "hp":153, "speed":53, "hit":2, "weak":4, "hint":"重甲挡箭"},
	{"name":"骨医", "hp":94, "speed":62, "hit":2, "weak":5, "hint":"治疗友军"},
	{"name":"冰像", "hp":146, "speed":61, "hit":2, "weak":1, "hint":"抵抗冰箭"},
	{"name":"熔山巨像", "hp":1120, "speed":40, "hit":7, "weak":2, "hint":"重拳攻城"},
	{"name":"长夜女皇", "hp":1350, "speed":39, "hit":8, "weak":0, "hint":"召唤亡灵"},
	{"name":"赤渊魔龙", "hp":1600, "speed":46, "hit":10, "weak":0, "hint":"烈焰吐息"}
]
const RANK_POWER = [0.0,1.0,2.18,4.74,10.2,22.0]
const RANK_COLOR = ["","b5daf8","69f2ca","67bdff","d89cff","ffcc56"]
const REGIONS = [
	{"name":"星桥初战", "difficulty":"入门", "hp":1.0, "speed":1.0, "group":[0,1,0], "order":[0,1,2,3,4,5], "boss":6, "hazard":"震地 · 城防受损", "tip":"霜铃压制巨像，铜锤击破铁卫"},
	{"name":"霜月冰峡", "difficulty":"进阶", "hp":1.92, "speed":1.09, "group":[5,2,4], "order":[2,5,1,3,0,4], "boss":7, "hazard":"招魂 · 城防 -1，增援三路", "tip":"烬火融冰，青羽射落夜翼"},
	{"name":"熔谷龙巢", "difficulty":"挑战", "hp":2.30, "speed":1.10, "group":[3,4,1], "order":[1,3,4,0,5,2], "boss":8, "hazard":"龙息 · 灼伤并封路", "tip":"铜锤破甲，荆棘封锁治疗"}
]
const REACTIONS = [
	["碎冰",2,4,"重炮击碎寒冰，追加高额伤害"],
	["毒爆",5,1,"引燃剧毒，波及同列敌人"],
	["雷缚",2,3,"冰霜导电，短暂定身"],
	["穿甲",4,0,"箭矢穿透脆甲，精准暴击"]
]
const WAVES = [
	[0,0,0,1,0,0,0,1,0],
	[1,0,2,2,1,0,2,1,0,2,1],
	[3,0,0,1,5,0,2,3,0,4,1,1],
	[4,3,2,2,5,1,3,4,1,0,5,2,3,1],
	[6,0,1,3,1,2,2,5,4,0,3,1,1,2,1]
]
