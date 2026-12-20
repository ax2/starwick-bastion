extends RefCounted

# Baseline policy for reproducible simulations. Does not inspect forthcoming RNG.
static func act(g):
	if g.summon():
		return
	for a in range(g.board.size()):
		for b in range(g.board.size()):
			if g.pair(a,b):
				g.move(a,b)
				return
	if g.board.find(null)<0 and g.mana>g.price():
		var weak := 0
		for j in range(1,g.board.size()):
			if g.board[j].star<g.board[weak].star:
				weak=j
		g.sell(weak)
