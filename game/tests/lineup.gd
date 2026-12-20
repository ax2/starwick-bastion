extends SceneTree

const Game=preload("res://core/battle.gd")
const C=Game.C
const Save=preload("res://core/profile.gd")
const Book=preload("res://core/checkpoint.gd")
const Pilot=preload("res://tests/player.gd")
var checks:=0
var failed:=0

func expect(ok: bool,why: String):
	checks+=1
	if not ok:
		failed+=1
		push_error(why)

func migration():
	var save=Save.new("")
	for version in [1,2,3]:
		var old=save.fresh()
		old.version=version
		old.erase("lineup")
		old.units=[1,3,5,7,9,20]
		old.stars[0]=2
		old.gold=174
		if version<3:
			old.stars.resize(15)
		var migrated=save.validate(JSON.parse_string(JSON.stringify(old)))
		expect(migrated.lineup==C.DEFAULT_LINEUP and migrated.units==[1,3,5,7,9,20,1,1,1],"legacy ranks")
		expect(migrated.stars[0]==2 and migrated.gold==174 and migrated.version==Save.VERSION,"currency and progression")
	var b=Game.new(808)
	b.start()
	var data=Book.snapshot(b)
	data.erase("lineup")
	data.mastery=[1,3,4,20,1,2]
	data.hits_by_kind=[10,20,30,40,50,60,990]
	var legacy=Book.restore(Book.encode(data))
	expect(legacy.lineup==C.DEFAULT_LINEUP and legacy.mastery[3]==20 and legacy.mastery[6]==1,"legacy checkpoint ranks")
	expect(legacy.hits_by_kind==[10,20,30,40,50,60,0,0,0,990],"separate hero history")
	for bad in [[0,1,2,3,4,4],[0,1,2,3,4,9],[0,1,2,3,4],[6,7,8,3,-1,0],null,["6",1,2,3,4,5]]:
		expect(not save.update({"lineup":bad}) and save.p.lineup==C.DEFAULT_LINEUP,"invalid roster")
		data=Book.snapshot(b)
		data.lineup=bad
		expect(Book.restore(Book.encode(data))==null,"invalid roster in checkpoint")
	data=Book.snapshot(b).duplicate(true)
	data.bag[1]=6
	expect(Book.restore(Book.encode(data))==null,"reject bench in bag")
	data=Book.snapshot(b).duplicate(true)
	data.board[4].kind=8
	expect(Book.restore(Book.encode(data))==null,"reject bench on board")
	var custom=Game.new(16,0,0,0,[6,7,8,2,3,4])
	custom.start()
	data=Book.snapshot(custom)
	data.kind=Game.Trials.Kind.DAILY
	expect(Book.restore(Book.encode(data))==null,"invalid daily formation")
	for d in range(6,9):
		Save.Market.refresh(save,d*86400)
		var quote=Save.Market.offer(save,4)
		expect(quote.id==d and quote.icon==d and quote.price==32,"rotating training")
		Save.Market.buy(save,quote,d*86400)
		expect(save.p.units[d]==2 and save.p.stock[4]==1,"new training item")
	var kit=Game.Tactics.new(4,0)
	kit.earned.assign([0,1,2,3,4,5,6])
	kit.offer([0,1,4,6,7,8])
	expect(kit.offered.size()==3 and 11 not in kit.offered and 8 not in kit.offered,"skip unusable perks")
	kit.hero=1
	kit.earned.append(7)
	kit.offer([0,1,4,6,7,8])
	expect(8 in kit.offered and 11 not in kit.offered,"lunar hero can grant chill")

func combat():
	for star in [1,3]:
		var b=Game.new(4,0,0,0,[6,7,8,1,3,4])
		b.rate=100
		var victim=b.spawn(0,0,620)
		var near=b.spawn(0,0,540)
		var far=b.spawn(0,0,60)
		var middle=b.spawn(0,0,390)
		var off=b.spawn(0,1,510)
		var ahead=b.spawn(0,0,790)
		b.board[0].star=star
		b.attack(0,b.board[0],victim)
		var diff: float = victim.full-victim.hp
		var ratio:=.58 if star==1 else .82
		expect(is_equal_approx(near.full-near.hp,diff*ratio) and is_equal_approx(middle.full-middle.hp,diff*ratio),"two nearest behind")
		expect(far.hp==far.full and off.hp==off.full and ahead.hp==ahead.full,"correct lane and direction")
		b.board[1].star=star
		for index in [0,2,4,6,7,9,10]:
			b.board[index]=b.new_unit(7 if index==4 else 6)
			b.board[index].cd=.6
		b.attack(1,b.board[1],off)
		var remaining:=.46 if star==1 else .37
		expect(is_equal_approx(b.board[9].cd,remaining) and is_equal_approx(b.board[10].cd,remaining),"adjacent tempo")
		expect(b.board[4].cd==.6 and b.board[0].cd==.6 and is_equal_approx(b.board[7].cd,remaining),"no self amplification or distant buffs")
		b.board[2]=b.new_unit(7,star)
		b.board[3]=b.new_unit(1)
		b.board[3].cd=.4
		b.attack(2,b.board[2],off)
		expect(b.board[3].cd==.4,"adjacency cannot wrap to next row")
		b.board[2]=b.new_unit(8,star)
		b.attack(2,b.board[2],near)
		var before: float=near.hp
		b.strike(near,3,100)
		expect(is_equal_approx(before-near.hp,118.0 if star==1 else 128.0),"raven mark")
		for tick in range(74):
			b.advance_enemy(near)
		before=near.hp
		b.strike(near,3,100)
		expect(is_equal_approx(before-near.hp,100.0) and near.mark==0,"mark expires")
		expect(b.hits_by_kind[6]>0 and b.hits_by_kind[7]>0 and b.hits_by_kind[8]>0 and b.hits_by_kind[C.HERO_SOURCE]==0,"guardian damage")
		b.start()
		b.tactics.energy=100
		b.skill()
		expect(b.hits_by_kind[C.HERO_SOURCE]>0,"independent hero damage")

func rosters() -> Array:
	var result := []
	for mask in range(1<<C.GUARDS.size()):
		var picks: Array=[]
		for i in range(C.GUARDS.size()):
			if mask & (1<<i):
				picks.append(i)
		if picks.size()==6:
			result.append(picks)
	return result

func combinations(teams: Array):
	expect(C.best_affinity([6,7,8,3,4,5],11)==8 and C.best_affinity(C.DEFAULT_LINEUP,11)==2,"forecast respects chosen pool")
	expect(C.GUARDS.size()==C.ELITE.size() and C.HERO_SOURCE==C.GUARDS.size(),"art and scores")
	expect(teams.size()==84,"unique pools")
	for picks in teams:
		var b=Game.new(52,0,0,0,picks)
		expect(b.lineup==picks and b.pair(0,4) and b.board[0].kind==picks[0] and b.board[2].kind==picks[2],"opening")
		b.start()
		b.move(4,0)
		var copy=Book.restore(Book.capture(b))
		expect(copy!=null and copy.lineup==picks and copy.board==b.board,"loadout persists")
		for draw in range(3):
			var ordered=b.bag.duplicate()
			ordered.sort()
			expect(ordered==picks and copy.bag==b.bag,"draw once each, same stream")
			for g in [b,copy]:
				g.bag.clear()
				g.refill()

func benchmark(teams: Array, finale:=false):
	# Rotate the first guard to reduce bias from the order of the catalogue.
	for place in ([3] if finale else [0,3]):
		var cleared:=0
		var perfect:=0
		var playable:=0
		var counts:=[0,0,0,0,0,0,0,0,0]
		for picks in teams:
			var runs:=0
			for n in range(6):
				var order: Array=picks.slice(n)+picks.slice(0,n)
				var b=Game.new(12+n,place,n%3,4 if finale else 0,order)
				var p=Save.new("").p
				if place==3:
					p.leaders.fill(8)
					p.units.fill(6)
					p.research.fill(2)
					p.gear.fill(2)
					p.slots=[1,3]
					p.talent=1
					p.constellations=[2,0,0,1,0,0,2,0,0]
				Save.Growth.prepare(b,p)
				b.record_fx=false
				b.tactics.automatic=true
				b.start()
				for tick in range(7200):
					if b.state=="draft":
						b.choose(0)
					if tick%35==0:
						Pilot.act(b)
					b.tick()
					if b.state in ["won","lost"]:
						break
				if b.state=="won":
					cleared+=1
					perfect+=int(b.gate==b.max_gate)
					runs+=1
					for k in order:
						counts[k]+=1
			if runs==0:
				print("No clear in six openings: ",picks)
			playable+=int(runs>0)
		print("place=",place," finale=",finale," wins=",cleared,"/504 perfect=",perfect," teams winning at least once=",playable,"/84 by guard=",counts," each out of 336")

func _init():
	migration()
	combat()
	var teams:=rosters()
	combinations(teams)
	print("LINEUP ",checks," checks, ",failed," failures")
	if "--simulate" in OS.get_cmdline_user_args():
		benchmark(teams)
	if "--finale" in OS.get_cmdline_user_args():
		benchmark(teams,true)
	quit(int(failed>0))
