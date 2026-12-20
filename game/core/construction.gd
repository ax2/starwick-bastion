extends RefCounted

const Wall=preload("res://core/rampart.gd")
var origin:=[]
var mask:=0
var investment:=0
var minimum:=[]
var proposal:=[]
var past:=[]
var removed:=[]

# Consider every occupied cell, not just the tail. A unit on the fourth
# row protects the empty third row underneath it, too.
static func floors(g) -> Array:
	var low:=[1,1,1,1,1,1]
	for i in range(g.board.size()):
		if g.board[i]!=null:
			var p:Vector2i=g.ramp.cells[i]
			low[p.x]=maxi(low[p.x],p.y+1)
	return low

func begin(g):
	origin=g.ramp.extra.duplicate()
	mask=g.ramp.withdrawn
	investment=Wall.invested(g.board.size()-Wall.BASE)
	minimum=floors(g)
	proposal=g.ramp.heights.duplicate()
	past.clear()
	removed.clear()

static func allowed(heights:Variant,low:Array) -> bool:
	if not heights is Array or heights.size()!=Wall.WIDTH or low.size()!=Wall.WIDTH:
		return false
	for col in range(Wall.WIDTH):
		if not heights[col] is int or heights[col]<low[col] or heights[col]>Wall.HEIGHT:
			return false
	return true

static func capacity(heights:Array) -> int:
	return heights.reduce(func(total:int,level:int):return total+level,0)

func quote(values:Array=proposal) -> int:
	var count:=capacity(values)-Wall.BASE
	return Wall.invested(count)-investment

func stage(heights:Array) -> bool:
	if not allowed(heights,minimum) or proposal==heights:
		return false
	past.append(proposal)
	if past.size()>32:
		past.pop_front()
	proposal=heights.duplicate()
	return true

func resize_column(col:int,by:int) -> bool:
	if col<0 or col>=Wall.WIDTH:
		return false
	var next:=proposal.duplicate()
	next[col]+=by
	return stage(next)

func trim_extensions() -> Array:
	var result:=[]
	for col in range(Wall.WIDTH):
		result.append(maxi(minimum[col],mini(2,proposal[col])))
	return result

func undo():
	if not past.is_empty():
		proposal=past.pop_back()

# Spend only the preview budget. Favor short columns on the smallest
# front first. No money or positions change until apply() succeeds.
func balanced(mana:int) -> Array:
	var next:=proposal.duplicate()
	var limit:=investment+mana
	var n:=capacity(next)-Wall.BASE
	while n<Wall.LIMIT-Wall.BASE and Wall.invested(n+1)<=limit:
		var best:=-1
		var best_score:=1000
		for col in range(Wall.WIDTH):
			if next[col]>=Wall.HEIGHT:
				continue
			var score:int=next[col]*10+next[col^1]
			if score<best_score:
				best_score=score
				best=col
		if best<0:
			break
		next[best]+=1
		n+=1
	return next

func apply(g) -> bool:
	removed.clear()
	if not g.can_play() or g.ramp.withdrawn!=mask or g.ramp.extra!=origin or not allowed(proposal,floors(g)):
		return false
	var payment:=quote()
	if g.ramp.heights==proposal or g.mana<payment:
		return false

	# Build the replacement off the live board. Preserve the order of all
	# retained entries, and preserve unit objects (attack timers and charges).
	var next_mask:=mask
	for col in range(Wall.WIDTH):
		if proposal[col]==1:
			next_mask|=1<<col
	var wall:=Wall.new(next_mask)
	var board:=[]
	for i in range(g.board.size()):
		var p:Vector2i=g.ramp.cells[i]
		if p.y<proposal[p.x]:
			if i>=g.ramp.originals:
				wall.add(p.x)
			board.append(g.board[i])
		else:
			removed.append(i)
	for row in range(1,Wall.HEIGHT):
		for col in range(Wall.WIDTH):
			if proposal[col]>row and wall.heights[col]==row:
				wall.add(col)
				board.append(null)
	if wall.heights!=proposal or board.size()!=wall.cells.size():
		removed.clear()
		return false
	g.board=board
	g.ramp=wall
	g.mana-=payment
	removed.reverse()
	reindex(g.events)
	return true

func reindex(events:Array):
	for i in removed:
		Wall.reindex_effects(events,i)
