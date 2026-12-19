extends RefCounted

# Two stars in each orbit. Only one may be active in a given orbit.
const LEVELS = [3,10,20]
enum {
	DAWNLIGHT, JUDGMENT, VANGUARD, LAST_STAND, COUNTER, SUNMARK,
	WINTER, TIDE, WINDBITE, LOTUS, SHARDS, MOONLIGHT,
	STOCKPILE, PISTON, WRENCH, OVERDRIVE, DYNAMO, TWINS
}
const DATA = [
	["晨祷","破晓恢复 1 点城防"],
	["裁决","破晓对首领伤害 +35%"],
	["先驱","前 40% 路程攻击 +14%"],
	["背水","末 34% 路程攻击 +32%"],
	["反制","打断重创首领 8% 生命上限"],
	["日冕","破晓附加 3.5 秒破甲"],
	["永冬","霜月多冻结 1 秒，首领减半"],
	["寒潮","霜月伤害 +65%"],
	["凝时","受寒敌人移速降至 40%"],
	["冰莲","对受寒目标伤害 +10%"],
	["碎星","联动削血 5%，首领 1.5%"],
	["逐月","击退受寒目标回复 5 能量"],
	["储能","超载额外获得 10 晶石"],
	["重锻","合成冲击伤害 +35%"],
	["巧手","召唤费满 13 时减 1"],
	["增幅","超载期间攻击伤害 +13%"],
	["回转","每次合成攻击 +3%，上限 36%"],
	["双炉","每 6 次召唤获得一个二星"]
]

static func selected(hero: int,slots: Array,star: int) -> bool:
	if star<hero*6 or star>=hero*6+6:
		return false
	return slots[(star%6)>>1]==(star%2)+1

static func labels(hero: int,slots: Array) -> String:
	var active := PackedStringArray()
	for i in range(3):
		if slots[i]:
			active.append(DATA[hero*6+2*i+slots[i]-1][0])
	return "   ·   ".join(active) if not active.is_empty() else "尚未点亮"

static func valid(level: int,slots: Array) -> bool:
	if slots.size()!=3:
		return false
	for i in range(3):
		if not slots[i] is int or slots[i]<0 or slots[i]>2:
			return false
		if slots[i] and level<LEVELS[i]:
			return false
	return true

static func choose(save,hero: int,index: int) -> String:
	if hero<0 or hero>=3 or index<0 or index>=6:
		return "无效选择"
	var orbit := index>>1
	if save.p.leaders[hero]<LEVELS[orbit]:
		return "英雄达到 Lv.%d 后解锁"%LEVELS[orbit]
	var slots: Array = save.p.constellations.duplicate()
	slots[hero*3+orbit]=1+index%2
	if not save.update({"constellations":slots}):
		return "保存失败，保留原有星盘"
	return "已点亮"+DATA[hero*6+index][0]
