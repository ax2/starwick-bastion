extends RefCounted

# Stable indices keep every pre-v0.22 guard on its original lane. New cells
# are appended, so expansion never changes a defender's identity or cooldown.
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

func adjacent(a: int,b: int) -> bool:
	var step:Vector2i=cells[a]-cells[b]
	return absi(step.x)+absi(step.y)==1

func can_add(col: int) -> bool:
	return col>=0 and col<WIDTH and heights[col]<HEIGHT

func price() -> int:
	return 12+4*extra.size()

func add(col: int) -> bool:
	if not can_add(col):
		return false
	cells.append(Vector2i(col,heights[col]))
	extra.append(col)
	heights[col]+=1
	rows=maxi(rows,heights[col])
	return true

func vacancy(board: Array) -> int:
	for index in range(board.size()-1,BASE-1,-1):
		if board[index]==null:
			return index
	return board.find(null)
