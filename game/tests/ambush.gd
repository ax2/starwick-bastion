extends SceneTree

const Game=preload("res://core/battle.gd")
const Save=preload("res://core/profile.gd")
const Pilot=preload("res://tests/player.gd")
const Book=preload("res://core/checkpoint.gd")
const A=Game.Ambush
var checks:=0
var failed:=0

func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)

func seal_or_act(g):
	if g.ambush.active():
		for slot in range(g.board.size()):
			if g.ramp.lane(slot)==g.ambush.lane:
				for other in range(g.board.size()):
					if g.pair(slot,other):
						g.move(other,slot)
						return
	Pilot.act(g)

# Both policies choose the same first blessing, play one action every 37
# ticks and use automatic hero skills. Neither sees future summons or lanes.
func play(step:int,team:int,hero:int,seed_id:int,rank:int,respond:bool):
	var g=Game.new(seed_id,3,hero,step,Save.Growth.DEFAULTS[team])
	g.record_fx=false
	var p=Save.new("").p
	if rank>0:
		p.leaders.fill(8)
		p.units.fill(6)
		p.research.fill(2)
		p.gear.fill(2)
		p.slots=[1,3]
		p.talent=1
		p.constellations=[2,0,0,1,0,0,2,0,0]
	Save.Growth.prepare(g,p)
	g.tactics.automatic=true
	g.start()
	for n in range(7200):
		if g.state=="draft":
			g.choose(0)
		if g.state!="live":
			return g
		if n%37==0:
			if respond:
				seal_or_act(g)
			else:
				Pilot.act(g)
		g.tick()
	expect(false,"combat timeout")
	return g

func sample(step:int,rank:int,respond:bool):
	var wins:=[0,0,0]
	var perfect:=0
	var hp:=0
	var leaks:=0
	var sealed:=0
	var opened:=0
	var merges:=0
	for team in range(3):
		for hero in range(3):
			for seed_id in range(1,8):
				var g=play(step,team,hero,seed_id,rank,respond)
				wins[team]+=int(g.state=="won")
				perfect+=int(g.state=="won" and g.leaks==0)
				hp+=g.gate
				leaks+=g.leaks
				sealed+=g.ambush.sealed
				opened+=g.ambush.opened
				merges+=g.merges
	print("4-%d tier=%d respond=%s wins=%d/63 teams=%s flawless=%d mean_gate=%.2f leaks=%.2f sealed=%d raid=%d merges=%.2f"%[step+1,rank,respond,wins[0]+wins[1]+wins[2],wins,perfect,hp/63.0,leaks/63.0,sealed,opened,merges/63.0])

func steps(g,n:int):
	for i in range(n):
		g.tick()

func schedule():
	for mission in range(20):
		for wave in range(1,6):
			var g=Game.new(42,Game.Campaign.region(mission),0,mission%5)
			g.wave=wave
			g.start()
			var on:=mission>=17 and wave<5 and not (mission==17 and wave==1)
			expect((g.ambush.group>=0)==on,"story %d/%d"%[mission,wave])
			expect((g.ambush.ticks>0)==on,"story timer")
			if on:
				expect(g.ambush.lane==(mission-17+wave)%3,"rotating lane")
	for mode in range(1,5):
		var last:int=[0,62,3,5,9][mode]
		for wave in range(1,last+1):
			var g=Game.new(42)
			g.Trials.setup(g,mode,900)
			g.wave=wave
			g.start()
			var on:=mode==1 and (wave-1)%20 in [15,16,17,18]
			expect((g.ambush.group>=0)==on,"trial %d/%d"%[mode,wave])
			if on:
				expect(g.ambush.group==(1 if wave<20 else 2),"endless raid size")

func clock_and_reward():
	var g=Game.new(42,3,0,4)
	g.oaths=Game.Pacts.SEAL
	g.start()
	steps(g,A.DELAY-1)
	expect(not g.ambush.active() and g.ambush.seconds()==0,"no early opening")
	g.tick()
	expect(g.ambush.warns(0) and g.ambush.seconds()==4.5,"window start")
	expect(g.events.filter(func(e): return e.type=="rift").size()==1,"one alert")
	var at:int=g.mana
	expect(g.move(4,0) and g.ambush.sealed==1 and g.mana==at+12,"first tick seal")
	expect(g.blocked[0]==0 and not g.ambush.active(),"remove both hazards")
	expect(g.events.filter(func(e): return e.type=="sealed").size()==1,"one seal")
	g.board[4]=g.new_unit(g.lineup[0],2)
	g.move(4,0)
	expect(g.ambush.sealed==1 and g.mana==at+12,"no repeated reward")
	steps(g,A.WINDOW+2)
	expect(g.ambush.opened==0,"no reinforcements after seal")
	g=Game.new(42,3,0,4)
	g.start()
	steps(g,A.DELAY)
	expect(g.move(4,1) and g.ambush.active(),"swap")
	expect(g.move(1,4) and g.move(0,4) and g.ambush.active(),"destination only")
	steps(g,A.WINDOW-1)
	expect(g.ambush.active() and g.ambush.seconds()==.1,"last tick")
	g.board[9]=g.new_unit(g.lineup[0],2)
	expect(g.move(4,9) and not g.ambush.active() and g.ambush.sealed==1,"last tick other column")
	g.tick()
	expect(g.ambush.opened==0,"no race at expiry")
	g=Game.new(42,3,2,3)
	g.mana=1000
	for j in range(12):
		expect(g.expand(j%6),"build")
	g.start()
	steps(g,A.DELAY)
	expect(g.ambush.warns(2),"right")
	at=g.mana
	expect(g.move(0,23) and g.ambush.active(),"moving to empty is not merging")
	expect(g.move(4,23) and g.board[23].star==2 and g.mana==at+12+3,"last slot and hero overlap")
	for step in range(2,5):
		var b=Game.new(10,3,0,step)
		b.wave=2
		b.start()
		b.queue.clear()
		b.board.fill(null)
		steps(b,A.DELAY+A.WINDOW-1)
		var lane:int=b.ambush.lane
		expect(b.wave==2 and b.state=="live" and b.foes.is_empty(),"hold last empty wave")
		var rng_state:int=b.rng.state
		b.tick()
		var n:=step
		expect(b.ambush.opened==1 and b.foes.size()==n and b.ambush.lane==-1,"spawn count")
		for i in range(n):
			var f=b.foes[i]
			expect(f.lane==lane and f.kind==A.GROUPS[n-2][i] and f.p>A.ENTRY-i*74,"correct spawn")
		expect(b.events.filter(func(e): return e.type=="raid").size()==1 and b.rng.state==rng_state,"raid is deterministic")
		b.board[0]=b.new_unit(b.lineup[0])
		b.board[4]=b.new_unit(b.lineup[0])
		at=b.mana
		b.move(4,0)
		expect(b.ambush.sealed==0 and b.mana==at,"no late reward")

func checkpoints():
	for step in [2,3,4]:
		var g=Game.new(42,3,0,step)
		g.wave=4
		g.ambush.sealed=1
		g.ambush.opened=1
		g.start()
		var r=Book.restore(Book.capture(g))
		expect(r!=null and r.ambush.snapshot()==[1,1,0] and r.ambush.lane==g.ambush.lane,"round trip")
		steps(g,190)
		steps(r,190)
		expect(g.foes==r.foes and g.ambush.opened==2 and r.ambush.opened==2,"resume determinism")
		var raw=Book.snapshot(Game.new(31,3,0,step))
		raw.erase("ambush")
		var legacy=Book.restore(Book.encode(raw))
		expect(legacy.ambush.classic and legacy.contract[2]==A.CLASSIC_HP[step-2],"legacy hp")
		legacy.wave=3
		legacy.start_wave()
		var again=Book.restore(Book.capture(legacy))
		expect(again.ambush.ticks==0 and again.ambush.classic and again.rate==legacy.rate,"legacy on following saves")
		expect(Game.Campaign.LEVELS[15+step][2]!=legacy.contract[2],"classic keeps catalog immutable")
	var raw=Book.snapshot(Game.new(50,3,0,2))
	raw.wave=2
	for value in [[1,0,0],[0,1,1],[0,0,2],[],null,[1,1,-1],["bad",0,0]]:
		raw.ambush=value
		expect(Book.restore(Book.encode(raw))==null,"malformed progress")
	raw.kind=1
	raw.mission=0
	for w in [1,15,16,17,18,19,20,21,36,37,40,56]:
		var n:=0
		for w0 in range(1,w):
			n+=int((w0-1)%20 in [15,16,17,18])
		raw.wave=w
		raw.ambush=[n,0,0]
		expect(Book.valid(raw),"endless upper limit")
		raw.ambush[1]=1
		expect(not Book.valid(raw),"impossible endless counters")

func controls():
	var app=load("res://main.tscn").instantiate()
	app.save_file=""
	root.add_child(app)
	app.set_process(false)
	app.audio.enabled=false
	app.audio.music_on=false
	app.new_battle()
	var g=Game.new(42,3,0,4)
	app.game=g
	app.dispatch("start")
	steps(g,A.DELAY)
	app._process(.01)
	expect(g.ambush.active() and app.seal_target(0) and not app.seal_target(4),"guide")
	for command in ["pause","rampart"]:
		app.dispatch(command)
		for j in range(60):
			app._process(.10)
		expect(g.ambush.ticks==135,"pause timer "+command)
		app.dispatch("back")
	app.dispatch("fold")
	expect(app.folded and app.slot_at(app.rowpos(0))==-1 and g.ambush.active(),"folded")
	app.dispatch("open_front")
	expect(app.hover_copy(4,0)[1]=="封印左路 +12","target preview")
	expect(app.hover_copy(0,4)[1]=="冲击中路","ordinary preview")
	var pos:Vector2=app.rowpos(0)
	app.pointer_action(app.rowpos(4),1,1)
	app.pointer_action(pos,1,0)
	expect(g.ambush.active() and app.dragging and app.seal_target(0),"preview not commit")
	app.pointer_action(pos,1,-1)
	app._process(.05)
	expect(g.ambush.sealed==1 and g.merges==1 and app.fx.any(func(e):return e.type=="sealed"),"touch seal")
	app.dispatch("pause")
	app.dispatch("report")
	app.dispatch("report_tab2")
	expect(app.modal=="report" and app.report_page==2,"report")
	app.queue_free()

func _initialize():
	run.call_deferred()

func run():
	schedule()
	clock_and_reward()
	checkpoints()
	controls()
	if "--simulate" in OS.get_cmdline_user_args():
		for rank in [0,1]:
			for step in [2,3,4]:
				for respond in [false,true]:
					sample(step,rank,respond)
	print("AMBUSH ",checks," checks, ",failed," failures")
	quit(int(failed>0))
