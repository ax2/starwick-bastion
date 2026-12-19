extends SceneTree

const Game=preload("res://core/battle.gd")
const Save=preload("res://core/profile.gd")
const Book=preload("res://core/checkpoint.gd")
const Bot=preload("res://tests/player.gd")
const O=Game.Pacts
var checks:=0
var failed:=0

func expect(ok: bool,why: String):
	checks+=1
	if not ok:
		push_error(why)
		failed+=1

func verify_all():
	var save=Save.new("")
	var p=save.fresh()
	p.erase("honors")
	p.version=5
	p.stars[0]=2
	expect(save.commit(p) and save.p.stars[0]==2 and O.total(save.p.honors)==0,"legacy defaults")
	p=save.p.duplicate(true)
	p.honors[1]=1
	expect(not save.commit(p),"uncleared record")
	for bad in [15,64,255,-1]:
		p=save.p.duplicate(true)
		p.honors[0]=bad
		expect(not save.commit(p) and not O.valid(bad),"illegal mask")
	var entries:=0
	for mask in range(1,64):
		if not O.valid(mask):
			continue
		entries+=1
		for level in range(20):
			var g=Game.new(827,floori(level/5.0),0,level%5)
			g.oaths=mask
			g.start()
			var restored=Book.restore(Book.capture(g))
			expect(restored!=null and restored.oaths==mask and restored.queue==g.queue and restored.rate==g.rate and restored.blocked==g.blocked and restored.tactics.charge==g.tactics.charge,"all level and mask combinations")
	expect(entries==41 and O.tier(63)==6 and O.tier(0)==0 and O.tier(38)==3,"combination count")
	var g=Game.new(51)
	g.start()
	var record=Book.snapshot(g)
	record.erase("oaths")
	expect(Book.restore(Book.encode(record)).oaths==0,"pre-oath checkpoint")
	record.oaths=15
	expect(Book.restore(Book.encode(record))==null,"reject four")
	record.oaths=1
	record.kind=Game.Trials.Kind.RUSH
	expect(Book.restore(Book.encode(record))==null,"no trial masks")

func mechanics():
	var b=Game.new(6)
	b.oaths=O.PLATE|O.SEAL|O.SCARCITY
	b.start()
	expect(b.price()==13 and b.blocked==[6.0,0.0,0.0] and is_equal_approx(b.rate,O.SCALE[3]),"pricing and seal")
	b.move(4,0)
	expect(b.blocked[0]==0,"merge releases seal")
	for i in range(19):
		b.tick()
	expect(b.foes.size()==2 and b.foes[1].shell==2 and b.foes[0].shell==0,"armor")
	b.foes.clear()
	b.advance_wave()
	expect(b.blocked[1]==6 and b.blocked[0]==0,"rotate")
	for rank in [1,5]:
		var pair:=[]
		for mask in [0,O.LONELY]:
			b=Game.new(6)
			b.oaths=mask
			b.start()
			b.rate=1000
			var f=b.spawn(0,1,770)
			b.board[0].star=rank
			b.attack(0,b.board[0],f)
			pair.append(f.full-f.hp)
		expect(is_equal_approx(pair[1],pair[0]*(.5 if rank==1 else 1.0)),"support rank")
	b=Game.new(18)
	b.oaths=O.ECLIPSE|O.RUIN
	b.tactics.add_energy(10)
	b.start()
	b.tactics.add_energy(10)
	expect(b.tactics.energy==48,"opening charge excluded")
	b.board.fill(null)
	b.spawn(0,1,999.9)
	b.tick()
	expect(b.gate==10 and b.audit.lane_info(1).loss==2,"increased breakthrough")

func settle():
	var s=Save.new("")
	var b=Game.new(66)
	b.oaths=1
	b.state="won"
	expect(not s.settle(b).saved and not b.reward_claimed,"locked")
	s.p.stars.fill(1)
	for level in range(20):
		var before:=O.total(s.p.honors)
		for mask in [O.SEAL,7,O.LONELY,56]:
			b=Game.new(7,floori(level/5.0),2,level%5)
			b.oaths=mask
			b.state="won"
			var receipt=s.settle(b)
			expect(receipt.saved and s.p.stars[level]==1 and receipt.gold==(145 if mask==O.SEAL else (275 if mask==7 else (65 if mask==O.LONELY else 115))),"incremental reward")
			expect(s.settle(b).is_empty(),"no double receipt")
		expect(s.p.honors[level]==7 and O.total(s.p.honors)==before+3,"record retained")
	expect(O.total(s.p.honors)==60 and s.stars()==20,"independent cap")
	var loss=Game.new(99)
	loss.oaths=2
	loss.state="lost"
	expect(s.settle(loss).gold==0 and O.total(s.p.honors)==60,"loss no reward")

func run_trial(mission: int,rank: int,mask: int,n: int,with_marks:=false) -> Array:
	var b=Game.new(65+n,floori(mission/5.0),n%3,mission%5)
	var p=Save.new("").p
	if rank:
		p.leaders.fill(8 if rank==1 else 30)
		p.units.fill(6 if rank==1 else 20)
		p.research.fill(2 if rank==1 else 8)
		p.gear.fill(2 if rank==1 else 5)
		p.slots=[1,3]
		p.talent=1
		p.constellations=[2,0,0,1,0,0,2,0,0] if rank==1 else [2,2,2,2,2,1,2,2,1]
	if with_marks:
		p.stars.fill(3)
		p.honors.fill(7)
		p.honors[19]=0
		p.marks.fill(3)
		p.marks[Game.Marks.KEEP]=2
	Save.Growth.prepare(b,p)
	b.record_fx=false
	b.oaths=mask
	b.tactics.automatic=true
	b.start()
	for tick in range(7300):
		if b.state=="draft":
			b.choose(0)
		if tick%35==0:
			Bot.act(b)
		b.tick()
		if b.state in ["lost","won"]:
			break
	return [int(b.state=="won"),int(b.gate==b.max_gate),b.wave]

func simulate():
	for info in [[0,0],[4,1],[15,1],[19,1],[19,2]]:
		var report:=[]
		for mask in [0,1,2,4,8,16,32,3,24,7,56,21,42]:
			var count:=0
			for n in range(9):
				count+=run_trial(info[0],info[1],mask,n)[0]
			report.append([mask,count])
		print("mission=",info[0]," training=",info[1]," [mask,wins/9]=",report)

func _init():
	verify_all()
	mechanics()
	settle()
	print("OATHS ",checks," checks, ",failed," failures")
	if "--simulate" in OS.get_cmdline_user_args():
		simulate()
	if "--engraved" in OS.get_cmdline_user_args():
		for rank in [1,2]:
			for marked in [false,true]:
				for mask in [0,1,7,21,42,56]:
					var cleared:=0
					var perfect:=0
					for n in range(12):
						var row=run_trial(19,rank,mask,n,marked)
						cleared+=row[0]
						perfect+=row[1]
					print("tier=",rank," engraved=",marked," mask=",mask," wins=",cleared,"/12 perfect=",perfect)
	quit(int(failed>0))
