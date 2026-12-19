extends SceneTree
const Game = preload("res://core/battle.gd")

func act(g) -> void:
	if g.summon():
		return
	for a in range(9):
		for b in range(9):
			if g.pair(a,b):
				g.move(a,b)
				return
	if g.board.find(null) < 0 and g.mana > g.price():
		var weak := 0
		for i in range(1,9):
			if g.board[i].star < g.board[weak].star:
				weak = i
		g.sell(weak)

func run_sim(n: int, cadence: int, region := 0, stage := 0, hero := 0) -> Array:
	var g = Game.new(n,region,hero,stage)
	g.record_fx = false
	g.start()
	g.tactics.automatic = cadence>0
	for i in range(6000):
		if cadence > 0 and i%cadence == 0:
			act(g)
		if g.state=="draft":
			g.choose(0)
		g.tick()
		if g.state not in ["live","draft"]:
			break
	return [g.state, g.gate,g.wave,g.kills,g.merges, g.gate==g.max_gate,roundi(g.elapsed)]

func _init():
	if "--campaign" in OS.get_cmdline_user_args():
		for m in range(15):
			var wins := 0
			var perfect := 0
			for h in range(3):
				for trial in range(3):
					var r := run_sim(1+trial,37,int(m/5.0),m%5,h)
					wins += int(r[0]=="won")
					perfect += int(r[5])
			print("mission=",m," wins=",wins,"/9 perfect=",perfect)
		quit()
		return
	for area in range(3):
		for interval in [0,100,28]:
			var wins := 0
			var gate := 0
			var sec := 0
			var perfect := 0
			for seed_value in range(1,21):
				var r := run_sim(seed_value,interval,area)
				if r[0]=="won":
					wins+=1
				gate += r[1]
				if r[5]:
					perfect+=1
				sec += r[-1]
			print("area=",area," cadence=",interval," wins=",wins,"/20 perfect=",perfect," mean gate=",gate/20.0," time=",sec/20.0)
	quit()
