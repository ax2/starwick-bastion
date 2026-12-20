extends SceneTree
const Game=preload("res://core/battle.gd")
const Book=preload("res://core/checkpoint.gd")
const Wall=Game.Rampart
var checks:=0
var errors:=0

func expect(test:bool,why:String):
	checks+=1
	if not test:
		if errors<8:
			push_error(why)
		errors+=1

func all_shapes():
	# Ternary digits describe 0, 1 or 2 purchased cells per column.
	for code in range(729):
		var b=Game.new(89)
		b.record_fx=false
		b.mana=800
		var heights:=[]
		var shape:=code
		for col in range(6):
			heights.append(2+shape%3)
			shape=int(shape/3.0)
		var n:=0
		for row in [2,3]:
			for j in range(6):
				var col:=(j*5+code)%6
				if heights[col]>row:
					if b.expand(col):
						n+=1
		expect(b.ramp.heights==heights and b.ramp.rows==heights.max(),"six independent heights")
		expect(b.mana==800-12*n-2*n*(n-1) and b.board.size()==12+n,"capacity and cumulative cost")
		var legal:=true
		for i in range(b.board.size()):
			var cell:Vector2i=b.ramp.cells[i]
			if cell.x<0 or cell.x>=6 or cell.y<0 or cell.y>=heights[cell.x] or b.ramp.cells.count(cell)!=1:
				legal=false
			if b.ramp.lane(i)!=cell.x>>1 or b.ramp.row(i)!=cell.y:
				legal=false
			if i<9 and b.ramp.lane(i)!=i%3:
				legal=false
		expect(legal,"no overlap, stable lane")
		if n:
			expect(b.summon() and b.board[-1]!=null,"first vacancy is the newest slot")
		b.start()
		var c=Book.restore(Book.capture(b))
		expect(c!=null and c.ramp.cells==b.ramp.cells and c.board==b.board and c.mana==b.mana and c.bag==b.bag,"shape roundtrip "+str(code))

func data_integrity():
	var b=Game.new(33)
	b.start()
	for i in range(9):
		b.board[i]=b.new_unit(i%6,1+i%5)
	var old=Book.snapshot(b).duplicate(true)
	old.erase("columns")
	old.board.resize(9)
	var restored=Book.restore(Book.encode(old))
	expect(restored!=null and restored.board.size()==12 and restored.board.slice(0,9)==old.board and restored.board.count(null)==3,"v0.21 migration")
	expect(restored.ramp.extra==[] and restored.mana==old.mana,"legacy expansion wallet unchanged")
	for wrong in [[0],[6],[-1],[2,2,2],[1.0],["3"],{},null,[0,0,1,1,2,2,3,3,4,4,5,5,5]]:
		var invalid=Book.snapshot(b).duplicate(true)
		invalid.columns=wrong
		if wrong is Array and wrong!=[0]:
			invalid.board.resize(12+wrong.size())
		expect(Book.restore(Book.encode(invalid))==null,"reject invalid extension records")
	var bad=Book.snapshot(b).duplicate(true)
	bad.board.resize(9)
	expect(Book.restore(Book.encode(bad))==null,"modern board cannot masquerade as legacy")
	bad.board.resize(12)
	bad.board.fill(null)
	expect(Book.restore(Book.encode(bad))==null,"no empty castle")

func tactics():
	var b=Game.new(91)
	b.mana=11
	var prior=b.board.duplicate(true)
	expect(not b.expand(2) and b.mana==11 and prior==b.board,"insufficient mana atomic")
	b.mana=900
	expect(not b.expand(-1) and not b.expand(6),"column bounds")
	expect(b.expand(5) and b.expand(5) and b.mana==872 and not b.expand(5),"one column reaches the cap")
	expect(not b.move(0,14) and not b.summon(14) and not b.sell(14),"unbuilt slots")
	b.start()
	b.blocked=[2.0,3.0,4.0]
	b.cast_lane=2
	b.cast_left=3.0
	b.board[13]=b.new_unit(0)
	var victim=b.spawn(6,2,660)
	var unrelated=b.spawn(0,0,660)
	expect(b.move(0,13) and b.interrupted==1 and b.blocked==[2.0,3.0,0.0],"interrupt and unseal right lane")
	expect(victim.hp<victim.full and unrelated.hp==unrelated.full,"pulse from nonstandard index")
	expect(b.board[13].star==2 and b.sell(13) and b.board[13]==null,"merge and recycle on last row")
	b=Game.new(228)
	b.mana=900
	for col in [5,0,5,1,4,1,3,4,0,2,3,2]:
		b.expand(col)
	var left:int=b.mana
	expect(b.board.size()==24 and not b.expand(1) and left==b.mana,"maximum has no extra spend")
	b.board.fill(null)
	b.board[23]=b.new_unit(4,2)
	expect(not b.sell(23),"protect final defender")
	b.start()
	b.queue.clear()
	var target=b.spawn(6,1,640)
	b.tick()
	expect(target.hp<target.full,"last extension actually fires")
	b.board[23].cd=0
	target.p=220
	expect(b.aim(23).is_empty(),"back row has shorter reach")
	b.move(23,10)
	expect(b.aim(10).get("id",-1)==target.id,"front position reaches target")
	for i in range(b.board.size()):
		b.board[i]=b.new_unit(0)
		b.board[i].cd=.8
	b.board[23]=b.new_unit(7,1)
	b.inspire(23,false)
	for i in range(23):
		var p:Vector2i=b.ramp.cells[i]
		var is_neighbor:=absi(p.x-2)+absi(p.y-3)==1
		expect(is_equal_approx(b.board[i].cd,.66 if is_neighbor else .8),"physical neighbor "+str(i))
	b=Game.new(63)
	b.start()
	for state in ["draft","won","lost","route","retired"]:
		b.state=state
		expect(not b.expand(3) and b.board.size()==12,"no expansion during "+state)
	for mode in range(5):
		b=Game.new(14)
		Game.Trials.setup(b,mode,12)
		b.expand(3)
		b.start()
		var clone=Book.restore(Book.capture(b))
		expect(clone!=null and clone.board.size()==13 and clone.ramp.lane(12)==1,"mode "+str(mode))

func _init():
	all_shapes()
	data_integrity()
	tactics()
	print("RAMPART ",checks," checks, ",errors," failures")
	quit(int(errors>0))
