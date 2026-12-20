extends RefCounted
const Map = preload("res://core/campaign.gd")
const Trials = preload("res://core/trials.gd")
const Market = preload("res://core/market.gd")
const Growth = preload("res://core/growth.gd")
const Pacts = preload("res://core/oaths.gd")
const Plans=preload("res://core/plan_book.gd")
const VERSION = 7
const DEFAULT_PATH = "user://progress.json"
var path := ""
var p: Dictionary
var notice := ""
var recovered := false
var readonly := false

func _init(location := DEFAULT_PATH):
	path = location
	p = fresh()
	if path.is_empty():
		return
	for suffix in ["",".new",".bak"]:
		if not FileAccess.file_exists(path+suffix):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path+suffix))!=OK:
			continue
		var src = json.data
		if src is Dictionary and number(src.get("version")) and src.version>VERSION:
			readonly = true
			notice = "存档来自更新版本，已禁止覆盖"
			return
		var candidate := validate(src)
		if candidate.is_empty():
			continue
		p = candidate
		if suffix!="":
			recovered = true
			notice = "主存档异常，已从备份恢复"
		return
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
		readonly = true
		notice = "存档无法读取，旧数据将保留"

# Only a new profile starts in one row. Missing fields in legacy saves
# keep the original team coordinates and the wide opening.
func fresh() -> Dictionary:
	var data:=defaults()
	data.compact_start[0]=1
	for i in range(Growth.Deployment.FRONT.size()):
		data.deployments[i]=Growth.Deployment.FRONT[i]
	return data

func defaults() -> Dictionary:
	return {"version":VERSION,"wall_plans":[0,0,0],"checkpoint":"","quality":2,"gold":150,"xp":0,"honors":Pacts.blank(),"stars":Map.new_stars(),"stage":0,
		"hero":0,"auto":false,"music":true,"sound":true,"particles":true,"numbers":true,
		"shake":true,"kills":0,"merges":0,"wins":0,"runs":0,"best":0,"breaks":0}.merged(Growth.blank()).merged(Market.blank()).merged(Trials.defaults())

func number(x) -> bool:
	return (x is int or x is float) and is_finite(float(x)) and x>=0 and x<=5_000_000_000 and float(x)==floorf(float(x))

func validate(src) -> Dictionary:
	if not src is Dictionary or not number(src.get("version")) or src.version<1 or src.version>VERSION or not src.has_all(["gold","stars","xp","stage","hero"]):
		return {}
	var data := defaults()
	for key in data:
		if not src.has(key):
			continue
		var val = src[key]
		if key=="wall_plans":
			data[key]=Plans.read_ids(val)
			continue
		if key=="checkpoint":
			if val is String and val.length()<=65536:
				data[key] = val
			continue
		if data[key] is bool:
			if not val is bool:
				return {}
			data[key] = val
		elif data[key] is Array:
			# The first three chapters retain their original mission IDs.
			if key=="stars" and val is Array and src.version<3 and val.size()==15:
				val=val.duplicate()
				while val.size()<Map.LEVELS.size():
					val.append(0)
			if key=="units" and val is Array and src.version<4 and val.size()==6:
				val=val+[1,1,1]
			if not val is Array or val.size()!=data[key].size():
				return {}
			for i in range(val.size()):
				var cap := Growth.slot_limit(key)
				if key=="honors":
					cap = 63
				elif key=="items":
					cap = 12
				elif key=="stock":
					cap = 3 if i in [1,2,3] else 1
				elif key=="medals":
					cap = 1000000
				if not number(val[i]) or val[i]>cap:
					return {}
				if key in ["leaders","units"] and val[i]<1:
					return {}
				data[key][i] = int(val[i])
		else:
			if not number(val):
				return {}
			data[key] = int(val)
	data.version=VERSION
	for mission in range(data.honors.size()):
		var mask: int=data.honors[mission]
		if not Pacts.valid(mask) or (mask!=0 and not Pacts.unlocked(data,mission)):
			return {}
	if not Growth.Marks.valid(data.marks,Pacts.total(data.honors)):
		return {}
	if data.party>=Growth.PARTIES.size():
		return {}
	for team in range(Growth.PARTIES.size()):
		if not Growth.Deployment.valid(Growth.Deployment.extract(data.deployments,team)):
			return {}
	for key in Growth.PARTIES:
		if not Growth.C.valid_lineup(data[key]):
			return {}
	for h in range(3):
		if not Growth.Stars.valid(data.leaders[h],data.constellations.slice(h*3,h*3+3)):
			return {}
	if data.equipped>3 or (data.equipped>0 and data.items[data.equipped-1]<=0):
		return {}
	if data.voyage_clear>Trials.Voyage.MAX_DEPTH or data.voyage_waves>9 or data.charted>=64:
		return {}
	if data.quality>2 or data.talent>3 or data.hero>2 or not Map.room(data.stage,data.stars):
		return {}
	for slot in data.slots:
		if slot and (data.gear[slot-1]<1 or data.slots.count(slot)>1):
			return {}
	return data

# Mutations publish only after the new JSON can be read back. Keep one older snapshot.
func commit(next: Dictionary) -> bool:
	var checked := validate(next)
	if checked.is_empty() or readonly:
		return false
	if path!="":
		var tmp := path+".new"
		var backup := path+".bak"
		var stream := FileAccess.open(tmp,FileAccess.WRITE)
		if stream==null:
			return false
		stream.store_string(JSON.stringify(checked))
		stream.flush()
		var ok := stream.get_error()==OK
		stream.close()
		if not ok or validate(JSON.parse_string(FileAccess.get_file_as_string(tmp)))!=checked:
			return false
		if FileAccess.file_exists(path):
			if not recovered and DirAccess.copy_absolute(path,backup)!=OK:
				return false
		if DirAccess.rename_absolute(tmp,path)!=OK:
			return false
		if not FileAccess.file_exists(backup):
			DirAccess.copy_absolute(path,backup)
		recovered = false
	p = checked
	return true

func update(changes: Dictionary) -> bool:
	var next := p.duplicate(true)
	next.merge(changes,true)
	return commit(next)

func stars() -> int:
	var result := 0
	for n in p.stars:
		result += n
	return result

func level() -> int:
	return 1+int((sqrt(1+p.xp/25.0)-1)*.5)

func settle(battle) -> Dictionary:
	if battle.kind==Trials.Kind.DRILL or battle.reward_claimed or battle.state not in ["won","lost","retired"]:
		return {}
	var next := p.duplicate(true)
	var id: int = battle.mission
	var victory: bool = battle.state=="won"
	var rank := 0
	if victory:
		rank = 1+int(battle.gate*2>=battle.max_gate)+int(battle.gate==battle.max_gate)
	var is_first: bool = victory and next.stars[id]==0
	var summary := ""
	var bonus := 0
	if battle.kind==Trials.Kind.VOYAGE and battle.depth>Trials.Voyage.highest(p):
		return {"saved":false,"gold":0,"xp":0,"first":false}
	if battle.oaths:
		if battle.kind!=Trials.Kind.STORY or not Pacts.valid(battle.oaths) or not Pacts.unlocked(next,id):
			return {"saved":false,"gold":0,"xp":0,"first":false}
		var receipt=Pacts.record(next,battle)
		summary=receipt.summary
		bonus=receipt.bonus
		is_first=false
	elif battle.kind!=Trials.Kind.STORY:
		var record := Trials.record(next,battle)
		summary = record.summary
		bonus = record.bonus
		is_first = record.first
	else:
		next.stars[id] = maxi(rank,next.stars[id])
		bonus = int(victory)*(30+id*2+rank*5)
	var coins: int = int(battle.kills*.34)+bonus+int(is_first)*80
	var earned: int = int(battle.kills*.55)+int(victory)*34
	next.gold += coins
	next.xp += earned
	next.checkpoint = ""
	next.runs += 1
	next.wins += int(victory)
	next.kills += battle.kills
	next.merges += battle.merges
	next.breaks += battle.interrupted
	if not commit(next):
		return {"saved":false,"gold":0,"xp":0,"first":false}
	battle.reward_claimed = true
	return {"saved":true,"gold":coins,"xp":earned,"first":is_first,"summary":summary}
