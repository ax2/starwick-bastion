extends RefCounted

# Stable indices keep every pre-v0.22 guard on its original lane. New cells
# are appended in construction order. Removing an empty extra cell does
# not change any remaining defender's coordinates within its lane.
const WIDTH:=6
const HEIGHT:=4
const BASE:=12
const LIMIT:=WIDTH*HEIGHT
const START=[
	Vector2i(0,0),Vector2i(2,0),Vector2i(5,0),
	Vector2i(0,1),Vector2i(3,1),Vector2i(5,1),
	Vector2i(1,1),Vector2i(2,1),Vector2i(4,1),
	Vector2i(1,0),Vector2i(3,0),Vector2i(4,0)
]
var cells:=START.duplicate()
var extra:=[]
var heights:=[2,2,2,2,2,2]
var rows:=2
var lane_rows:=[2,2,2]

static func valid(history: Variant) -> bool:
	if not history is Array or history.size()>LIMIT-BASE:
		return false
	var counts:=[0,0,0,0,0,0]
	for col in history:
		if not col is int or col<0 or col>=WIDTH:
			return false
		counts[col]+=1
		if counts[col]>HEIGHT-2:
			return false
	return true

func lane(i: int) -> int:
	return cells[i].x>>1

func row(i: int) -> int:
	return cells[i].y

# Elevation is counted up from the command bar. Front-row reach and
# bonuses use row(), while neighboring lanes may have different heights.
func elevation(i: int) -> int:
	return lane_rows[lane(i)]-row(i)-1

func adjacent(a: int,b: int) -> bool:
	return absi(cells[a].x-cells[b].x)+absi(elevation(a)-elevation(b))==1

func can_add(col: int) -> bool:
	return col>=0 and col<WIDTH and heights[col]<HEIGHT

static func invested(count:int) -> int:
	# 12 + 16 + ... + (12 + 4 * (count - 1)).
	return count*(10+2*count)

func price() -> int:
	return invested(extra.size()+1)-invested(extra.size())

func add(col: int) -> bool:
	if not can_add(col):
		return false
	cells.append(Vector2i(col,heights[col]))
	extra.append(col)
	heights[col]+=1
	refresh(col)
	return true

func refresh(col:int) -> void:
	var left:=col&~1
	lane_rows[col>>1]=maxi(heights[left],heights[left+1])
	rows=lane_rows.max()

func end_slot(col:int) -> int:
	if col<0 or col>=WIDTH or heights[col]<=2:
		return -1
	return BASE+extra.rfind(col)

func rebate() -> int:
	return invested(extra.size())-invested(extra.size()-1) if not extra.is_empty() else 0

func remove_end(col:int) -> int:
	var slot:=end_slot(col)
	if slot>=0:
		extra.remove_at(slot-BASE)
		cells.remove_at(slot)
		heights[col]-=1
		refresh(col)
	return slot

static func reindex_effects(events:Array,removed:int) -> void:
	for i in range(events.size()-1,-1,-1):
		var event=events[i]
		if event.get("slot",-1)==removed or event.get("other",-1)==removed:
			events.remove_at(i)
			continue
		if event.get("slot",-1)>removed:
			event.slot-=1
		if event.get("other",-1)>removed:
			event.other-=1

# Folded routing only considers the requested two columns. Keep the
# ordinary new-extension priority for the tap-to-summon command below.
func lane_vacancy(board:Array,route:int) -> int:
	var best:=-1
	var distance:=LIMIT
	for i in range(board.size()):
		if board[i]!=null or lane(i)!=route:
			continue
		var rank:int=row(i)*WIDTH+cells[i].x
		if rank<distance:
			best=i
			distance=rank
	return best

func vacancy(board: Array) -> int:
	for index in range(board.size()-1,BASE-1,-1):
		if board[index]==null:
			return index
	return board.find(null)
