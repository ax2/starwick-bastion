extends RefCounted
const Campaign = preload("res://core/campaign.gd")
const Stars = preload("res://core/constellations.gd")
const Marks = preload("res://core/engravings.gd")
var marks:=Marks.blank()
const Pacts = preload("res://core/oaths.gd")
var oaths := 0
var sigils := [0,0,0]
const Trials = preload("res://core/trials.gd")
var kind := 0
var depth := 1
var routes := []
var choices := []
var start_day := 0
var drill_pressure:=1
var mission := 0
var contract: Array
var reward_claimed := false
var focus_id := -1
var lineup: Array
var hits_by_kind := [0,0,0,0,0,0,0,0,0,0]
const DamageLog = preload("res://core/gate_report.gd")
var audit := DamageLog.new()
var escapes := [0,0,0]
var mastery := [1,1,1,1,1,1,1,1,1]
var power_mod := 1.0
var speed_mod := 1.0
var cold_mod := 1.0
var pulse_mod := 1.0
var energy_mod := 1.0
var talent := 0
const C = preload("res://core/catalog.gd")
const Tactics = preload("res://core/tactics.gd")
var tactics: Tactics
const DT = 1.0 / 30.0
const CAP = 5
var rng := RandomNumberGenerator.new()
const Ambush=preload("res://core/ambush.gd")
var ambush:=Ambush.new()
const Deployment=preload("res://core/deployment.gd")
const Rampart=preload("res://core/rampart.gd")
var ramp:Rampart
var board: Array = []
var foes: Array = []
var bag: Array = []
var events: Array = []
var wave := 1
var total := 5
var gate := 10
var max_gate := 10
var mana := 36
var summons := 0
var merges := 0
var kills := 0
var leaks := 0
var elapsed := 0.0
var state := "ready"
var queue: Array = []
var spawn_cd := 0.0
var rest := 0.0
var spawned := 0
var ordinal := 0
var rate := 1.0
var income_time := 0.0
var region := 0
var reactions := C.blank_reactions()
var interrupted := 0
var cast_lane := -1
var cast_left := 0.0
var cast_limit := 4.0
var cast_hp := 0.0
var blocked := [0.0,0.0,0.0]
var boss_type := -1
var cluster_lane := 0
var record_fx := true

func _init(seed_value := 1, place := 0, hero := 0, step := 0, picks := C.DEFAULT_LINEUP, seats := Deployment.DEFAULT, compact := false) -> void:
	lineup = picks.duplicate() if C.valid_lineup(picks) else C.DEFAULT_LINEUP.duplicate()
	tactics = Tactics.new(seed_value,hero)
	if hero==0:
		max_gate += 2
		gate = max_gate
	region = place
	mission = place*Campaign.WIDTH + step
	contract = Campaign.LEVELS[mission]
	mana += contract[5]
	if mission in [9,14,19]:
		cast_limit = 3.0
	rng.seed = seed_value
	var placement:Array=seats if Deployment.valid(seats) else Deployment.DEFAULT
	ramp=Deployment.opening(placement,compact)
	board.resize(ramp.cells.size())
	for i in range(placement.size()):
		var id:=ramp.cells.find(Rampart.START[placement[i]])
		board[id]=new_unit(lineup[Deployment.MEMBERS[i]])
	refill()

func inscribed(id: int) -> float:
	return Marks.bonus(marks,id)

func added_power(id: int) -> float:
	return 1.0+.01*inscribed(id)

func starred(id: int) -> bool:
	return Stars.selected(tactics.hero,sigils,id)

func new_unit(kind: int, star := 1) -> Dictionary:
	return {"kind":kind,"star":star,"cd":0.0,"kick":0.0,"casts":0}

func emit(fx: Dictionary) -> void:
	if record_fx:
		events.append(fx)

func refill() -> void:
	var pack := lineup.duplicate()
	for i in range(pack.size() - 1,0,-1):
		var pick := rng.randi_range(0,i)
		var temp = pack[i]
		pack[i] = pack[pick]
		pack[pick] = temp
	bag.append_array(pack)

func start() -> void:
	if state != "ready":
		return
	state = "live"
	start_wave()

func boss_wave() -> bool:
	if kind==Trials.Kind.DRILL:
		return region==2
	return wave%3==0 if kind==Trials.Kind.VOYAGE else (wave%5==0 or kind==Trials.Kind.RUSH)

func start_wave() -> void:
	var config = C.REGIONS[region]
	queue = C.WAVES[(wave-1) % C.WAVES.size()].duplicate()
	for i in range(queue.size()):
		queue[i] = config.boss if C.boss(queue[i]) else config.order[queue[i]]
	if region>0 and wave>1:
		queue.append_array(config.group)
	if mission in [3,16,18]:
		queue = contract[4]+queue
	else:
		queue.append_array(contract[4])
	spawned = 0
	spawn_cd = 0.15
	rest = 0
	rate = (1.0 + 0.27 * (wave-1)) * config.hp*contract[2]
	Trials.tune(self)
	Pacts.setup_wave(self)
	ambush.setup(self)
	emit({"type":"wave","wave":wave})

func price() -> int:
	var base := mini(24,10 + int(summons / 3.0))
	if oaths & Pacts.SCARCITY:
		base+=3
	return base-1 if base>=13 and starred(Stars.WRENCH) else base

func dynamo_power() -> float:
	return minf(.36,merges*.03) if starred(Stars.DYNAMO) else 0.0

func next_star() -> int:
	return 2 if starred(Stars.TWINS) and summons%6==5 else 1

func can_play() -> bool:
	return state in ["ready","live"]

func expand(column: int) -> bool:
	if not can_play() or mana<ramp.price() or not ramp.can_add(column):
		return false
	var cost:=ramp.price()
	if not ramp.add(column):
		return false
	mana-=cost
	board.append(null)
	return true

func can_reclaim(col:int) -> bool:
	var slot:=ramp.end_slot(col)
	return can_play() and slot>=0 and board[slot]==null

# Move an empty extension to another lane/column or return the last marginal
# price. Validate both ends before touching the array, wallet or pending FX.
func remodel(col:int,destination:=-1) -> bool:
	if not can_reclaim(col) or destination==col:
		return false
	if destination!=-1 and not ramp.can_add(destination):
		return false
	var credit:=ramp.rebate()
	var slot:=ramp.remove_end(col)
	board.remove_at(slot)
	Rampart.reindex_effects(events,slot)
	if destination==-1:
		mana+=credit
	else:
		ramp.add(destination)
		board.append(null)
	return true

func summon(index := -1, column := -1) -> bool:
	if not can_play() or mana < price():
		return false
	if index == -1 and column == -1:
		index = ramp.vacancy(board)
		if index<0:
			column=ramp.free_column()
	if column!=-1:
		if index!=-1 or ramp.price()!=0 or not expand(column):
			return false
		index=board.size()-1
	if index < 0 or index >= board.size() or board[index] != null:
		return false
	mana -= price()
	board[index] = new_unit(bag.pop_front(),next_star())
	summons += 1
	if bag.size() < 3:
		refill()
	emit({"type":"summon","slot":index,"kind":board[index].kind})
	return true

func refund(index: int) -> int:
	if index < 0 or index >= board.size() or board[index] == null:
		return 0
	return 6 * (1 << (board[index].star-1))

func sell(index: int) -> bool:
	if not can_play() or refund(index) == 0 or board.count(null) >= board.size()-1:
		return false
	mana += refund(index)
	board[index] = null
	return true

func opening_pair() -> Array:
	if merges>0 or summons>0:
		return []
	var found:=[]
	for i in range(board.size()):
		if board[i]!=null and board[i].kind==lineup[0]:
			found.append(i)
	return found if found.size()==2 and pair(found[0],found[1]) else []

func pair(a: int,b: int) -> bool:
	if a == b or a < 0 or a >= board.size() or b < 0 or b >= board.size():
		return false
	var left = board[a]
	var right = board[b]
	return left != null and right != null and left.kind == right.kind and left.star == right.star and left.star < CAP

func move(a: int, b: int) -> bool:
	if not can_play() or a == b or a < 0 or a >= board.size() or b < 0 or b >= board.size() or board[a] == null:
		return false
	var unit = board[a]
	if not pair(a,b):
		board[a] = board[b]
		board[b] = unit
		return true
	board[a] = null
	unit.star += 1
	unit.cd = 0.0
	board[b] = unit
	merges += 1
	tactics.add_energy((15 if tactics.has(4) else 5)+(6 if talent==2 else 0))
	if tactics.hero==2:
		mana += 3
	var lane:=ramp.lane(b)
	if cast_lane==lane:
		stop_cast()
	blocked[lane] = 0.0
	ambush.seal(self,lane)
	emit({"type":"merge","slot":b,"kind":unit.kind,"amount":unit.star})
	for f in foes:
		if f.lane == lane and f.hp > 0:
			strike(f,unit.kind,(76.0 if tactics.has(4) else 38.0)*C.RANK_POWER[unit.star]*pulse_mod*(1.35 if starred(Stars.PISTON) else 1.0))
	collect_dead()
	return true

func spawn(kind: int, lane: int, pos := 0.0) -> Dictionary:
	ordinal += 1
	var d = C.FOES[kind]
	var hp: float = d.hp * rate
	if C.boss(kind):
		if mission==4:
			hp *= 1.4
		boss_type = kind
	var f := {"id":ordinal,"kind":kind,"lane":lane,"p":pos,"hp":hp,"full":hp,
		"speed":d.speed*C.REGIONS[region].speed*contract[3],"stun":0.0,"combo":0.0,"phase":0,"flash":0.0,"chill":0.0,"burn":0.0,"fire":0.0,
		"venom":0.0,"poison":0.0,"armor":0.0,"cast":3.0,"tick":0.5,
		"shell":2 if kind==10 else 0,"dash":kind==11,"haste":0.0,"mark":0.0,"exposed":0.0,"repelled":false}
	if self.kind==Trials.Kind.DAILY and start_day%4==0:
		f.speed *= 1.25
	if self.kind==Trials.Kind.VOYAGE and Trials.Voyage.active(self)==4:
		f.speed *= 1.20
	if self.kind==Trials.Kind.ENDLESS:
		f.speed *= 1.0+minf(.65,wave*.013)
	foes.append(f)
	return f

func damage(f: Dictionary, amount: float, kind: int,affinity:=0) -> void:
	if f.hp <= 0:
		return
	var dealt := maxi(0,roundi(minf(amount,f.hp)))
	hits_by_kind[kind] += dealt
	f.hp -= amount
	if C.boss(f.kind) and cast_lane>=0:
		cast_hp -= amount
		if cast_hp<=0 and f.hp>0:
			stop_cast()
	f.flash = 0.11
	emit({"type":"hit","kind":kind,"lane":f.lane,"p":f.p,"amount":dealt,"id":f.id,"affinity":affinity})

func strike(f: Dictionary, kind: int, power: float) -> void:
	if f.hp<=0:
		return
	var value: float = power * C.GUARDS[kind].vs[f.kind]
	if f.shell>0:
		if kind==4:
			f.shell=0
		else:
			f.shell-=1
			value*=.40
		if f.shell==0:
			emit({"type":"shatter","lane":f.lane,"p":f.p})
	if C.boss(f.kind) and tactics.has(7):
		value *= 1.55
	if f.chill>0 and tactics.has(8):
		value *= 1.5
	if f.chill>0 and starred(Stars.LOTUS):
		value *= 1.10
	if f.mark>0:
		value *= 1.0+f.exposed
	if f.armor > 0:
		value *= 1.28
	if f.combo<=0:
		if kind==4 and f.chill>0:
			value += power*1.65
			f.chill = 0.0
			react(f,0)
		elif kind==1 and f.venom>0:
			var blast: float = power*0.75+f.poison*3
			f.venom = 0.0
			f.poison = 0.0
			value += blast
			react(f,1)
			for nearby in foes:
				if nearby.id!=f.id and nearby.lane==f.lane and absf(f.p-nearby.p)<260:
					damage(nearby,blast,1)
		elif kind==3 and f.chill>0:
			f.stun = .42 if C.boss(f.kind) else 1.15
			f.chill = 0.0
			react(f,2)
		elif kind==0 and f.armor>0:
			value *= 1.9
			react(f,3)
		elif kind==6 and f.mark>0:
			# The mark survives so defenders can still benefit from exposure.
			value+=power*(1.10 if f.hp<f.full*.35 else .55)
			react(f,4)
		elif kind==8 and f.venom>0:
			value+=power*.65+f.poison*3.0
			f.venom=maxf(f.venom,2.5)
			react(f,5)
		elif kind==7 and f.armor>0 and not f.repelled:
			# One displacement per enemy. Never move a boss out of its cast.
			f.repelled=true
			if C.boss(f.kind):
				value+=power*2.0
			else:
				f.p=maxf(0.0,f.p-90.0)
			react(f,7)
		elif kind==7 and f.burn>0:
			value+=power*.55+f.fire*3
			tactics.add_energy(2.0)
			react(f,6)
	match kind:
		1:
			f.burn = 2.0
			f.fire = maxf(f.fire,power*0.10*added_power(1))
		2:
			f.chill = (2.4 if tactics.hero==1 else 1.6)*cold_mod+inscribed(2)
		4:
			f.armor = maxf(f.armor,2.0+inscribed(4))
		5:
			f.venom = 2.5
			f.poison = maxf(f.poison,power*0.32*added_power(5))
	var multiplier: float = C.GUARDS[kind].vs[f.kind]
	damage(f,value,kind,1 if multiplier>=1.4 else (-1 if multiplier<.7 else 0))

func react(f: Dictionary, combo: int) -> void:
	reactions[combo] += 1
	f.combo = 0.55
	if starred(Stars.SHARDS):
		damage(f,f.full*(.015 if C.boss(f.kind) else .05),C.HERO_SOURCE)
	emit({"type":"reaction","combo":combo,"p":f.p,"lane":f.lane,"kind":C.REACTIONS[combo][2]})

func stop_cast() -> void:
	emit({"type":"interrupt","lane":cast_lane})
	interrupted += 1
	cast_left = 0.0
	cast_lane = -1
	for f in foes:
		if C.boss(f.kind):
			f.stun = 1.2
			if starred(Stars.COUNTER):
				damage(f,f.full*.08,C.HERO_SOURCE)

func boss_action(f: Dictionary) -> void:
	# Telegraph twice, at 78% and 36%. A merge on the marked lane breaks the cast.
	if cast_lane<0:
		if f.phase<2 and f.hp<=f.full*(0.78-0.42*f.phase):
			f.phase += 1
			cast_lane = (region+f.phase)%3
			cast_left = cast_limit
			cast_hp = f.full*0.34
			emit({"type":"warning","lane":cast_lane})
		return
	cast_left -= DT
	if cast_left>0:
		return
	var lane := cast_lane
	var before := gate
	cast_lane = -1
	match f.kind:
		6: gate = maxi(0,gate-2)
		7:
			gate = maxi(0,gate-1)
			for j in range(3):
				spawn(2,j,minf(490,f.p))
		8:
			gate = maxi(0,gate-2)
			blocked[lane] = 3.0
		9:
			gate=maxi(0,gate-2)
			for shift in [1,2]:
				spawn(10,(lane+shift)%3,minf(f.p,450))
	audit.spells+=before-gate
	emit({"type":"breach","lane":lane})

func focus(id: int) -> bool:
	if state!="live":
		return false
	for f in foes:
		if f.id==id and f.hp>0:
			focus_id = -1 if focus_id==id else id
			return true
	return false

# Progress runs from 0 at the entrance to 1000 at the wall.
static func range_start(row:int,kind:int,gap:int) -> float:
	return 176.0+row*55.0+gap*174.0-(66.0 if kind==0 else 0.0)

func lane_factor(star:int,away:bool) -> float:
	if not away or star>=CAP:
		return 1.0
	return (.9 if tactics.has(3) else .6)*(.5 if oaths & Pacts.LONELY else 1.0)

func aim(index: int) -> Dictionary:
	return target_from(ramp.lane(index),ramp.row(index),board[index].kind)

# Safe for an unoccupied or prospective slot. No attack or RNG side effects.
func target_from(lane:int,row:int,kind:int) -> Dictionary:
	var best := {}
	var highest := -INF
	for f in foes:
		if f.hp <= 0:
			continue
		var gap: int = absi(f.lane-lane)
		if f.p < range_start(row,kind,gap):
			continue
		if f.id==focus_id:
			return f
		var score: float = f.p - gap*360.0
		if score > highest:
			highest = score
			best = f
	return best

func sight(lane:int,row:int,kind:int,star:int,merging:=false) -> Dictionary:
	var preview:={"lane":lane,"row":row,"kind":kind,"star":star,"merging":merging,
		"lock":blocked[lane],"support":lane_factor(star,true),"target":{},"hits":0}
	if merging:
		for foe in foes:
			if foe.lane==lane and foe.hp>0:
				preview.hits+=1
	elif blocked[lane]<=0:
		preview.target=target_from(lane,row,kind)
	return preview

func attack(index: int,unit: Dictionary,target: Dictionary) -> void:
	var k: int = unit.kind
	var def = C.GUARDS[k]
	unit.cd = def.delay/(tactics.attack_factor()*speed_mod)
	unit.kick = 0.2
	unit.casts += 1
	var elite: bool = unit.star>=3
	var power: float = def.damage*C.RANK_POWER[unit.star]
	var scale:=lane_factor(unit.star,ramp.lane(index)!=target.lane)
	power *= tactics.attack_power(unit.star,scale)
	if elite and k==0 and target.hp<target.full*.30:
		power *= 1.5
	power *= (1+(mastery[k]-1)*.025)*power_mod
	if (target.p<400 and starred(Stars.VANGUARD)):
		power *= 1.14
	elif target.p>=660 and starred(Stars.LAST_STAND):
		power *= 1.32
	power *= 1.0+dynamo_power()
	if tactics.buff>0 and starred(Stars.OVERDRIVE):
		power *= 1.13
	if ramp.row(index)==0 and talent==1:
		power *= 1.18
	emit({"type":"shot","slot":index,"kind":k,"star":unit.star,"lane":target.lane,"p":target.p})
	strike(target,k,power)
	if elite:
		if k==1:
			target.fire = maxf(target.fire,power*.20*added_power(1))
		elif k==2 and unit.casts%3==0:
			target.stun = maxf(target.stun,.32 if C.boss(target.kind) else .85)
		elif k==5:
			target.poison = maxf(target.poison,power*.512*added_power(5))
	match k:
		0:
			if marks[0] and unit.casts%4==0 and target.hp>0:
				strike(target,0,power*inscribed(0)*.01)
				emit({"type":"echo","slot":index,"kind":0,"star":unit.star,"lane":target.lane,"p":target.p})
		6: pierce(target,power,elite)
		7: inspire(index,elite)
		8:
			if target.hp>0:
				# A basic hit may refresh the mark, but cannot prolong elite strength.
				var amount := .28 if elite else .18
				if target.mark<=0 or target.exposed<=amount:
					target.exposed=amount
					target.mark=2.4+inscribed(8)
	if k not in [1,3,4]:
		return
	var jumps := 0
	for other in foes:
		if other.id == target.id or other.hp <= 0:
			continue
		if k == 3 and absf(other.p-target.p) < 320:
			emit({"type":"arc","x":target.lane,"y":target.p,"lane":other.lane,"p":other.p,"kind":k})
			strike(other,k,power*(0.88 if tactics.has(11) else 0.60)*added_power(3))
			jumps += 1
			if jumps >= (4 if tactics.has(11) else 2)+int(elite):
				break
		elif k != 3 and target.lane == other.lane and absf(other.p-target.p)<(281 if elite and k==4 else 170):
			strike(other,k,power*0.55)

func pierce(target: Dictionary,power: float,elite: bool) -> void:
	var behind := []
	for other in foes:
		if other.hp>0 and other.lane==target.lane and other.p<target.p:
			behind.append(other)
	behind.sort_custom(func(a,b): return a.p>b.p)
	var origin: float = target.p
	for i in range(mini(2,behind.size())):
		var other: Dictionary = behind[i]
		emit({"type":"pierce","lane":other.lane,"p":other.p,"y":origin,"kind":6})
		strike(other,6,power*(.82 if elite else .58)*added_power(6))
		origin=other.p

func inspire(index: int,elite: bool) -> void:
	for near in range(board.size()):
		if not ramp.adjacent(index,near):
			continue
		var ally = board[near]
		if ally==null or ally.kind==7 or ally.cd<=0:
			continue
		ally.cd=maxf(0,ally.cd-(.23 if elite else .14)-inscribed(7))
		emit({"type":"inspire","slot":index,"other":near,"kind":7})

func collect_dead() -> void:
	for i in range(foes.size()-1,-1,-1):
		var f = foes[i]
		if f.hp <= 0:
			if focus_id==f.id:
				focus_id = -1
			if C.boss(f.kind):
				cast_lane = -1
				boss_type = -1
			kills += 1
			tactics.add_energy(1.55*energy_mod)
			if f.chill>0 and starred(Stars.MOONLIGHT):
				tactics.add_energy(5.0)
			mana += int(tactics.has(5))
			mana += 3 if f.kind < 3 else 5
			emit({"type":"kill","lane":f.lane,"p":f.p,"kind":f.kind})
			foes.remove_at(i)

func advance_enemy(f: Dictionary) -> void:
	f.flash = maxf(0,f.flash-DT)
	f.tick -= DT
	if f.tick <= 0:
		f.tick += 0.5
		if f.burn > 0:
			damage(f,f.fire,1)
		if f.venom > 0:
			damage(f,f.poison,5)
	for key in ["burn","venom","armor","chill","stun","combo","haste","mark"]:
		f[key] = maxf(0,f[key]-DT)
	if f.hp <= 0:
		return
	if f.burn <= 0:
		f.fire = 0.0
	if f.venom <= 0:
		f.poison = 0.0
	if f.stun>0:
		return
	if C.boss(f.kind):
		boss_action(f)
		if cast_lane>=0:
			return
	if f.kind == 4:
		f.cast -= DT
		if f.cast <= 0:
			f.cast += 3.0
			for ally in foes:
				if ally.hp > 0 and ally.venom <= 0 and absf(ally.p-f.p)<260:
					ally.hp = minf(ally.full,ally.hp+22*rate)
					emit({"type":"heal","lane":ally.lane,"p":ally.p})
	if f.kind==12:
		f.cast-=DT
		if f.cast<=0:
			f.cast+=3.0
			if f.venom<=0:
				for ally in foes:
					if ally.hp>0 and absf(ally.p-f.p)<275:
						ally.haste=2.0
				emit({"type":"haste","p":f.p,"lane":f.lane})
	if f.dash and f.p>=435:
		f.dash=false
		if f.chill<=0:
			emit({"type":"dash","p":f.p,"lane":f.lane})
			f.p+=155
		else:
			emit({"type":"pin","p":f.p,"lane":f.lane})
	var pace := 1.0
	if f.chill>0:
		pace=.40 if starred(Stars.WINDBITE) else .51
	f.p += f.speed*DT*pace*(1.24 if f.haste>0 else 1.0)

func finish_wave() -> void:
	if total>0 and wave >= total:
		state = "won"
		return
	if kind==Trials.Kind.VOYAGE and wave%3==1:
		Trials.Voyage.offer(self)
		return
	var grant: bool = wave%3==2 if kind==Trials.Kind.VOYAGE else wave%2==0
	if grant or kind==Trials.Kind.RUSH:
		tactics.offer(lineup)
		if not tactics.offered.is_empty():
			state = "draft"
			return
	advance_wave()

func choose(index: int) -> bool:
	if state!="draft" or index<0 or index>=tactics.offered.size():
		return false
	var card := tactics.offered[index]
	tactics.earned.append(card)
	tactics.offered.clear()
	if card==2:
		max_gate += 3
		if mission!=13:
			gate = mini(max_gate,gate+5)
	state = "live"
	advance_wave()
	return true

func advance_wave():
	if wave%2==0 and talent==3 and mission!=13:
		gate = mini(gate+1,max_gate)
	wave += 1
	mana += 42 if kind==Trials.Kind.RUSH else (4 if mission==7 else 10)
	mana += int(inscribed(Marks.KEEP))
	start_wave()

func skill() -> bool:
	if state!="live" or tactics.energy<100 or foes.is_empty():
		return false
	tactics.energy = 0
	tactics.uses += 1
	var hero := tactics.hero
	var mult := 1.0+0.035*(tactics.level-1)
	emit({"type":"hero","hero":hero})
	match hero:
		0:
			if starred(Stars.DAWNLIGHT) and mission!=13:
				gate = mini(max_gate,gate+1)
			for enemy in foes:
				var boss: bool = C.boss(enemy.kind)
				var multiplier := 1.35 if boss and starred(Stars.JUDGMENT) else 1.0
				damage(enemy,(285 if boss else 80)*rate*mult*multiplier,C.HERO_SOURCE)
				if starred(Stars.SUNMARK):
					enemy.armor=maxf(enemy.armor,3.5)
		1:
			var seconds := 4.0 if starred(Stars.WINTER) else 3.0
			for enemy in foes:
				enemy.stun = seconds*.5 if C.boss(enemy.kind) else seconds
				enemy.chill = enemy.stun+2.4
				damage(enemy,41*rate*mult*(1.65 if starred(Stars.TIDE) else 1.0),C.HERO_SOURCE)
		2:
			mana += 22 if starred(Stars.STOCKPILE) else 12
			tactics.buff = 6.0*minf(mult,1.5)
			mana += int((tactics.level-1)/3.0)
	collect_dead()
	return true

func withdraw() -> bool:
	if kind!=Trials.Kind.ENDLESS or state!="live" or wave<=1:
		return false
	state = "retired"
	return true

func tick() -> void:
	if state != "live":
		return
	elapsed += DT
	ambush.tick(self)
	tactics.step(DT)
	if tactics.automatic and tactics.energy>=100 and (foes.size()>=4 or boss_type>=0):
		skill()
	income_time += DT
	if income_time >= 2:
		income_time -= 2
		mana += 1
	if not queue.is_empty():
		spawn_cd -= DT
		if spawn_cd <= 0:
			var k: int = queue.pop_front()
			if spawned%3==0:
				# Practice spawns must not depend on summons consuming a shuffle.
				cluster_lane = (region+int(spawned/3.0)*2)%3 if kind==Trials.Kind.DRILL else rng.randi_range(0,2)
			var lane := (cluster_lane+spawned)%3
			if C.boss(k):
				lane = 1
			var incoming:=spawn(k,lane)
			if oaths & Pacts.PLATE and spawned%3==1 and not C.boss(k):
				incoming.shell=2
			spawned += 1
			var interval:float=Trials.Drill.SPACING[region] if kind==Trials.Kind.DRILL else maxf(1.22,2.54-0.18*wave)
			spawn_cd = interval if spawned%3==0 else 0.24
	for lane in range(3):
		blocked[lane] = maxf(0,blocked[lane]-DT)
	for i in range(board.size()):
		var u = board[i]
		if u == null:
			continue
		u.kick = maxf(0,u.kick-DT)
		u.cd -= DT
		if u.cd <= 0 and blocked[ramp.lane(i)]<=0:
			var victim := aim(i)
			if not victim.is_empty():
				attack(i,u,victim)
	for f in foes:
		if f.hp > 0:
			advance_enemy(f)
	collect_dead()
	for i in range(foes.size()-1,-1,-1):
		var f = foes[i]
		if f.p >= 1000:
			if focus_id==f.id:
				focus_id = -1
			var before := gate
			gate = maxi(0,gate-C.FOES[f.kind].hit-int((oaths & Pacts.RUIN)!=0))
			if C.boss(f.kind):
				cast_lane = -1
				boss_type = -1
				if kind in [Trials.Kind.RUSH,Trials.Kind.VOYAGE,Trials.Kind.DRILL] or mission==19:
					gate = 0
			audit.breach(f.lane,f.kind,before-gate)
			escapes[f.lane] += 1
			leaks += 1
			foes.remove_at(i)
			emit({"type":"breach","lane":f.lane})
	if gate <= 0:
		state = "lost"
	elif queue.is_empty() and foes.is_empty() and ambush.ticks==0:
		rest += DT
		if rest >= 1.65 or wave == total:
			finish_wave()
