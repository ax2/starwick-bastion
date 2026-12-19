extends RefCounted
const C = preload("res://core/catalog.gd")
const DT = 1.0 / 30.0
const CAP = 5
var rng := RandomNumberGenerator.new()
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
var last_lane := -1
var cluster_lane := 0
var record_fx := true

func _init(seed_value := 1) -> void:
	rng.seed = seed_value
	board.resize(9)
	for i in [0,1,2,4]:
		board[i] = new_unit([0,1,2,0,0][i])
	refill()

func new_unit(kind: int, star := 1) -> Dictionary:
	return {"kind":kind,"star":star,"cd":0.0,"kick":0.0}

func emit(fx: Dictionary) -> void:
	if record_fx:
		events.append(fx)

func refill() -> void:
	var pack := [0,1,2,3,4,5]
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

func start_wave() -> void:
	queue = C.WAVES[(wave-1) % C.WAVES.size()].duplicate()
	spawned = 0
	spawn_cd = 0.15
	rest = 0
	rate = 1.0 + 0.27 * (wave-1)
	emit({"type":"wave","wave":wave})

func price() -> int:
	return mini(24,10 + int(summons / 3.0))

func can_play() -> bool:
	return state in ["ready","live"]

func summon(index := -1) -> bool:
	if not can_play() or mana < price():
		return false
	if index == -1:
		index = board.find(null)
	if index < 0 or index >= 9 or board[index] != null:
		return false
	mana -= price()
	summons += 1
	board[index] = new_unit(bag.pop_front())
	if bag.size() < 3:
		refill()
	emit({"type":"summon","slot":index,"kind":board[index].kind})
	return true

func refund(index: int) -> int:
	if index < 0 or index >= 9 or board[index] == null:
		return 0
	return 6 * (1 << (board[index].star-1))

func sell(index: int) -> bool:
	if not can_play() or refund(index) == 0 or board.count(null) >= 8:
		return false
	mana += refund(index)
	board[index] = null
	return true

func pair(a: int,b: int) -> bool:
	if a == b or a < 0 or a > 8 or b < 0 or b > 8:
		return false
	var left = board[a]
	var right = board[b]
	return left != null and right != null and left.kind == right.kind and left.star == right.star and left.star < CAP

func move(a: int, b: int) -> bool:
	if not can_play() or a == b or a < 0 or a > 8 or b < 0 or b > 8 or board[a] == null:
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
	emit({"type":"merge","slot":b,"kind":unit.kind,"amount":unit.star})
	for f in foes:
		if f.lane == b%3 and f.hp > 0:
			strike(f,unit.kind,38.0*C.RANK_POWER[unit.star])
	collect_dead()
	return true

func spawn(kind: int, lane: int, pos := 0.0) -> Dictionary:
	ordinal += 1
	var d = C.FOES[kind]
	var hp: float = d.hp * rate
	var f := {"id":ordinal,"kind":kind,"lane":lane,"p":pos,"hp":hp,"full":hp,
		"speed":float(d.speed),"flash":0.0,"chill":0.0,"burn":0.0,"fire":0.0,
		"venom":0.0,"poison":0.0,"armor":0.0,"cast":3.0,"tick":0.5}
	foes.append(f)
	return f

func damage(f: Dictionary, amount: float, kind: int) -> void:
	if f.hp <= 0:
		return
	f.hp -= amount
	f.flash = 0.11
	emit({"type":"hit","kind":kind,"lane":f.lane,"p":f.p,"amount":roundi(amount),"id":f.id})

func strike(f: Dictionary, kind: int, power: float) -> void:
	var value: float = power * C.GUARDS[kind].vs[f.kind]
	if f.armor > 0:
		value *= 1.28
	match kind:
		1:
			f.burn = 2.0
			f.fire = maxf(f.fire,power*0.10)
		2:
			f.chill = 1.6
		4:
			f.armor = 2.0
		5:
			f.venom = 2.5
			f.poison = maxf(f.poison,power*0.32)
	damage(f,value,kind)

func aim(index: int) -> Dictionary:
	var lane := index%3
	var reach: float = 176.0 + floor(index/3.0)*55.0
	if board[index].kind==0:
		reach -= 66.0
	var best := {}
	var highest := -INF
	for f in foes:
		if f.hp <= 0:
			continue
		var gap: int = absi(f.lane-lane)
		if f.p < reach + gap*174.0:
			continue
		var score: float = f.p - gap*360.0
		if score > highest:
			highest = score
			best = f
	return best

func attack(index: int,unit: Dictionary,target: Dictionary) -> void:
	var k: int = unit.kind
	var def = C.GUARDS[k]
	unit.cd = def.delay
	unit.kick = 0.2
	var power: float = def.damage*C.RANK_POWER[unit.star]
	if index % 3 != target.lane:
		power *= 0.60
	emit({"type":"shot","slot":index,"kind":k,"lane":target.lane,"p":target.p})
	strike(target,k,power)
	if k not in [1,3,4]:
		return
	var jumps := 0
	for other in foes:
		if other.id == target.id or other.hp <= 0:
			continue
		if k == 3 and absf(other.p-target.p) < 320:
			emit({"type":"arc","x":target.lane,"y":target.p,"lane":other.lane,"p":other.p,"kind":k})
			strike(other,k,power*0.6)
			jumps += 1
			if jumps == 2:
				break
		elif k != 3 and target.lane == other.lane and absf(other.p-target.p)<170:
			strike(other,k,power*0.55)

func collect_dead() -> void:
	for i in range(foes.size()-1,-1,-1):
		var f = foes[i]
		if f.hp <= 0:
			kills += 1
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
	for key in ["burn","venom","armor","chill"]:
		f[key] = maxf(0,f[key]-DT)
	if f.hp <= 0:
		return
	if f.burn <= 0:
		f.fire = 0.0
	if f.venom <= 0:
		f.poison = 0.0
	if f.kind == 4:
		f.cast -= DT
		if f.cast <= 0:
			f.cast += 3.0
			for ally in foes:
				if ally.hp > 0 and ally.venom <= 0 and absf(ally.p-f.p)<260:
					ally.hp = minf(ally.full,ally.hp+22*rate)
					emit({"type":"heal","lane":ally.lane,"p":ally.p})
	f.p += f.speed*DT*(0.51 if f.chill>0 else 1.0)

func finish_wave() -> void:
	if wave >= total:
		state = "won"
		return
	wave += 1
	mana += 10
	start_wave()

func tick() -> void:
	if state != "live":
		return
	elapsed += DT
	income_time += DT
	if income_time >= 2:
		income_time -= 2
		mana += 1
	if not queue.is_empty():
		spawn_cd -= DT
		if spawn_cd <= 0:
			var k: int = queue.pop_front()
			if spawned%3==0:
				cluster_lane = rng.randi_range(0,2)
			var lane := (cluster_lane+spawned)%3
			if k >= 6:
				lane = 1
			last_lane = lane
			spawn(k,lane)
			spawned += 1
			spawn_cd = maxf(1.22,2.54-0.18*wave) if spawned%3==0 else 0.24
	for i in range(9):
		var u = board[i]
		if u == null:
			continue
		u.kick = maxf(0,u.kick-DT)
		u.cd -= DT
		if u.cd <= 0:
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
			gate = maxi(0,gate-C.FOES[f.kind].hit)
			leaks += 1
			foes.remove_at(i)
			emit({"type":"breach","lane":f.lane})
	if gate <= 0:
		state = "lost"
	elif queue.is_empty() and foes.is_empty():
		rest += DT
		if rest >= 1.65 or wave == total:
			finish_wave()
