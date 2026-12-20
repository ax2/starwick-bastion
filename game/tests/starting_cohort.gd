extends SceneTree
# Compare deterministic opening policies. This reports outcomes, not expected
# player win rates. Only initial positions and free capacity differ.
const Game=preload("res://core/battle.gd")
const Player=preload("res://tests/player.gd")
const Plan=Game.Deployment

func scenario(mission:int,hero:int,n:int,seats:Array,compact:bool):
	var b=Game.new(n,Game.Campaign.region(mission),hero,mission%5,Game.C.DEFAULT_LINEUP,seats,compact)
	b.record_fx=false
	b.tactics.automatic=true
	b.start()
	for tick in range(8000):
		if b.state=="draft":
			b.choose(0)
		if b.state!="live":
			break
		if tick%37==0:
			Player.act(b)
		b.tick()
	return b

func _init():
	var total:=0
	for mission in range(Game.Campaign.LEVELS.size()):
		var line:="M%02d"%(mission+1)
		for config in [[Plan.DEFAULT,false],[Plan.FRONT,true],[Plan.EXAMPLES[2],true]]:
			var wins:=0
			var perfect:=0
			var gates:=0
			var calls:=0
			for hero in range(3):
				for trial in range(1,6):
					var b=scenario(mission,hero,trial,config[0],config[1])
					if b.state not in ["lost","won"] or b.board.size()>12:
						push_error("unexpected simulation outcome")
						quit(1)
						return
					total+=1
					wins+=int(b.state=="won")
					perfect+=int(b.gate==b.max_gate)
					gates+=b.gate
					calls+=b.summons
			line+="  %d/%d/%d/%d"%[wins,perfect,gates,calls]
		print(line)
	print("BATTLES ",total," columns: wide, compact, compact-center. Metrics: wins/perfect/gate/summons.")
	quit()
