extends SceneTree
const Game=preload("res://core/battle.gd")
const Book=preload("res://core/checkpoint.gd")
const Growth=preload("res://core/growth.gd")
const C=Game.C
var checks:=0
var failures:=0

func expect(ok: bool, message: String):
	checks+=1
	if not ok:
		failures+=1
		push_error(message)

func legacy():
	var b=Game.new(27)
	b.start()
	var snap:=Book.snapshot(b)
	snap.reactions=[3,4,5,9]
	var loaded=Book.restore(Book.encode(snap))
	expect(loaded!=null and loaded.reactions==[3,4,5,9,0,0,0,0],"preserve previous counters")
	loaded.reactions[6]=67
	var again=Book.restore(Book.capture(loaded))
	expect(again!=null and again.reactions==loaded.reactions,"all counters roundtrip")
	for bad in [null,0,[0,-1,0,1],[1,1,1.5,1],[0,0,0,0,0],[1,2,3,4,5,6,7],[0,0,0,0,1,3,1_000_000_001,1]]:
		snap.reactions=bad
		expect(Book.restore(Book.encode(snap))==null,"invalid reaction record")

func formations():
	for mask in range(1<<C.GUARDS.size()):
		var team:=[]
		for k in range(C.GUARDS.size()):
			if mask & (1<<k):
				team.append(k)
		if team.size()!=6:
			continue
		for who in [0,1,2,3]:
			var hero:int=0 if who==3 else who
			var result:=C.active_links(team,hero,who==3)
			var expected:=[]
			for i in range(C.REACTIONS.size()):
				var pair=C.REACTIONS[i]
				var uses_skill: bool=(who==1 and i in [0,2]) or (who==3 and i in [3,7])
				if pair[2] in team and (pair[1] in team or uses_skill):
					expected.append(i)
			expect(result==expected,"formation branches %d/%d"%[mask,who])
	for party in range(3):
		expect(C.active_links(Growth.DEFAULTS[party],0).size()==[4,4,5][party],"preset link count")
	expect(C.primer(3,[0,1,2,3,5,7],0,true)==C.HERO_SOURCE,"armor from sunmark")
	expect(C.primer(3,[0,1,2,3,5,7],0,false)==-1,"must actually have sunmark")
	expect(C.primer(0,[0,1,3,4,5,7],1,false)==C.HERO_SOURCE,"hero chills")
	expect(C.primer(0,C.DEFAULT_LINEUP,1,false)==2,"prefer playable guard")

func chains():
	for id in range(C.REACTIONS.size()):
		var b=Game.new(7)
		b.rate=400
		var f=b.spawn(0,0,780)
		var pair=C.REACTIONS[id]
		b.board[0]=b.new_unit(pair[1])
		b.board[3]=b.new_unit(pair[2])
		b.attack(0,b.board[0],f)
		b.attack(3,b.board[3],f)
		expect(b.reactions[id]==1 and b.reactions.count(1)==1,pair[0]+" strikes in order")
		expect(b.events.filter(func(e):return e.type=="reaction").size()==1,"one animation")
		b.attack(0,b.board[0],f)
		b.attack(3,b.board[3],f)
		expect(b.reactions[id]==1,"shared cooldown")
		b=Game.new(7)
		b.rate=400
		var first=b.spawn(0,0,880)
		var second=b.spawn(0,1,280)
		b.board[0]=b.new_unit(pair[1])
		b.board[1]=b.new_unit(pair[2])
		b.attack(0,b.board[0],first)
		b.attack(1,b.board[1],second)
		expect(b.reactions[id]==0,"cannot combine separate targets")
		b=Game.new(7)
		b.rate=400
		f=b.spawn(0,0,780)
		b.board[0]=b.new_unit(pair[1])
		b.board[3]=b.new_unit(pair[2])
		b.attack(3,b.board[3],f)
		b.attack(0,b.board[0],f)
		expect(b.reactions[id]==0,"cannot reverse order")

func special_effects():
	var b=Game.new(7)
	b.rate=200
	var f=b.spawn(0,0,720)
	b.strike(f,5,10)
	f.venom=.3
	var prior:float=f.hp
	b.strike(f,8,10)
	expect(is_equal_approx(f.venom,2.5) and is_equal_approx(prior-f.hp,8.8+6.5+9.6),"venom renewed + burst")
	b=Game.new(8)
	f=b.spawn(0,0,445)
	f.mark=1.0
	f.exposed=.18
	prior=f.hp
	b.strike(f,6,1)
	var high:float=prior-f.hp
	f.hp=f.full*.34
	f.combo=0.0
	prior=f.hp
	b.strike(f,6,1)
	expect(is_equal_approx(prior-f.hp-high,.55) and f.mark>0,"execute marked enemies")
	f.hp=0
	f.combo=0
	b.strike(f,6,2)
	expect(b.reactions[4]==2,"no posthumous trigger")
	b=Game.new(8)
	b.rate=100
	f=b.spawn(0,0,70)
	b.strike(f,1,1)
	b.strike(f,4,1)
	b.tactics.charge=.6
	b.strike(f,7,1)
	expect(f.p==0 and b.reactions[7]==1 and b.reactions[6]==0,"repel once, clamp track, priority over energy")
	f.combo=0
	f.p=500
	b.strike(f,7,1)
	expect(f.p==500 and b.reactions[7]==1 and b.reactions[6]==1,"no permanent stall")
	expect(is_equal_approx(b.tactics.energy,33.2),"oaths scale energy")
	b.tactics.energy=99.5
	f.combo=0
	b.strike(f,7,1)
	expect(b.tactics.energy==100.0,"energy cap")
	for k in range(C.FOES.size()):
		if not C.boss(k):
			continue
		var boss=b.spawn(k,1,588)
		b.strike(boss,4,1)
		prior=boss.hp
		b.strike(boss,7,1)
		expect(boss.p==588 and prior-boss.hp>2 and boss.repelled,"boss takes heavy hit instead")
		prior=boss.hp
		boss.combo=0
		b.strike(boss,7,1)
		expect(prior-boss.hp<2,"only once per boss")
	b=Game.new(9)
	b.start()
	f=b.spawn(6,1,780)
	b.sigils=[0,0,2]
	b.tactics.level=20
	b.tactics.energy=100
	expect(b.skill() and f.hp>0,"skill hits a surviving target")
	b.strike(f,7,10)
	expect(b.reactions[7]==1,"sunmark and song work in battle")
	b=Game.new(9,0,1)
	b.start()
	f=b.spawn(6,1,780)
	b.tactics.energy=100
	expect(b.skill() and f.hp>0,"skill hits a surviving target")
	b.strike(f,4,10)
	expect(b.reactions[0]==1,"lunar ultimate triggers shatter")

func _init():
	legacy()
	formations()
	chains()
	special_effects()
	print("LINKS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
