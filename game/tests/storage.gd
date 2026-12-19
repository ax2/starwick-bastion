extends SceneTree
const Save = preload("res://core/profile.gd")
const Game = preload("res://core/battle.gd")
var tests := 0
var failed := 0

func expect(value: bool, msg: String):
	tests += 1
	if not value:
		push_error(msg)
		failed += 1

func _init():
	var path := "user://test-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var save := Save.new(path)
	expect(save.stars()==0 and save.level()==1,"first launch")
	var b = Game.new(45)
	b.state="won"
	b.kills = 61
	var before: int = save.p.gold
	var receipt := save.settle(b)
	expect(receipt.saved and receipt.first and save.p.gold>before,"first clear")
	var gold: int = save.p.gold
	expect(save.settle(b).is_empty() and save.p.gold==gold,"double settle")
	expect(save.update({"stage":1,"music":false,"hero":1}),"change stage")
	var next := Save.new(path)
	expect(next.p.stage==1 and not next.p.music and next.p.hero==1 and next.stars()==3,"round trip")
	expect(not next.update({"stage":3}) and next.p.stage==1,"no skip")
	var replay := Game.new(4)
	replay.kills = 61
	replay.gate = 2
	replay.state = "won"
	var paid := next.settle(replay)
	expect(paid.saved and not paid.first and paid.gold<receipt.gold and next.p.stars[0]==3,"retain best no extra bonus")
	var broken := FileAccess.open(path,FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	var fallback := Save.new(path)
	expect(fallback.recovered and fallback.p.stage==1 and fallback.p.gold==gold,"backup recovery")
	expect(fallback.update({"sound":false}) and not Save.new(path).p.sound,"repair")
	expect(not fallback.update({"gold":-1}) and not fallback.update({"hero":"3"}),"reject malformed values")
	var later := FileAccess.open(path,FileAccess.WRITE)
	later.store_string(JSON.stringify({"version":990}))
	later.close()
	var unknown := Save.new(path)
	expect(unknown.readonly and not unknown.update({"gold":50}),"newer profile protected")
	for suffix in ["",".new",".bak"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	var old := {"version":1,"stage":0,"hero":0,"stars":Save.Map.new_stars(),"gold":200,"xp":2}
	expect(save.validate(old).leaders==[1,1,1],"add defaults to v0.4 saves")
	var s := Save.new("")
	var growth = Save.Growth
	expect(growth.train(s,0,0).begins_with("已") and s.p.leaders[0]==2,"leader trained")
	expect(growth.train(s,0,0).begins_with("已") and s.p.leaders[0]==3,"unlock talent threshold")
	var wallet: int = s.p.gold
	growth.train(s,1,0)
	expect(s.p.gold==wallet and s.p.units[0]==1,"cannot overspend")
	s.update({"gold":100000,"talent":1})
	for group in range(4):
		for rank in range(33):
			growth.train(s,group,0)
		expect(s.p[growth.GROUPS[group]][0]==growth.LIMITS[group],"level cap")
	growth.train(s,3,1)
	growth.train(s,3,2)
	growth.equip(s,1)
	growth.equip(s,2)
	expect(s.p.slots==[1,2],"slot limit")
	var upgraded := Game.new(100)
	growth.prepare(upgraded,s.p)
	expect(upgraded.power_mod>1.19 and upgraded.max_gate==21 and upgraded.talent==1 and upgraded.tactics.level==30,"growth applied")
	expect(not s.update({"slots":[2,2]}) and not s.update({"leaders":[1,31,1]}),"invalid upgrade data")
	print("STORAGE ",tests," checks, ",failed," failures")
	quit(int(failed>0))
