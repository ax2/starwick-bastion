extends RefCounted

# The order is roster slots 1, 2, 3 and a twin of 1. Cell IDs refer to
# Rampart.START, so a UI reorder can never change an existing save's lanes.
const Wall=preload("res://core/rampart.gd")
const MEMBERS:=[0,1,2,0]
const DEFAULT:=[0,1,2,4]
const FRONT:=[0,1,2,10]
const EXAMPLES:=[DEFAULT,[0,1,2,9],[1,0,2,10],[11,0,1,2]]
const LABELS:=["均衡","守左","守中","守右"]
var cells:=DEFAULT.duplicate()
var past:=[]
var selected:=-1
var wall:=Wall.new()
var compact:=false

# Keep saved coordinates within START. The actual array indices are assigned
# only after optional empty cells have been removed.
static func opening(slots:Array,slim:bool) -> Wall:
	var mask:=0
	if slim:
		mask=(1<<Wall.WIDTH)-1
		for seat in slots:
			var cell:Vector2i=Wall.START[seat]
			if cell.y>0:
				mask&=~(1<<cell.x)
	return Wall.new(mask)

static func linked(shape:Wall,a:int,b:int) -> bool:
	return shape.adjacent(shape.cells.find(Wall.START[a]),shape.cells.find(Wall.START[b]))

static func starting(party:int) -> Array:
	return FRONT if party==0 else DEFAULT

static func valid(slots:Variant) -> bool:
	if not slots is Array or slots.size()!=MEMBERS.size():
		return false
	var used:=0
	for slot in slots:
		if not slot is int or slot<0 or slot>=Wall.BASE or used & (1<<slot):
			return false
		used|=1<<slot
	return true

static func extract(data:Array,party:int) -> Array:
	return data.slice(party*MEMBERS.size(),(party+1)*MEMBERS.size())

static func flip(slots:Array) -> Array:
	var next:=[]
	for i in slots:
		var p:Vector2i=Wall.START[i]
		next.append(Wall.START.find(Vector2i(Wall.WIDTH-1-p.x,p.y)))
	return next

func begin(slots:Array,slim:=false):
	cells=slots.duplicate()
	compact=slim
	past.clear()
	selected=-1

# The twin is visually and mechanically identical. Swapping the two
# must not leave a spurious change in the undo history or preset marker.
static func equivalent(a:Array,b:Array) -> bool:
	return a==b or (a[1]==b[1] and a[2]==b[2] and a[0]==b[3] and a[3]==b[0])

func replace(next:Array) -> bool:
	return revise(next,compact)

func revise(next:Array,slim:bool) -> bool:
	selected=-1
	if not valid(next) or (compact==slim and equivalent(next,cells)):
		return false
	past.append([cells,compact])
	compact=slim
	if past.size()>32:
		past.pop_front()
	cells=next.duplicate()
	return true

func undo():
	if not past.is_empty():
		var previous:Array=past.pop_back()
		cells=previous[0]
		compact=previous[1]
	selected=-1

func arrange(src:int,dst:int) -> Array:
	var next:=cells.duplicate()
	var member:=cells.find(src)
	if member<0 or src==dst or dst<0 or dst>=Wall.BASE:
		return next
	var other:=cells.find(dst)
	if other>=0:
		next[other]=src
	next[member]=dst
	return next

func tap(index:int) -> bool:
	if selected<0:
		if index in cells:
			selected=index
		return false
	return replace(arrange(selected,index))

func neighbors(slots:Array,roster:Array) -> int:
	var shape:=opening(slots,compact) if compact else wall
	var supported:={}
	for i in range(MEMBERS.size()):
		if roster[MEMBERS[i]]!=7:
			continue
		for j in range(MEMBERS.size()):
			if roster[MEMBERS[j]]!=7 and linked(shape,slots[i],slots[j]):
				supported[slots[j]]=true
	return supported.size()

func counts(slots:Array) -> Array:
	var n:=[0,0,0]
	for k in slots:
		n[wall.lane(k)]+=1
	return n
