extends SceneTree
const Game = preload("res://core/battle.gd")
const Trials = preload("res://core/trials.gd")
const Save = preload("res://core/profile.gd")
const Bot = preload("res://tests/player.gd")
var checks := 0
var failed := 0

func expect(ok: bool,label: String):
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func _init():
	var s = Save.new("")
	var b = Game.new(89)
	Trials.setup(b,1,9)
	b.start()
	expect(b.total==0 and not b.withdraw(),"real endless start")
	b.wave=5
	b.start_wave()
	expect(b.queue.has(6),"first boss")
	b.finish_wave()
	expect(b.wave==6 and b.region==1,"rotate region")
	b.wave=10000
	b.start_wave()
	expect(b.queue.size()<=32 and b.rate>0 and is_finite(b.rate),"wave ten thousand bounded queue")
	b.wave=8
	expect(b.withdraw(),"retreat")
	s.settle(b)
	expect(s.p.best==7 and s.stars()==0 and s.settle(b).is_empty(),"endless result")
	b = Game.new(9)
	Trials.setup(b,2,9)
	b.start()
	b.spawn(6,0,999.99)
	b.tick()
	expect(b.state=="lost","rush breach")
	for i in range(2):
		b = Game.new(23)
		Trials.setup(b,2,9)
		b.elapsed=55+i
		b.state="won"
		s.settle(b)
	expect(s.p.rush_wins==2 and s.p.rush_ms==55000 and s.stars()==0,"rush best")
	for i in range(3):
		b = Game.new(23)
		Trials.setup(b,3,777+(1 if i==2 else 0))
		b.state="won"
		var receipt = s.settle(b)
		expect(receipt.first==(i!=1) and s.stars()==0,"daily rewards separate from campaign")
	print("TRIALS ",checks," checks, ",failed," failures")
	if "--simulate" in OS.get_cmdline_user_args():
		for kind in [1,2,3]:
			var stats := []
			for i in range(12):
				stats.append(run(kind,i))
			print("mode=",kind," results=",stats)
	quit(int(failed>0))

func run(kind: int, i: int):
	var day := 21000+i
	var b = Game.new(day*479+19,day%3 if kind==3 else 0,i%3)
	Trials.setup(b,kind,day)
	b.record_fx=false
	b.tactics.automatic=true
	b.start()
	for frame in range(30*1200):
		if b.state=="draft":
			b.choose(0)
		if frame%32==0:
			Bot.act(b)
		b.tick()
		if b.state in ["won","lost"]:
			break
	return [b.state,b.wave,b.gate,b.kills,roundi(b.elapsed)]
