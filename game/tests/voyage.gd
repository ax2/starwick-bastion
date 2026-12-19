extends SceneTree

const Game = preload("res://core/battle.gd")
const Save = preload("res://core/profile.gd")
const Book = preload("res://core/checkpoint.gd")
const Pilot = preload("res://tests/player.gd")
const V = Game.Trials.Voyage
const MODE = Game.Trials.Kind.VOYAGE
var checks := 0
var failed := 0

func expect(ok: bool,reason: String):
	checks += 1
	if not ok:
		failed += 1
		push_error(reason)

func start(depth: int,seed_value:=7,hero:=0):
	var b = Game.new(seed_value,0,hero)
	Game.Trials.setup(b,MODE,20222,depth)
	b.record_fx=false
	return b

func empty_wave(b):
	b.foes.clear()
	b.queue.clear()
	b.finish_wave()

func test_run():
	var b = start(2)
	b.start()
	for w in range(1,10):
		expect(b.wave==w and b.region==int((w-1)/3.0) and b.total==9,"sector")
		expect(b.boss_wave()==(w%3==0) and b.queue.has(6+b.region)==b.boss_wave(),"one boss every three waves")
		var token := Book.capture(b)
		var c = Book.restore(token)
		expect(c!=null and c.depth==2 and c.routes==b.routes and Book.capture(c)==token,"restore route data")
		if c==null:
			return
		expect(c.queue==b.queue and c.rate==b.rate and c.region==b.region,"restore threat")
		empty_wave(b)
		empty_wave(c)
		if w%3==1:
			expect(b.state=="route" and b.choices.size()==2 and b.choices==c.choices,"one reproducible choice")
			expect(b.choices[0]<3 and b.choices[1]>=3 and b.choices[1] not in b.routes,"two new islands")
			expect(not V.visit(b,-1) and not V.visit(b,2) and not b.summon(),"route freezes gameplay")
			expect(V.visit(b,1) and not V.visit(b,1) and b.wave==w+1,"only one route")
		elif w%3==2:
			expect(b.state=="draft" and b.choose(0),"perk before boss")
	expect(b.state=="won" and b.routes.size()==3 and b.tactics.earned.size()==3,"finish voyage")

func test_isles():
	for id in range(6):
		var b = start(1)
		b.start()
		b.gate=7
		empty_wave(b)
		b.choices = [id]
		V.visit(b,0)
		var ref = start(1)
		ref.wave=2
		ref.start()
		match id:
			0: expect(b.gate==12 and b.max_gate==14 and b.queue.size()==ref.queue.size()+3,"spring")
			1: expect(b.mana==ref.mana+46 and b.queue.size()==ref.queue.size()+2,"mine")
			2: expect(b.tactics.energy==100 and b.energy_mod>1.34,"moon")
			3: expect(b.power_mod>1.15 and b.rate>ref.rate*1.24,"forge")
			4: expect(b.speed_mod>1.17 and b.spawn(3,1).speed>ref.spawn(3,1).speed*1.19,"storm")
			5:
				expect(b.queue.size()==ref.queue.size()+4,"treasure")
				var p := Save.new("").p
				b.state="lost"
				expect(V.receipt(p,b).bonus==0,"no treasure on lost sector")
				b.wave=4
				expect(V.receipt(p,b).bonus==130,"treasure after boss only")
		b.wave=4
		b.start_wave()
		ref.wave=4
		ref.start_wave()
		expect(V.active(b)==-1 and b.rate==ref.rate and b.queue==ref.queue,"temporary threat ends")
	var breach = start(1)
	breach.wave=3
	breach.start()
	breach.spawn(6,1,999.94)
	breach.tick()
	expect(breach.state=="lost","breach ends voyage")

func test_save():
	var s = Save.new("")
	expect(V.highest(s.p)==1,"new profile")
	expect(not s.update({"charted":66}) and not s.update({"voyage_clear":21}),"invalid record")
	var b = start(3)
	b.state="won"
	expect(not s.settle(b).saved,"cannot skip difficulty")
	for d in range(1,V.MAX_DEPTH+1):
		b = start(d)
		b.wave=9
		b.routes=[0,2,4]
		b.state="won"
		var pay := s.settle(b)
		expect(pay.saved and pay.first and V.highest(s.p)==mini(d+1,V.MAX_DEPTH),"one step per win")
		expect(s.settle(b).is_empty(),"no duplicate")
	var replay = start(1)
	replay.state="won"
	expect(not s.settle(replay).first and s.p.voyage_clear==20 and s.stars()==0,"record independent")
	expect(s.p.charted==21 and s.p.voyage_wins==21 and s.p.voyage_waves==9,"explored islands")
	b = start(1)
	b.start()
	var data = bytes_to_var(Marshalls.base64_to_raw(Book.capture(b)))
	data.routes = [1]
	expect(Book.restore(Book.encode(data))==null,"impossible route length")
	data.wave=5
	data.routes=[3,3]
	expect(Book.restore(Book.encode(data))==null,"duplicate stops")
	data.routes=[3,6]
	expect(Book.restore(Book.encode(data))==null,"invalid island")

func simulate(depth: int,i: int,training: int):
	var b = start(depth,15+i,i%3)
	var p = Save.new("").p
	if training:
		p.units.fill(8 if training==1 else 20)
		p.leaders.fill(10 if training==1 else 30)
		p.research.fill(3 if training==1 else 8)
		p.gear.fill(2 if training==1 else 5)
		p.slots=[1,3]
		p.talent=1
	Save.Growth.prepare(b,p)
	b.tactics.automatic=true
	b.start()
	for frame in range(13500):
		if b.state=="route":
			V.visit(b,i%2)
		if b.state=="draft":
			b.choose(0)
		if frame%35==0:
			Pilot.act(b)
		b.tick()
		if b.state in ["won","lost"]:
			break
	return [int(b.state=="won"),b.wave,b.gate,roundi(b.elapsed)]

func _init():
	test_run()
	test_isles()
	test_save()
	print("VOYAGE ",checks," checks, ",failed," failures")
	if "--simulate" in OS.get_cmdline_user_args():
		for rank in [1,4,8,12,16,20]:
			for training in [0,1,2]:
				var results := [0,0,0,0]
				for i in range(12):
					var stats = simulate(rank,i,training)
					for k in range(4):
						results[k]+=stats[k]
				print("rank=",rank," training=",training," wins=",results[0],"/12 mean wave=%.1f gate=%.1f time=%.1f"%[results[1]/12.0,results[2]/12.0,results[3]/12.0])
	quit(int(failed>0))
