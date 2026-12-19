extends SceneTree

const Game=preload("res://core/battle.gd")
const Save=preload("res://core/profile.gd")
const Book=preload("res://core/checkpoint.gd")
const Pilot=preload("res://tests/player.gd")
const S=Game.Stars
var failed:=0
var checks:=0

func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		push_error(what)
		failed+=1

func fighter(hero:int,slots:Array):
	var g=Game.new(123,0,hero)
	g.tactics.level=30
	g.sigils=slots.duplicate()
	g.tactics.energy=100
	g.record_fx=false
	g.start()
	return g

func shot(hero:int,slots:Array,distance:float,cold:=false,active:=false) -> float:
	var b=fighter(hero,slots)
	var victim=b.spawn(3,0,distance)
	if cold:
		victim.chill=1.0
	if active:
		b.tactics.buff=2.0
	b.attack(0,b.board[0],victim)
	return victim.full-victim.hp

func solar():
	var b=fighter(0,[1,1,2])
	b.gate=7
	var boss=b.spawn(6,1)
	b.skill()
	expect(b.gate==8 and boss.armor==3.5,"healing and sunmark")
	b.tactics.energy=100
	b.mission=13
	b.skill()
	expect(b.gate==8,"healing ban respected")
	b=fighter(0,[2,2,1])
	boss=b.spawn(6,1)
	b.skill()
	expect(is_equal_approx(boss.full-boss.hp,285*2.015*1.35*b.rate),"judgment")
	b.cast_lane=0
	var start: float=boss.hp
	b.stop_cast()
	expect(b.cast_lane==-1 and is_equal_approx(start-boss.hp,.08*boss.full),"counter does not recurse")
	var base:=shot(0,[0,0,0],0.0)
	expect(is_equal_approx(shot(0,[0,1,0],399),base*1.14) and is_equal_approx(shot(0,[0,1,0],400),base),"opening position")
	expect(is_equal_approx(shot(0,[0,2,0],660),base*1.32) and is_equal_approx(shot(0,[0,2,0],659),base),"last stand")

func lunar():
	var b=fighter(1,[1,1,1])
	var boss=b.spawn(7,1)
	var pawn=b.spawn(3,0)
	b.skill()
	expect(boss.stun==2 and pawn.stun==4,"winter extends freeze")
	pawn.stun=0
	b.advance_enemy(pawn)
	expect(is_equal_approx(pawn.p,pawn.speed*Game.DT*.4),"windbite")
	var old_hp:float=boss.hp
	b.react(boss,1)
	expect(is_equal_approx(boss.hp,old_hp-.015*boss.full),"shard boss ratio")
	old_hp=pawn.hp
	b.react(pawn,0)
	expect(is_equal_approx(pawn.hp,old_hp-.05*pawn.full),"shard normal ratio")
	b=fighter(1,[2,2,2])
	boss=b.spawn(7,1)
	b.skill()
	expect(is_equal_approx(boss.full-boss.hp,41*1.65*2.015*b.rate),"tide")
	expect(is_equal_approx(shot(1,[0,2,0],200,true),shot(1,[0,0,0],200)*1.10),"lotus")
	boss.hp=0
	b.collect_dead()
	expect(is_equal_approx(b.tactics.energy,6.55),"moonlight")

func forge():
	var b=fighter(2,[1,1,1])
	b.spawn(0,0)
	b.skill()
	expect(b.mana==36+22+9,"stockpile")
	b.summons=9
	expect(b.price()==12,"wrench applies at 13")
	b.board[0].star=2
	b.board[4].star=2
	b.move(0,4)
	expect(is_equal_approx(b.dynamo_power(),.03),"dynamo builds on merge")
	b.merges=50
	expect(is_equal_approx(b.dynamo_power(),.36),"dynamo cap")
	var enemy=b.spawn(3,1,450)
	b.attack(4,b.board[4],enemy)
	expect(is_equal_approx(enemy.full-enemy.hp,12*Game.C.RANK_POWER[3]*.46*1.36),"dynamo applied")
	b=fighter(2,[2,2,2])
	b.summons=5
	expect(b.next_star()==2 and b.summon(5) and b.board[5].star==2 and b.next_star()==1,"twins preview and summon")
	var boss=b.spawn(6,0)
	b.move(4,0)
	expect(is_equal_approx(boss.full-boss.hp,38*Game.C.RANK_POWER[2]*1.35*.9),"piston")
	expect(is_equal_approx(shot(2,[0,2,0],0,false,true),shot(2,[0,0,0],0)*1.13),"overdrive")

func records():
	var s=Save.new("")
	var legacy=s.p.duplicate(true)
	legacy.version=1
	legacy.erase("constellations")
	var migrated=s.validate(legacy)
	expect(migrated.version==Save.VERSION and migrated.constellations.count(0)==9,"version 1 migration")
	expect(not s.update({"constellations":[1,0,0,0,0,0,0,0,0]}),"cannot edit locked stars")
	expect(S.choose(s,0,0).contains("解锁"),"locked UI")
	for orbit in range(3):
		var level:int=S.LEVELS[orbit]
		s.update({"leaders":[level-1,level-1,level-1]})
		expect(S.choose(s,0,2*orbit).contains("解锁"),"below threshold")
		s.update({"leaders":[level,level,level]})
		for h in range(3):
			for i in range(2):
				var id:=orbit*2+i
				var ok:=S.choose(s,h,id).begins_with("已")
				var b=Game.new(7,0,h)
				Save.Growth.prepare(b,s.p)
				expect(ok and b.starred(h*6+id) and not b.starred(h*6+(id^1)),"right star, left disabled")
				b.start()
				var resumed=Book.restore(Book.capture(b))
				expect(resumed!=null and resumed.sigils==b.sigils and resumed.starred(h*6+id),"active path persists")
	expect(s.p.gold==150 and s.p.constellations.count(2)==9,"free and saved per hero")
	S.choose(s,0,0)
	expect(s.p.constellations.slice(0,6)==[1,2,2,2,2,2],"separate hero paths")
	var c=Game.new(88,0,0)
	Game.Trials.setup(c,Game.Trials.Kind.DAILY,21111)
	expect(c.sigils==[0,0,0] and c.tactics.level==1,"daily has no passive")
	c.start()
	var broken=bytes_to_var(Marshalls.base64_to_raw(Book.capture(c)))
	broken.sigils=[2,0,0]
	expect(Book.restore(Book.encode(broken))==null,"invalid checkpoint blocked")
	s.readonly=true
	expect(S.choose(s,0,1).contains("失败") and s.p.constellations[0]==1,"save failure does not consume selection")

func sample():
	# Endgame voyage using all eight builds for each hero and common seeds.
	var rounds:=30 if "--extended" in OS.get_cmdline_user_args() else 6
	var forge_only:bool="--forge-only" in OS.get_cmdline_user_args()
	for h in ([2] if forge_only else range(3)):
		for mask in (range(4) if forge_only else range(-1,8)):
			var wins:=0
			var gates:=0
			var clocks:=0
			for i in range(rounds):
				var p=Save.new("").p
				p.leaders.fill(30)
				p.units.fill(20)
				p.research.fill(8)
				p.gear.fill(5)
				p.slots=[1,3]
				p.talent=1
				if mask>=0:
					for j in range(3):
						p.constellations[h*3+j]=1+((mask>>j)&1)
				var b=Game.new(113+i,0,h)
				Game.Trials.setup(b,Game.Trials.Kind.VOYAGE,21122,20)
				Save.Growth.prepare(b,p)
				b.tactics.automatic=true
				b.record_fx=false
				b.start()
				for frame in range(14000):
					if b.state=="route":
						Game.Trials.Voyage.visit(b,i%2)
					if b.state=="draft":
						b.choose(0)
					if frame%35==0:
						Pilot.act(b)
					b.tick()
					if b.state in ["lost","won"]:
						break
				wins+=int(b.state=="won")
				gates+=b.gate
				clocks+=roundi(b.elapsed)
			print("hero=",h," build=",mask," wins=",wins,"/",rounds," mean gate=%.1f time=%.1f"%[float(gates)/rounds,float(clocks)/rounds])

func _init():
	solar()
	lunar()
	forge()
	records()
	print("STARS ",checks," checks, ",failed," failures")
	if "--balance" in OS.get_cmdline_user_args():
		sample()
	quit(int(failed>0))
