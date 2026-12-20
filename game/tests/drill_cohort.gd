extends SceneTree
# Policy 0: watch. Policy 1: only counter. Policy 2: also merge and summon.
# Automatic hero skills for all three. These figures do not predict player win rates.
const Game=preload("res://core/battle.gd")
const Growth=preload("res://core/growth.gd")
const Profile=preload("res://core/profile.gd")
const Tray=preload("res://ui/merge_tray.gd")
var failed:=0
var runs:=0

func _initialize():
	exercise.call_deferred()

func bolster(g):
	if g.board.has(null):
		g.summon()
		return
	if g.mana<g.price():
		return
	# Prefer to move a rear twin into the first two rows.
	for column in range(6):
		for row in range(2):
			var dst:int=g.ramp.cells.find(Vector2i(column,row))
			if dst<0:
				continue
			for src in range(g.board.size()-1,-1,-1):
				if g.pair(src,dst):
					g.move(src,dst)
					return

func play(config,hero:int,policy:int,profile:Dictionary):
	var g:=Game.new(5561+config.scene,config.scene,hero,4 if config.scene==3 else 0,Growth.party(profile))
	Growth.prepare(g,profile)
	config.place(g)
	g.record_fx=false
	g.tactics.automatic=true
	g.start()
	var tray:=Tray.new()
	for i in range(4200):
		if g.state!="live":
			break
		if policy and i%15==0:
			var lane:int=g.ambush.lane if g.ambush.active() else g.cast_lane
			if lane>=0:
				tray.begin(g,lane)
				if not tray.choices.is_empty():
					var move=tray.choices[0]
					g.move(move.src,move.dst)
			elif policy==2 and i%30==0 and i>60:
				bolster(g)
		g.tick()
	if not g.state in ["won","lost"]:
		push_error("Unresolved drill")
		failed+=1
	runs+=1
	return g

func exercise():
	var config:=Game.Trials.Drill.new()
	var player:=Profile.new("")
	print("Mode  Pressure  Size  Policy  Won  Goal  Gate(total)  Time(total)  Stops  Seals")
	for mission in range(4):
		config.scene=mission
		for pressure in range(4):
			config.pressure=pressure
			for rows in range(1,5):
				config.heights.fill(rows)
				for policy in range(3):
					var wins:=0
					var goals:=0
					var gates:=0
					var time:=0.0
					var interrupts:=0
					var seals:=0
					for hero in range(3):
						var b=play(config,hero,policy,player.p)
						wins+=int(b.state=="won")
						goals+=int(Game.Trials.Drill.goal(b))
						gates+=b.gate
						time+=b.elapsed
						interrupts+=b.interrupted
						seals+=b.ambush.sealed
					print("%d %d %d %d %d %d %d %.1f %d %d"%[mission,pressure,rows*6,policy,wins,goals,gates,time,interrupts,seals])
	print("DRILLCOHORT ",runs," checks, ",failed," failures")
	quit(int(failed>0))
