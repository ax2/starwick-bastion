extends SceneTree

const Book=preload("res://core/checkpoint.gd")
const Save=preload("res://core/profile.gd")
const G=Book.Game
const M=G.Marks
var checks:=0
var failed:=0

func expect(ok: bool,why: String):
	checks+=1
	if not ok:
		failed+=1
		push_error(why)

func wallet():
	var s=Save.new("")
	var p=s.fresh()
	p.version=6
	p.stars[0]=2
	p.honors[0]=19
	p.erase("marks")
	expect(s.commit(p) and s.p.marks==M.blank() and Save.Pacts.total(s.p.honors)==3,"preserve earned seals")
	var v:=M.blank()
	v[4]=2
	expect(s.update({"marks":v}),"exact three")
	v[8]=1
	expect(not s.update({"marks":v}) and s.p.marks[8]==0,"cannot overspend")
	var draft:=M.blank()
	for id in range(10):
		for n in range(1,4):
			var cost:=M.expense(draft)
			expect(not M.change(draft,id,true,cost+n-1) and M.expense(draft)==cost,"one short")
			expect(M.change(draft,id,true,cost+n) and M.expense(draft)==cost+n and draft[id]==n,"purchase")
			expect(M.description(id,n).length()>4 and M.bonus(draft,id)>0,"effect displayed")
		expect(not M.change(draft,id,true,60),"cap")
	expect(M.expense(draft)==60,"all 60 used")
	s.p.stars.fill(3)
	s.p.honors.fill(7)
	expect(s.update({"marks":draft}),"save full album")
	for id in range(10):
		for n in range(3,0,-1):
			var current:=M.expense(draft)
			expect(M.change(draft,id,false,60) and M.expense(draft)==current-n,"full rank refund")
		expect(not M.change(draft,id,false,60),"minimum")
	expect(M.expense(draft)==0,"all returned")
	var b=G.new(4)
	Save.Growth.prepare(b,s.p)
	b.start()
	expect(b.marks.count(3)==10,"full setup")
	var copy=Book.restore(Book.capture(b))
	expect(copy!=null and copy.marks.count(3)==10,"checkpoint")
	var old=Book.snapshot(b)
	old.erase("marks")
	expect(Book.restore(Book.encode(old)).marks==M.blank(),"pre-upgrade checkpoint")
	for bad in [[0,0,0],null,[],[4,0,0,0,0,0,0,0,0,0],[0,-1,0,0,0,0,0,0,0,0]]:
		old.marks=bad
		expect(not s.update({"marks":bad}) and Book.restore(Book.encode(old))==null,"invalid setup")
	old=Book.snapshot(b)
	old.kind=G.Trials.Kind.DAILY
	expect(Book.restore(Book.encode(old))==null,"daily cannot have upgrades")

func hit(id: int,rank: int,star: int):
	var b=G.new(8)
	b.rate=1000
	b.marks[id]=rank
	var a=b.spawn(0,0,820)
	var other=b.spawn(0,0,610)
	b.board[0]=b.new_unit(id,star)
	b.board[9]=b.new_unit(1)
	b.board[9].cd=1.0
	if id==0:
		b.board[0].casts=3
	b.attack(0,b.board[0],a)
	match id:
		0: return a.full-a.hp
		1: return a.fire
		2: return a.chill
		3,6: return other.full-other.hp
		4: return a.armor
		5: return a.poison
		7: return 1.0-b.board[9].cd
		8: return a.mark
	return -1.0

func mechanics():
	for star in [1,3,5]:
		for k in range(9):
			var neutral: float=hit(k,0,star)
			expect(neutral>0,"normal effect")
			for rank in range(1,4):
				var buff: float=M.DATA[k][2][rank]
				var predicted: float=neutral*(1.0+buff*.01) if k in [0,1,3,5,6] else neutral+buff
				var actual: float=hit(k,rank,star)
				expect(is_equal_approx(actual,predicted),"enhanced guard %d rank %d star %d"%[k,rank,star])
	var b=G.new(8)
	b.rate=100
	b.marks[0]=3
	var f=b.spawn(0,0,800)
	for n in range(1,9):
		b.attack(0,b.board[0],f)
		expect(b.events.filter(func(e): return e.type=="echo").size()==floori(n/4.0),"every fourth arrow")
	f.armor=3.5
	b.strike(f,4,1)
	expect(f.armor==3.5,"longer hero armor timer retained")
	for rank in range(4):
		b=G.new(57)
		b.marks[M.KEEP]=rank
		b.start()
		expect(b.mana==36,"no initial payment")
		b.advance_wave()
		expect(b.mana==46+rank,"one award per next wave")
		var copy=Book.restore(Book.capture(b))
		expect(copy.mana==b.mana,"resume cannot multiply income")
		copy.advance_wave()
		expect(copy.mana==56+rank*2,"post-resume payout")

func _init():
	wallet()
	mechanics()
	print("ENGRAVINGS ",checks," checks, ",failed," failures")
	quit(int(failed>0))
