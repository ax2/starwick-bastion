extends SceneTree

const Game=preload("res://core/battle.gd")
const Save=preload("res://core/profile.gd")
const Book=preload("res://core/checkpoint.gd")
const Pilot=preload("res://tests/player.gd")
const C=Game.C
var checks:=0
var failed:=0

func expect(ok:bool,reason:String):
	checks+=1
	if not ok:
		failed+=1
		push_error(reason)

func enemies():
	for id in range(C.FOES.size()):
		expect(C.boss(id)==(id in [6,7,8,9]),"boss type "+str(id))
		var foe=C.FOES[id]
		expect(C.GUARDS[foe.weak].vs[id]>1,"counter "+str(id))
	for guard in C.GUARDS:
		expect(guard.vs.size()==C.FOES.size(),"attack table")
	var b=Game.new(15,3)
	b.start()
	var beetle=b.spawn(10,0)
	expect(beetle.shell==2 and b.boss_type==-1,"shell")
	b.strike(beetle,0,50)
	expect(beetle.shell==1 and is_equal_approx(beetle.full-beetle.hp,13.0),"shell deflects")
	b.strike(beetle,0,50)
	b.strike(beetle,0,50)
	expect(beetle.shell==0 and is_equal_approx(beetle.full-beetle.hp,58.5),"shell removed")
	var fresh=b.spawn(10,1)
	b.strike(fresh,4,50)
	expect(fresh.shell==0 and is_equal_approx(fresh.full-fresh.hp,105.0),"cannon ignores shell")
	var fox=b.spawn(11,1,435)
	b.advance_enemy(fox)
	expect(fox.p>589 and not fox.dash,"dash")
	b.advance_enemy(fox)
	expect(fox.p<600,"single dash")
	var frozen=b.spawn(11,1,435)
	b.strike(frozen,2,1)
	b.advance_enemy(frozen)
	expect(frozen.p<440 and not frozen.dash,"frost counters dash")
	var priest=b.spawn(12,0)
	priest.cast=0
	b.advance_enemy(priest)
	expect(priest.haste>0 and beetle.haste>0 and fox.haste==0,"nearby haste")
	priest.haste=0
	priest.cast=0
	b.strike(priest,5,1)
	b.advance_enemy(priest)
	expect(priest.haste==0,"venom stops haste")
	var lion=b.spawn(9,1)
	lion.hp*=.77
	b.boss_action(lion)
	expect(b.cast_lane>=0 and b.boss_type==9,"sun eclipse")
	var n:int=b.foes.size()
	b.cast_left=.001
	b.boss_action(lion)
	expect(b.gate==10 and b.foes.size()==n+2 and b.boss_type==9,"attack and reinforcements")
	lion.hp=lion.full*.31
	b.boss_action(lion)
	b.board[6+b.cast_lane]=b.new_unit(0)
	b.move(4,6+b.cast_lane)
	expect(b.interrupted==1 and b.gate==10,"interrupt eclipse")
	var last=Game.new(22,3,0,4)
	last.start()
	last.gate=20
	last.max_gate=20
	last.spawn(9,1,999.99)
	last.tick()
	expect(last.state=="lost" and last.gate==0,"lion breach ends final mission")

func history():
	var save=Save.new("")
	for v in [1,2]:
		var p:=save.fresh()
		p.stars.resize(15)
		p.stars.fill(3)
		p.stage=14
		p.version=v
		var migrated=save.validate(p)
		expect(not migrated.is_empty() and migrated.stars.size()==20 and migrated.stars[14]==3 and migrated.stars[15]==0,"preserve 15 old scores")
		p.stars.resize(14)
		expect(save.validate(p).is_empty(),"reject truncated scores")
	expect(save.Map.max_stars()==60 and save.Map.room(15,save.p.stars) and not save.Map.room(16,save.p.stars),"new entry")
	save.p.stars.fill(3)
	save.p.medals[4]=9
	expect(save.Market.medal(save,4).ready,"achievement continues at 50")
	save.p.medals[4]=12
	expect(save.Market.medal(save,4).done,"cap at sixty")
	for stage in range(5):
		var b=Game.new(8,3,0,stage)
		b.wave=5
		b.start()
		var g=Book.restore(Book.capture(b))
		expect(g!=null and g.region==3 and g.queue==b.queue and g.queue.has(9) and g.cast_limit==b.cast_limit,"chapter four checkpoint")
	var endless=Game.new(14)
	Game.Trials.setup(endless,1,21888)
	endless.wave=20
	endless.start()
	expect(endless.region==3 and endless.queue.has(9) and endless.queue.has(11),"rotation")
	endless.wave=21
	endless.start_wave()
	expect(endless.region==0,"loop")

func simulation():
	for stage in range(5):
		for rank in [1,2,3]:
			var wins:=0
			var perfect:=0
			var average:=0
			for seed_id in range(15):
				var b=Game.new(12+seed_id,3,seed_id%3,stage)
				var p:=Save.new("").p
				if rank>1:
					p.leaders.fill(8 if rank==2 else 20)
					p.units.fill(6 if rank==2 else 12)
					p.research.fill(2 if rank==2 else 5)
					p.gear.fill(2 if rank==2 else 4)
					p.slots=[1,3]
					p.talent=1
					p.constellations=[2,0,0,1,0,0,2,0,0] if rank==2 else [2,2,2,2,2,1,2,2,1]
				Save.Growth.prepare(b,p)
				b.record_fx=false
				b.tactics.automatic=true
				b.start()
				for frame in range(7200):
					if b.state=="draft":
						b.choose(0)
					if frame%35==0:
						Pilot.act(b)
					b.tick()
					if b.state in ["lost","won"]:
						break
				wins+=int(b.state=="won")
				perfect+=int(b.state=="won" and b.gate==b.max_gate)
				average+=b.gate
			print("sunspire=",stage+1," tier=",rank," wins=",wins,"/15 perfect=",perfect," mean gate=%.1f"%(average/15.0))

func _init():
	enemies()
	history()
	print("SUNSPIRE ",checks," checks, ",failed," failures")
	if "--simulate" in OS.get_cmdline_user_args():
		simulation()
	quit(int(failed>0))
