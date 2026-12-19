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

func run_sim(n: int, cadence: int) -> Array:
	var g = Game.new(n)
	g.record_fx = false
	g.start()
	for i in range(6000):
		if cadence > 0 and i%cadence == 0:
			act(g)
		g.tick()
		if g.state != "live":
			break
	return [g.state, g.gate,g.wave,g.kills,g.merges,roundi(g.elapsed)]

func _init():
	for interval in [0,100,28]:
		var wins := 0
		var results := []
		for seed_value in range(1,21):
			var r := run_sim(seed_value,interval)
			if r[0]=="won":
				wins+=1
			if results.size()<4:
				results.append(r)
		print("cadence=",interval," wins=",wins,"/20 ", results)
	quit()
