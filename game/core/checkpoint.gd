extends RefCounted

# A checkpoint is taken only on the tick that creates a wave. Enemy objects, FX,
# scene nodes, credentials, file paths and saved-profile objects are never serialized.
const Game = preload("res://core/battle.gd")
const INTS = ["kind","oaths","start_day","mission","wave","gate","max_gate","mana","summons","merges",
	"kills","leaks","ordinal","interrupted","talent","depth"]
const FLOATS = ["elapsed","income_time","power_mod","speed_mod","cold_mod","pulse_mod","energy_mod"]
const ARRAYS = ["board","bag","lineup","mastery","marks","reactions","blocked","hits_by_kind","escapes","routes","sigils"]

static func capture(g) -> String:
	if g.kind==Game.Trials.Kind.DRILL or g.state!="live" or not g.foes.is_empty() or g.spawned!=0:
		return ""
	return encode(snapshot(g))

static func snapshot(g) -> Dictionary:
	var data := {"schema":1,"withdrawn":g.ramp.withdrawn,"columns":g.ramp.extra.duplicate(),"random":g.rng.state,"tactics":g.tactics.rng.state,"hero":g.tactics.hero,
		"level":g.tactics.level,"energy":g.tactics.energy,"buff":g.tactics.buff,"uses":g.tactics.uses,
		"auto":g.tactics.automatic,"cards":g.tactics.earned,"audit":g.audit.snapshot(),"ambush":g.ambush.snapshot()}
	for name in INTS+FLOATS+ARRAYS:
		data[name] = g.get(name)
	return data

static func encode(data: Dictionary) -> String:
	# Preserve full 64-bit RNG states. bytes_to_var never enables object decoding.
	return Marshalls.raw_to_base64(var_to_bytes(data))

static func integers(data: Variant, count: int, limit: int, low := 0) -> bool:
	if not data is Array or data.size()!=count:
		return false
	for number in data:
		if not number is int or number<low or number>limit:
			return false
	return true

static func valid(data: Dictionary) -> bool:
	if data.get("schema")!=1 or not data.get("auto") is bool:
		return false
	if not data.get("random") is int or not data.get("tactics") is int:
		return false
	for key in INTS+["hero","level","uses"]:
		if not data.get(key) is int or data[key]<0 or data[key]>5_000_000_000:
			return false
	for key in FLOATS+["energy","buff"]:
		if not data.get(key) is float or not is_finite(data[key]) or data[key]<0 or data[key]>1e9:
			return false
	if data.talent>3 or data.kind>Game.Trials.Kind.VOYAGE or data.mission>=Game.Campaign.LEVELS.size() or data.wave<1 or data.hero>2:
		return false
	if not Game.Pacts.valid(data.oaths) or (data.oaths!=0 and data.kind!=Game.Trials.Kind.STORY):
		return false
	if data.gate<1 or data.max_gate<data.gate or data.max_gate>128 or data.level<1 or data.level>30:
		return false
	if not integers(data.get("sigils"),3,2) or not Game.Stars.valid(data.level,data.sigils):
		return false
	if data.depth<1 or data.depth>Game.Trials.Voyage.MAX_DEPTH:
		return false
	if data.kind==Game.Trials.Kind.VOYAGE:
		if data.wave>9 or data.mission!=0 or not integers(data.get("routes"),int((data.wave+1)/3.0),5):
			return false
		for stop in data.routes:
			if data.routes.count(stop)>1:
				return false
	elif data.get("routes")!=[] or (data.kind!=1 and data.wave>(3 if data.kind==2 else 5)):
		return false
	if not Game.Marks.valid(data.get("marks"),0 if data.kind==Game.Trials.Kind.DAILY else Game.Campaign.max_stars()):
		return false
	if not Game.DamageLog.valid(data.get("audit")):
		return false
	if not Game.C.valid_lineup(data.get("lineup")):
		return false
	if data.kind==Game.Trials.Kind.DAILY and data.lineup!=Game.C.DEFAULT_LINEUP:
		return false
	if not integers(data.get("mastery"),Game.C.GUARDS.size(),20,1) or not integers(data.get("reactions"),Game.C.REACTIONS.size(),1_000_000_000):
		return false
	if not data.get("bag") is Array or data.bag.size()<1 or data.bag.size()>16 or not integers(data.bag,data.bag.size(),Game.C.GUARDS.size()-1):
		return false
	for id in data.bag:
		if id not in data.lineup:
			return false
	if not data.get("cards") is Array or not integers(data.cards,data.cards.size(),Game.Tactics.CARDS.size()-1):
		return false
	if data.cards.size()>Game.Tactics.CARDS.size() or data.speed_mod<=0:
		return false
	if not integers(data.get("escapes"),3,500000) or not integers(data.get("hits_by_kind"),Game.C.HERO_SOURCE+1,100_000_000_000):
		return false
	if not data.get("blocked") is Array or data.blocked.size()!=3:
		return false
	for delay in data.blocked:
		if not delay is float or delay<0 or delay>6 or not is_finite(delay):
			return false
	if not integers(data.get("ambush"),3,data.wave):
		return false
	var raid:Array=data.ambush
	var limit:=0
	if data.kind==Game.Trials.Kind.STORY and data.mission>=17:
		limit=maxi(0,data.wave-1-int(data.mission==17))
	elif data.kind==Game.Trials.Kind.ENDLESS:
		# The fourth region occupies waves 16-20 in each complete circuit.
		var past:int=data.wave-1
		limit=4*int(past/20.0)+clampi(past%20-15,0,4)
	if raid[2]>1 or raid[0]+raid[1]>limit or (raid[2]!=0 and (raid[0]+raid[1])!=0):
		return false
	if not Game.Rampart.valid(data.get("columns"),data.get("withdrawn",0)):
		return false
	var capacity:int=Game.Rampart.retained(data.get("withdrawn",0))+data.columns.size()
	if not data.get("board") is Array or data.board.size()!=capacity or data.board.count(null)==capacity:
		return false
	for unit in data.board:
		if unit==null:
			continue
		if not unit is Dictionary or not unit.has_all(["kind","star","cd","kick","casts"]):
			return false
		if not unit.kind is int or unit.kind not in data.lineup or not integers([unit.star],1,5,1) or not integers([unit.casts],1,1_000_000_000):
			return false
		if not unit.cd is float or not unit.kick is float or not is_finite(unit.cd) or not is_finite(unit.kick):
			return false
	return true

static func restore(raw: String):
	if raw.length()<32 or raw.length()>65536:
		return null
	var data = bytes_to_var(Marshalls.base64_to_raw(raw))
	if data is Dictionary and data.get("schema")==1:
		if not data.has("ambush"):
			data.ambush=[0,0,1]
		if not data.has("columns") and data.get("withdrawn",0)==0 and data.get("board") is Array and data.board.size()==9:
			data.columns=[]
			data.board.resize(Game.Rampart.BASE)
		# v0.19 and earlier tracked only the four original combinations.
		if data.get("reactions") is Array and data.reactions.size()==4:
			data.reactions+=Game.C.blank_reactions().slice(4)
		if not data.has("marks"):
			data.marks=Game.Marks.blank()
		if not data.has("oaths"):
			data.oaths=0
		if not data.has("sigils"):
			data.sigils=[0,0,0]
		if not data.has("depth"):
			data.depth=1
		if not data.has("routes"):
			data.routes=[]
		if not data.has("audit"):
			data.audit=Game.DamageLog.new().snapshot()
			data.audit.partial=true
		if not data.has("lineup"):
			# Up through 0.14 there were six guards, followed by the hero.
			data.lineup=Game.C.DEFAULT_LINEUP.duplicate()
			if data.get("mastery") is Array and data.mastery.size()==6:
				data.mastery=data.mastery+[1,1,1]
			if data.get("hits_by_kind") is Array and data.hits_by_kind.size()==7:
				data.hits_by_kind=data.hits_by_kind.slice(0,6)+[0,0,0,data.hits_by_kind[6]]
		if not data.has("hits_by_kind"):
			data.hits_by_kind = [0,0,0,0,0,0,0,0,0,0]
		if not data.has("escapes"):
			data.escapes = [0,0,0]
	if not data is Dictionary or not valid(data):
		return null
	var g := Game.new(1,Game.Campaign.region(data.mission),data.hero,data.mission%5,data.lineup)
	Game.Trials.setup(g,data.kind,data.start_day,data.depth)
	for key in INTS+FLOATS+ARRAYS:
		g.set(key,data[key])
	g.ramp=Game.Rampart.new(data.get("withdrawn",0))
	for col in data.columns:
		g.ramp.add(col)
	g.audit.restore(data.audit)
	g.ambush.restore(g,data.ambush)
	g.tactics.level = data.level
	g.tactics.energy = data.energy
	g.tactics.buff = data.buff
	g.tactics.uses = data.uses
	g.tactics.automatic = data.auto
	g.tactics.earned.assign(data.cards)
	g.rng.state = data.random
	g.tactics.rng.state = data.tactics
	g.start()
	return g
