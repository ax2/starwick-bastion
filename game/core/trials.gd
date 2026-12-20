extends RefCounted
const C = preload("res://core/catalog.gd")
const Voyage = preload("res://core/voyage.gd")
const Drill=preload("res://core/drill.gd")
enum Kind { STORY, ENDLESS, RUSH, DAILY, VOYAGE, DRILL }
const NAMES = ["战役","无尽长夜","首领连战","每日挑战","星海远征","阵地演练"]
const DAILY_RULES = [
	["风暴天","敌军速度 +25%，我方攻击速度 +20%"],
	["寒月夜","敌军额外冰像，所有寒霜持续翻倍"],
	["赤金潮","初始晶石 +36，敌方生命 +35%"],
	["星落雨","额外铁卫增援，合成冲击伤害翻倍"]
]

static func defaults() -> Dictionary:
	return {"rush_ms":0,"daily_day":0,"daily_score":0,"rush_wins":0,
		"voyage_clear":0,"voyage_waves":0,"voyage_wins":0,"charted":0}

static func setup(b,kind: int,day: int,depth:=1):
	b.kind = kind
	b.start_day = day
	match kind:
		Kind.VOYAGE:
			Voyage.assign(b,depth)
		Kind.ENDLESS:
			b.total = 0
			b.mana += 14
		Kind.RUSH:
			b.total = 3
			b.mana += 53
			b.tactics.energy = 82
		Kind.DAILY:
			b.total = 5
			match day%4:
				0: b.speed_mod = 1.20
				1: b.cold_mod = 2.0
				2: b.mana += 36
				3: b.pulse_mod = 2.0

static func tune(b):
	var w: int = b.wave
	match b.kind:
		Kind.DRILL:
			Drill.wave(b)
		Kind.VOYAGE:
			Voyage.tune(b)
		Kind.ENDLESS:
			var chapter := int((w-1)/5.0)
			b.region = chapter%C.REGIONS.size()
			b.rate = 1.15 + .26*(w-1) + .027*pow(maxi(0,w-6),2)
			b.queue = C.WAVES[(w-1)%5].duplicate()
			if b.region==3:
				for j in range(b.queue.size()):
					if not C.boss(b.queue[j]):
						b.queue[j]=C.REGIONS[3].order[b.queue[j]]
			if w%5==0:
				b.queue[0] = C.REGIONS[b.region].boss
			var extra := mini(16,chapter*2)
			for i in range(extra):
				b.queue.append((i+w+chapter)%6)
			b.cast_limit = maxf(2.6,4.0-float(chapter)*.18)
		Kind.RUSH:
			b.region = w-1
			b.queue = [[6,0,0,1],[7,2,2,5,2],[8,3,4,3,1,2]][w-1].duplicate()
			b.rate = [1.32,1.83,2.34][w-1]
		Kind.DAILY:
			b.rate = (1.37+.45*(w-1))*(1.35 if b.start_day%4==2 else 1.0)
			if b.start_day%4==1:
				b.queue.append_array([5,5])
			if b.start_day%4==3:
				b.queue.append_array([3,3])

static func score(b) -> int:
	return b.kills*10 + b.gate*50 + b.interrupted*100 + maxi(0,300-ceili(b.elapsed))

static func record(next: Dictionary,b) -> Dictionary:
	var victory: bool = b.state=="won"
	var first := false
	var summary := ""
	var bonus := 0
	match b.kind:
		Kind.VOYAGE:
			return Voyage.receipt(next,b)
		Kind.ENDLESS:
			var cleared: int = maxi(0,b.wave-1)
			var old: int = next.best
			next.best = maxi(old,cleared)
			summary = "守住 %d 波   ·   最高 %d 波"%[cleared,next.best]
			bonus = cleared*9+maxi(0,cleared-old)*8
		Kind.RUSH:
			if victory:
				first = next.rush_wins==0
				next.rush_wins += 1
				var time := roundi(b.elapsed*1000)
				if next.rush_ms==0 or time<next.rush_ms:
					next.rush_ms=time
				summary = "三位首领已击破   ·   最快 %.1f 秒"%(next.rush_ms/1000.0)
				bonus = 85
			else:
				summary = "首领突破即告失败，集中火力狙击"
		Kind.DAILY:
			if victory:
				first = next.daily_day<b.start_day
				var points := score(b)
				if first:
					next.daily_score = 0
				if b.start_day>=next.daily_day:
					next.daily_day=b.start_day
					next.daily_score=maxi(next.daily_score,points)
				bonus = 52
				summary = "得分 %d    ·    今日最佳 %d"%[points,next.daily_score]
			else:
				summary = "今日规则不变，可反复挑战"
	return {"summary":summary,"first":first,"bonus":bonus}
