extends RefCounted
const WIDTH = 5
const CHAPTERS = ["云岸星桥","霜月冰峡","熔谷龙巢","曜沙古城"]
# Each chapter has an independent entrance. Each later encounter needs one clear.
# [name, rule, HP multiplier, speed multiplier, reinforcements, supply change]
const LEVELS = [
	["星桥初战","在浮空城门前拦住敌军",1.0,1.0,[],0],
	["薄暮潮汐","每波追加三只暮泥",1.14,1.0,[0,0,0],0],
	["猎风营地","疾狼随行，敌军加速 14%",1.21,1.14,[1,1],0],
	["锈铁吊桥","两名铁卫领队，开局多 12 晶石",1.37,1.0,[3,3],12],
	["烬火钟楼","巨像获得 40% 额外生命",1.54,1.08,[1,3,0],6],
	["霜月冰峡","冰像与夜翼夹攻星桥",1.0,1.0,[],0],
	["落羽台","夜翼成群，注意防空",1.02,1.04,[2,2,2],0],
	["孤星矿坑","补给受阻，每波少 6 晶石",1.07,1.0,[0,5],0],
	["白骨阶梯","骨医在队尾为先锋治疗",1.10,1.0,[4,4],4],
	["女皇之庭","首领吟唱缩短为 3 秒",1.13,1.05,[5,2,4],8],
	["熔谷龙巢","冲破铁卫，击退魔龙",1.0,1.0,[],0],
	["流火河岸","狼骑与铁卫同时压境",1.02,1.02,[1,3],8],
	["余烬暗道","开局仅有 24 晶石",1.04,1.0,[2,2],-12],
	["禁疗祭坛","城防恢复失效，骨医增援",1.10,1.0,[4,3],10],
	["赤渊之眼","龙息加快，龙群引来更多铁卫",1.16,1.04,[3,2,3],18],
	["曜沙古城","铜锤碎壳，霜铃阻止突进",1.0,1.0,[],0],
	["沙狐风道","两只流沙狐抢先进场",1.12,1.04,[11,11],4],
	["琉璃回廊","双层砂甲虫增援，第二波出现沙隙",1.45,1.025,[10,10],6],
	["鸣砂高塔","祭司领队，施毒阻止加速",1.82,1.07,[12,3],6],
	["日蚀王庭","狮王吟唱 3 秒，突破即失败",2.36,1.10,[10,11,12],8]
]

static func max_stars() -> int:
	return LEVELS.size()*3

static func region(id: int) -> int:
	return int(id/float(WIDTH))

static func index_label(id: int) -> String:
	return "%d-%d"%[1+region(id),1+id%WIDTH]

static func room(id: int,stars: Array) -> bool:
	return id>=0 and id<LEVELS.size() and (id%WIDTH==0 or stars[id-1]>0)

static func new_stars() -> Array:
	var arr := []
	arr.resize(LEVELS.size())
	arr.fill(0)
	return arr
