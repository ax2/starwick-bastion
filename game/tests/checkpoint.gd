extends SceneTree
const Book = preload("res://core/checkpoint.gd")
const Game = preload("res://core/battle.gd")
const Bot = preload("res://tests/player.gd")
const Save = preload("res://core/profile.gd")
var checked := 0
var failures := 0

func expect(ok: bool,reason: String):
	checked += 1
	if not ok:
		push_error(reason)
		failures += 1

func _init():
	for k in range(4):
		var g = Game.new(1000+k,1 if k==0 else 0,k%3)
		Game.Trials.setup(g,k,21000)
		g.tactics.automatic=true
		g.start()
		g.record_fx=false
		for frame in range(4300):
			if g.state=="draft":
				g.choose(0)
			if g.state!="live" or g.wave>6:
				break
			if g.spawned==0 and g.spawn_cd>=.149:
				var token := Book.capture(g)
				var clone = Book.restore(token)
				expect(clone!=null,"checkpoint exists")
				if clone==null:
					break
				expect(Book.capture(clone)==token and clone.queue==g.queue,"wave round trip")
				clone.record_fx=false
				var second = Book.restore(token)
				second.record_fx=false
				for i in range(260):
					clone.tick()
					second.tick()
				expect(clone.foes==second.foes and clone.rng.state==second.rng.state,"resume deterministic")
			if frame%38==0:
				Bot.act(g)
			g.tick()
	var s := Save.new("")
	var b = Game.new(234)
	b.start()
	var data = Book.capture(b)
	var broken = bytes_to_var(Marshalls.base64_to_raw(data))
	broken.erase("sigils")
	broken.erase("depth")
	broken.erase("routes")
	broken.erase("escapes")
	broken.erase("hits_by_kind")
	var old_save = Book.restore(Marshalls.raw_to_base64(var_to_bytes(broken)))
	expect(old_save!=null and old_save.hits_by_kind.max()==0,"older checkpoint gains statistics")
	broken.board[0].kind=19
	expect(Book.restore(Marshalls.raw_to_base64(var_to_bytes(broken)))==null,"invalid unit")
	expect(Book.restore("")==null,"empty")
	expect(s.update({"checkpoint":data}),"write active")
	b.state="won"
	s.settle(b)
	expect(s.p.checkpoint=="","no settlement replay")
	print("RESUME ",checked," checks, ",failures," failures")
	quit(int(failures>0))
