extends SceneTree
const Sim = preload("res://core/battle.gd")
var checked := 0
var broken := 0

func expect(ok: bool,reason: String):
	checked += 1
	if not ok:
		push_error(reason)
		broken += 1

func _init():
	var b = Sim.new(2)
	var first = b.board[0]
	expect(not b.move(-1,0) and not b.move(1,b.board.size()),"reject invalid slots")
	expect(not b.summon(0) and b.mana==36,"occupied summon must be free")
	expect(b.move(0,2) and b.board[2]==first,"swap")
	expect(b.move(2,8) and b.board[2]==null,"move")
	expect(b.pair(8,4) and not b.pair(4,4),"distinct equal slots")
	var target = b.spawn(0,1)
	var other = b.spawn(0,0)
	expect(b.move(8,4) and b.board[4].star==2 and b.board[8]==null,"merge destination")
	expect(target.hp<=0 and other.hp==other.full and b.kills==1,"column pulse")
	b.board[0] = b.new_unit(1,5)
	b.board[1] = b.new_unit(1,5)
	expect(not b.pair(0,1),"rank cap")
	b.mana = 500
	while b.summon():
		pass
	var cost = b.mana
	expect(not b.summon() and cost==b.mana,"full board")
	var amount = b.refund(0)
	expect(b.sell(0) and b.mana==amount+cost,"refund")
	for i in range(b.board.size()-1):
		b.sell(i)
	expect(not b.sell(b.board.size()-1),"last guard")
	b.mana = 0
	expect(not b.summon(),"no spending below zero")
	b = Sim.new(2)
	var enemy = b.spawn(3,0)
	b.strike(enemy,0,10)
	var vs_armor = enemy.full-enemy.hp
	enemy.hp = enemy.full
	b.strike(enemy,4,10)
	expect(enemy.full-enemy.hp>vs_armor*3,"counter damage")
	var bat = b.spawn(2,1)
	b.strike(bat,0,10)
	expect(bat.full-bat.hp>=21.9,"anti air")
	var wolf = b.spawn(1,1)
	b.strike(wolf,2,1)
	b.advance_enemy(wolf)
	expect(wolf.p<3 and wolf.chill>1,"slow")
	b.start()
	b.gate = 1
	b.spawn(3,1,999.99)
	b.tick()
	expect(b.state=="lost" and b.gate==0,"loss")
	var end_time = b.elapsed
	b.tick()
	expect(not b.summon() and not b.move(0,1) and b.elapsed==end_time,"end state immutable")
	b = Sim.new(2)
	b.start()
	b.wave = b.total
	b.queue.clear()
	b.tick()
	expect(b.state=="won","final wave ends")
	for i in range(4):
		var reaction = Sim.C.REACTIONS[i]
		b = Sim.new(7)
		var dummy = b.spawn(3,1)
		b.strike(dummy,reaction[1],2)
		b.strike(dummy,reaction[2],2)
		expect(b.reactions[i]==1,"reaction "+reaction[0])
	for k in range(3):
		b = Sim.new(5,k)
		var boss = b.spawn(k+6,1,300)
		boss.hp *= .6
		b.boss_action(boss)
		expect(b.cast_lane>=0,"telegraph")
		b.board[6+b.cast_lane] = b.new_unit(0)
		b.move(4,6+b.cast_lane)
		expect(b.interrupted==1 and b.cast_lane<0,"merge interrupt")
		boss.hp = boss.full*.30
		b.boss_action(boss)
		var warning: int = b.cast_lane
		b.cast_left=0.01
		b.boss_action(boss)
		expect([b.gate==b.max_gate-2,b.foes.size()==4,b.blocked[warning]>0][k],"boss cast")
	for hero in range(3):
		b = Sim.new(1,0,hero)
		b.start()
		b.tactics.energy = 100
		expect(not b.skill(),"no empty casts")
		var pawn = b.spawn(1,0)
		expect(b.skill() and b.tactics.energy<5,"active")
		expect(b.hits_by_kind[2]==0 and (b.hits_by_kind[Sim.C.HERO_SOURCE]>0)==(hero!=2),"hero damage accounting")
		expect([pawn.hp<=0,pawn.stun>=3,b.tactics.buff>0][hero],"three distinct skills")
		b.wave = 2
		b.finish_wave()
		var picks = b.tactics.offered
		expect(b.state=="draft" and picks.size()==3 and picks[0]!=picks[1],"offer three")
		var old_time = b.elapsed
		b.tick()
		expect(b.elapsed==old_time and not b.choose(3),"draft freeze and bounds")
		expect(b.choose(0) and not b.choose(0) and b.tactics.earned.size()==1 and b.wave==3,"choose once")
	b = Sim.new(19)
	b.start()
	var rear = b.spawn(4,0,500)
	var front = b.spawn(3,0,830)
	expect(b.aim(0).id==front.id and b.focus(rear.id) and b.aim(0).id==rear.id,"manual focus")
	expect(b.focus(rear.id) and b.aim(0).id==front.id,"release focus")
	b.focus(rear.id)
	b.damage(rear,1000,1)
	b.collect_dead()
	expect(b.focus_id==-1,"dead targets auto clear")
	var armored = b.spawn(6,1,400)
	var frost = b.new_unit(2,3)
	for i in range(3):
		b.attack(1,frost,armored)
	expect(armored.stun>0,"elite frost")
	var fire = b.new_unit(1,3)
	b.attack(1,fire,armored)
	expect(armored.fire>20,"elite burning")
	var spear = b.new_unit(0,5)
	var distant = b.spawn(0,2,750)
	var before: float = distant.hp
	b.attack(0,spear,distant)
	expect(before-distant.hp>=263,"full cross-column power at star five")
	print("RULES ",checked," checks, ",broken," failures")
	quit(int(broken>0))
