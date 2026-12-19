extends RefCounted
const C = preload("res://core/catalog.gd")
const LANES = ["左路","中路","右路"]
var hits: Array=[]
var spells:=0
var partial:=false

func _init():
	hits.resize(3*C.FOES.size())
	hits.fill(0)

func breach(lane: int,kind: int,loss: int):
	hits[lane*C.FOES.size()+kind]+=maxi(0,loss)

func snapshot() -> Dictionary:
	return {"hits":hits.duplicate(),"spells":spells,"partial":partial}

static func valid(data: Variant) -> bool:
	if not data is Dictionary or not data.get("partial") is bool:
		return false
	if not data.get("hits") is Array or data.hits.size()!=3*C.FOES.size():
		return false
	for n in data.hits+[data.get("spells")]:
		if not n is int or n<0 or n>100_000_000:
			return false
	return true

func restore(data: Dictionary):
	hits=data.hits.duplicate()
	spells=data.spells
	partial=data.partial

func lane_info(lane: int) -> Dictionary:
	var total:=0
	var worst:=-1
	var peak:=0
	for k in range(C.FOES.size()):
		var value: int=hits[lane*C.FOES.size()+k]
		total+=value
		if value>peak:
			peak=value
			worst=k
	return {"foe":worst,"peak":peak,"loss":total}

func suggestion(picks: Array,selected:=-1) -> Dictionary:
	var priority:=-1
	var lane:=-1
	var peak:=0
	var foe:=-1
	for i in range(3):
		if selected>=0 and selected!=i:
			continue
		var details=lane_info(i)
		if details.loss>priority:
			priority=details.loss
			peak=details.peak
			foe=details.foe
			lane=i
	if selected<0 and spells>0 and spells>=priority:
		return {"guard":-1,"lane":-1,"title":"优先打断首领施法","detail":"在红色预警列合成，或集火打断读条"}
	if foe<0:
		var intact: String="三路防线完好" if selected<0 else LANES[lane]+"暂未受损"
		return {"guard":-1,"lane":selected,"title":"暂无完整损失记录" if partial else intact,"detail":"保留一对同星守卫，首领施法时合成"}
	var k: int=C.FOES[foe].weak
	var target: String=LANES[lane]+"  ·  "+C.FOES[foe].name
	var advice: String=C.GUARDS[k].name+"在队，优先布置到"+LANES[lane] if k in picks else "可将候补守卫"+C.GUARDS[k].name+"换入出战阵容"
	return {"guard":k,"lane":lane,"title":target+"   ·   城防损失 %d"%peak,"detail":advice}
