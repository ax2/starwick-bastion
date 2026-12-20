extends RefCounted

# START also describes legacy nine-slot and two-rank boards. Keep the
# relative order of surviving cells, then append new ones in build order.
const WIDTH:=6
const HEIGHT:=4
const BASE:=12   # Number of free positions, independent of current shape.
const LIMIT:=WIDTH*HEIGHT
const START=[
	Vector2i(0,0),Vector2i(2,0),Vector2i(5,0),
	Vector2i(0,1),Vector2i(3,1),Vector2i(5,1),
	Vector2i(1,1),Vector2i(2,1),Vector2i(4,1),
	Vector2i(1,0),Vector2i(3,0),Vector2i(4,0)
]
var withdrawn:=0
var originals:=BASE
var cells:=START.duplicate()
var extra:=[]
var heights:=[2,2,2,2,2,2]
var rows:=2
var lane_rows:=[2,2,2]

# Bit i means the original second-row slot of column i was removed.
# If rebuilt, its replacement is recorded in extra like any other cell.
func _init(mask:=0):
	withdrawn=mask
	if not mask:
		return
	for i in range(cells.size()-1,-1,-1):
		var c:Vector2i=cells[i]
		if c.y==1 and mask & (1<<c.x):
			cells.remove_at(i)
			heights[c.x]=1
	originals=cells.size()
	for col in [0,2,4]:
		refresh(col)

static func retained(mask:int) -> int:
	var size:=BASE
	for col in range(WIDTH):
		size-=(mask>>col)&1
	return size

static func valid(history: Variant,mask:Variant=0) -> bool:
	if not mask is int or mask<0 or mask>=(1<<WIDTH):
		return false
	if not history is Array or history.size()>LIMIT-retained(mask):
		return false
	var counts:=[0,0,0,0,0,0]
	for col in history:
		if not col is int or col<0 or col>=WIDTH:
			return false
		counts[col]+=1
		if counts[col]>HEIGHT-2+((mask>>col)&1):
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
	return count*(10+2*count) if count>0 else 0

# Convenience summons can only build within the existing free allowance.
# Fill an uneven lane first, keeping the other lanes as short as possible.
func free_column(route:=-1) -> int:
	if route< -1 or route>=lane_rows.size() or cells.size()>=BASE:
		return -1
	var best:=-1
	var score:=100
	for col in range(WIDTH):
		var side:=col>>1
		if (route!=-1 and side!=route) or not can_add(col):
			continue
		var rank:int=heights[col]+int(heights[col]==lane_rows[side])*HEIGHT
		if rank<score:
			best=col
			score=rank
	return best

func price() -> int:
	var n:=cells.size()-BASE
	return invested(n+1)-invested(n)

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
	return originals+extra.rfind(col)

func rebate() -> int:
	var n:=cells.size()-BASE
	return invested(n)-invested(n-1)

func remove_end(col:int) -> int:
	var slot:=end_slot(col)
	if slot>=0:
		extra.remove_at(slot-originals)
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
	for index in range(board.size()-1,originals-1,-1):
		if board[index]==null:
			return index
	return board.find(null)
