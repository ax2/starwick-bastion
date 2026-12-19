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
	var market = Save.Market
	s = Save.new("")
	var now := 1800000000
	expect(market.refresh(s,now),"refresh")
	var gift = market.offer(s,0)
	market.buy(s,gift,now)
	market.buy(s,gift,now)
	expect(s.p.gold==215 and s.p.stock[0]==1,"one gift per day")
	var prior = market.offer(s,5)
	market.buy(s,prior,now+86400)
	expect(s.p.gold==215 and s.p.stock[0]==0,"expired order")
	market.refresh(s,now)
	expect(s.p.day==market.day(now+86400),"clock rollback cannot refresh")
	for n in range(4):
		market.buy(s,market.offer(s,1),now+86400)
	expect(s.p.items[0]==3 and s.p.stock[1]==3 and s.p.gold==98,"purchase cap")
	market.carry(s,0)
	var prep := Game.new(12)
	s.readonly=true
	expect(market.launch(s,prep)==market.Start.BLOCKED and prep.mana==36 and prep.state=="ready" and s.p.items[0]==3,"failed launch keeps item")
	s.readonly=false
	expect(market.launch(s,prep)==market.Start.SAVED and prep.mana==54 and s.p.items[0]==2,"one ration")
	expect(market.Book.restore(s.p.checkpoint).mana==54,"supply and checkpoint published together")
	expect(market.launch(s,prep)==market.Start.BLOCKED and s.p.items[0]==2,"no second ration")
	market.carry(s,0)
	prep = Game.new(15)
	Game.Trials.setup(prep,Game.Trials.Kind.DAILY,21000)
	expect(market.launch(s,prep)==market.Start.SAVED and s.p.equipped==1 and prep.mana==36,"daily preserves carried supply")
	var coins: int = s.p.gold
	market.buy(s,market.offer(s,5),now+86400)
	expect(s.p.gold==coins,"insufficient funds")
	s.update({"kills":100})
	market.claim(s,0)
	market.claim(s,0)
	expect(s.p.gold==coins+55 and s.p.medals[0]==1,"milestone idempotence")
	expect(market.income(s,now+86400)==96,"offline cap")
	market.harvest(s,now+86400)
	expect(market.income(s,now+86401)==0,"no duplicate collection")
	print("STORAGE ",tests," checks, ",failed," failures")
	quit(int(failed>0))
