extends SceneTree
const Game=preload("res://core/battle.gd")
const Growth=preload("res://core/growth.gd")
const Bot=preload("res://tests/player.gd")

# Report results, without asserting that any lineup must win. One fixed
# policy, first offer each draft, zero permanent upgrades, seven seeds.
func _init():
	var total:=0
	for mission in [1,6,10,15,19]:
		for team in range(Growth.DEFAULTS.size()):
			var wins:=0
			var perfect:=0
			var hp:=0
			var extra:=0
			var known:=0
			var casts:=0
			for hero in range(3):
				for seed_value in range(1,8):
					var b=Game.new(seed_value,Game.Campaign.region(mission),hero,mission%5,Growth.DEFAULTS[team])
					b.record_fx=false
					b.tactics.automatic=true
					b.start()
					for n in range(7000):
						if b.state=="draft":
							b.choose(0)
						if b.state!="live":
							break
						if n%37==0:
							Bot.act(b)
						b.tick()
					if b.state not in ["won","lost"]:
						push_error("timeout")
						quit(1)
						return
					total+=1
					wins+=int(b.state=="won")
					perfect+=int(b.gate==b.max_gate)
					hp+=b.gate
					casts+=b.tactics.uses
					for j in range(b.reactions.size()):
						if j>=4:
							extra+=b.reactions[j]
						else:
							known+=b.reactions[j]
			print("mission %d party %d wins %d/21 perfect %d hp %d casts %d old %d new %d"%[mission,team,wins,perfect,hp,casts,known,extra])
	print("BATTLES ",total)
	quit()
