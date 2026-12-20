extends RefCounted
const Map = preload("res://core/campaign.gd")
const Book = preload("res://core/checkpoint.gd")
enum Start { BLOCKED, SAVED, GUEST, DRILL }
const Growth = preload("res://core/growth.gd")
const RATIONS = [
	["星矿补给","开战获得 18 晶石",1,39],
	["城防契约","本局城防上限 +2",4,43],
	["满月露水","开战增加 42 英雄能量",14,32]
]
const MEDALS = [
	["战线之光","击退敌人","kills",100,55,5],
	["星火相传","合成守卫","merges",15,48,2],
	["永夜灯塔","战斗胜利","wins",3,85,15],
	["破法卫士","打断首领","breaks",2,95,11],
	["远征星图","累计星数","stars",5,110,6],
	["天际守望","无尽最高波","best",5,135,15]
]

static func blank() -> Dictionary:
	return {"day":0,"stock":[0,0,0,0,0,0],"items":[0,0,0],"equipped":0,"medals":[0,0,0,0,0,0],"mine":0}

static func day(now: int) -> int:
	return int(now/86400.0)

static func refresh(s,now: int) -> bool:
	var changed := {}
	if s.p.day < day(now):
		changed.stock = [0,0,0,0,0,0]
		changed.day = day(now)
	if s.p.mine==0:
		changed.mine = now
	return changed.is_empty() or s.update(changed)

static func countdown(now: int) -> String:
	var left := 86400-now%86400
	return "%02d:%02d:%02d"%[int(left/3600.0),int((left%3600)/60.0),left%60]

static func income(s,now: int) -> int:
	if not s.p.mine:
		return 0
	var blocks := clampi(int((now-s.p.mine)/600.0),0,48)
	return blocks*mini(9,2+int(s.level()/4.0))

static func harvest(s,now: int) -> String:
	var reward := income(s,now)
	if reward<=0:
		return "矿场每 10 分钟结算，最多积累 8 小时"
	var timer: int = now if now-s.p.mine>=28800 else now-(now-s.p.mine)%600
	if not s.update({"gold":s.p.gold+reward,"mine":timer}):
		return "保存失败"
	return "领取矿场金币 +%d"%reward

static func offer(s,idx: int) -> Dictionary:
	if idx<0 or idx>=6:
		return {}
	var d: int = s.p.day
	var n := 0
	var label := ""
	var text := ""
	var price := 0
	var cap := 1
	var icon := 7
	var sprite := false
	var full := false
	if idx==0:
		label = "晨星礼盒"
		text = "每日免费领取 65 金币"
	elif idx<=3:
		n = idx-1
		var item = RATIONS[n]
		label = item[0]
		text = item[1]
		price = item[3]
		icon = item[2]
		cap = 3
		full = s.p.items[n]>=12
	elif idx==4:
		n = posmod(d,Growth.SIZES[1])
		var guard = preload("res://core/catalog.gd").GUARDS[n]
		label = guard.name+"训练"
		text = "永久提升 1 级，七折"
		price = ceili(.70*Growth.cost(1,s.p.units[n]))
		icon = n
		sprite = true
		full = s.p.units[n]>=Growth.LIMITS[1]
	else:
		n = posmod(d+2,6)
		var relic = Growth.GEAR[n]
		label = relic[0]
		text = "永久提升 1 级，八折"
		price = ceili(.80*Growth.cost(3,s.p.gear[n]))
		icon = relic[2]
		full = s.p.gear[n]>=Growth.LIMITS[3]
	return {"index":idx,"id":n,"name":label,"detail":text,"price":price,"icon":icon,
		"group":"guard" if sprite else "item","left":cap-s.p.stock[idx],"day":d,"full":full}

static func buy(s,quote: Dictionary,now: int) -> String:
	if not quote.has("index") or not refresh(s,now):
		return "无法刷新商品"
	var idx: int = quote.index
	var current := offer(s,idx)
	if current.is_empty() or current!=quote:
		return "商品已经刷新，请重新确认"
	if current.full:
		return "已满级或背包已满"
	if current.left<1:
		return "今日已售罄"
	if current.price>s.p.gold:
		return "金币不足，参与战役可获得金币"
	var next: Dictionary = s.p.duplicate(true)
	next.gold -= current.price
	next.stock[idx] += 1
	if idx==0:
		next.gold += 65
	elif idx<=3:
		next.items[current.id] += 1
	elif idx==4:
		next.units[current.id] += 1
	else:
		next.gear[current.id] += 1
	if not s.commit(next):
		return "保存失败，未成交"
	if idx==0:
		return "领取成功，金币 +65"
	return "已购入"+current.name+("，可在背包装备" if idx<=3 else "")

static func carry(s,id: int) -> String:
	if id<0 or id>=3 or s.p.items[id]<1:
		return "请先在集市补充库存"
	var next: int = 0 if s.p.equipped==id+1 else id+1
	if s.update({"equipped":next}):
		return "已卸下" if next==0 else "已携带，下一场迎战时消耗 1 份"
	return "保存失败"

# Persist the debit and the buffed first wave in a single profile write.
static func launch(s,battle) -> Start:
	if battle.state!="ready":
		return Start.BLOCKED
	if battle.kind==Book.Game.Trials.Kind.DRILL:
		battle.start()
		return Start.DRILL
	var k: int = -1 if battle.kind==Book.Game.Trials.Kind.DAILY else s.p.equipped-1
	if k>=RATIONS.size() or (k>=0 and s.p.items[k]<=0):
		return Start.BLOCKED
	var next: Dictionary = s.p.duplicate(true)
	var wave := Book.snapshot(battle)
	if k>=0:
		next.items[k] -= 1
		next.equipped = 0
		match k:
			0: wave.mana += 18
			1:
				wave.gate += 2
				wave.max_gate += 2
			2: wave.energy = minf(100.0,wave.energy+42.0)
	next.checkpoint = Book.encode(wave)
	if not s.commit(next):
		if k>=0:
			return Start.BLOCKED
		battle.start()
		return Start.GUEST
	battle.mana = wave.mana
	battle.gate = wave.gate
	battle.max_gate = wave.max_gate
	battle.tactics.energy = wave.energy
	battle.start()
	return Start.SAVED

static func medal(s,idx: int) -> Dictionary:
	var track = MEDALS[idx]
	var level: int = s.p.medals[idx]
	var value: int = s.stars() if idx==4 else s.p[track[2]]
	var target: int = track[3]*(level+1)
	if idx not in [4,5]:
		target += int(track[3]*level*(level+1)*.25)
	var complete := idx==4 and target>Map.max_stars()
	return {"value":value,"goal":target,"reward":track[4]+mini(90,level*5),
		"ready":value>=target and not complete,"done":complete}

static func claim(s,idx: int) -> String:
	if idx<0 or idx>=MEDALS.size():
		return "未知成就"
	var m := medal(s,idx)
	if not m.ready:
		return "尚无可领取的奖励"
	var next: Dictionary = s.p.duplicate(true)
	next.medals[idx] += 1
	next.gold += m.reward
	if not s.commit(next):
		return "保存失败"
	return "领取成就奖励 +%d 金币"%m.reward
