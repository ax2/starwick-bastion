extends SceneTree
const Book=preload("res://core/checkpoint.gd")
const Save=preload("res://core/profile.gd")
const Game=Book.Game
const Teams=Save.Growth
var count:=0
var failed:=0

func expect(ok: bool,why: String):
	count+=1
	if not ok:
		failed+=1
		push_error(why)

func legacy():
	var save=Save.new("")
	var p=save.fresh()
	p.version=4
	p.erase("party")
	p.erase("lineup_b")
	p.erase("lineup_c")
	p.lineup=[7,6,8,0,1,4]
	expect(save.commit(p) and Teams.party(save.p)==p.lineup,"original party")
	expect(save.p.lineup_b==Teams.DEFAULTS[1] and save.p.lineup_c==Teams.DEFAULTS[2],"extra parties")
	expect(not save.update({"party":3}) and save.p.party==0,"bounds")
	expect(not save.update({"lineup_c":[7,0,0,3,2,4]}),"reject invalid bench")
	expect(save.update({"party":1}) and Teams.party(save.p)==Teams.DEFAULTS[1],"activate second")
	expect(save.update({"party":2}) and Teams.party(save.p)==Teams.DEFAULTS[2],"activate third")
	expect(save.update({"party":0}) and Teams.party(save.p)==p.lineup,"first party preserved")
	var b=Game.new(121)
	b.start()
	var data=Book.snapshot(b)
	data.escapes=[1,0,3]
	data.leaks=4
	data.erase("audit")
	var old=Book.restore(Book.encode(data))
	expect(old.audit.partial and old.escapes==[1,0,3] and old.audit.lane_info(2).peak==0,"no invented history")
	var copy=Book.restore(Book.capture(old))
	expect(copy.audit.partial and copy.audit.hits==old.audit.hits,"legacy flag survives")
	for bad in [null,{},{"hits":[],"partial":false,"spells":0}, {"partial":3,"hits":old.audit.hits,"spells":2}, {"partial":false,"hits":old.audit.hits,"spells":-1}]:
		data.audit=bad
		expect(Book.restore(Book.encode(data))==null,"bad report rejected")
	data.audit=old.audit.snapshot()
	data.audit.hits[1]=-6
	expect(Book.restore(Book.encode(data))==null,"negative damage")

func breach(lane: int,k: int,gate: int,trial: int) -> Game:
	var g=Game.new(730)
	Game.Trials.setup(g,trial,324)
	g.start()
	g.board.fill(null)
	g.gate=gate
	g.spawn(k,lane,999.9)
	g.tick()
	return g

func damage():
	for lane in range(3):
		for k in range(Game.C.FOES.size()):
			var b=breach(lane,k,12,0)
			var d=b.audit.lane_info(lane)
			expect(d.foe==k and d.loss==Game.C.FOES[k].hit and d.peak==12-b.gate,"actual loss")
			expect(b.audit.lane_info((lane+1)%3).loss==0 and b.audit.spells==0,"lane separation")
			var help=b.audit.suggestion(b.lineup)
			expect(help.guard==Game.C.FOES[k].weak and help.title.contains(Game.C.FOES[k].name),"specific advice")
			b=breach(lane,k,1,0)
			expect(b.state=="lost" and b.audit.lane_info(lane).loss==1,"no overkill")
	var multi=Game.new(5)
	multi.audit.breach(2,0,3)
	multi.audit.breach(1,1,2)
	multi.audit.breach(1,2,2)
	expect(multi.audit.suggestion(multi.lineup).lane==1,"sum damage by lane first")
	expect(multi.audit.suggestion(multi.lineup,2).lane==2,"inspect different lane")
	expect(multi.audit.suggestion(multi.lineup,0).guard<0,"no imaginary leaks")
	var rush=breach(0,6,12,Game.Trials.Kind.RUSH)
	expect(rush.gate==0 and rush.audit.lane_info(0).loss==12,"boss instant defeat")
	for k in range(6,10):
		var g=Game.new(332,k-6)
		g.start()
		var boss=g.spawn(k,1,500)
		g.cast_lane=0
		g.cast_left=.001
		g.boss_action(boss)
		expect(g.audit.spells==g.max_gate-g.gate and g.audit.spells>0,"magic counted")
		expect(g.audit.suggestion(g.lineup).guard==-1 and g.audit.lane_info(0).loss==0,"spells separate")
		g.gate=g.max_gate
		g.foes.clear()
		g.audit.breach(2,11,4)
		var loaded=Book.restore(Book.capture(g))
		expect(loaded.audit.snapshot()==g.audit.snapshot() and loaded.gate==g.max_gate,"healing preserves stats")
		expect(loaded.audit.suggestion([0,1,3,4,5,6]).detail.contains("候补"),"counter available")
		expect(loaded.audit.suggestion(g.lineup).detail.contains("右路"),"reposition in active party")

func _init():
	legacy()
	damage()
	print("DEFENSE ",count," checks, ",failed," failures")
	quit(int(failed>0))
