class_name ChainCheck
extends RefCounted
## Sets off every reactive block of a level on its own and measures the chain. Used by the level
## tests and the report. The generator runs single chains to check its own reactive groups.


## Keys: length, destroyed, share (of all destructible blocks), cell. "best" is the chain that destroys
## the most, "reachable" the longest one that a straight shot from the paddle can start.
static func measure(level: Level) -> Dictionary:
	var tuning := Tuning.new()
	tuning.drop_chance = 0.0
	var direct := first_hits(level)
	var none := {"length": 0, "destroyed": 0, "share": 0.0, "cell": Vector2i.ZERO}
	var best := none
	var reachable := none
	var probe := GameSim.new()
	probe.start(level, tuning, 0)
	for cell in probe.bricks:
		if not Materials.has(probe.bricks[cell].id, "effect"):
			continue
		var result := run(level, tuning, cell)
		if result.destroyed > best.destroyed:
			best = result
		if GameSim.cells_of(cell, probe.bricks[cell].size).any(func(c: Vector2i) -> bool: return direct.has(c)) and result.length > reachable.length:
			reachable = result
	return {"best": best, "reachable": reachable}


## One chain, started at one block.
static func run(level: Level, tuning: Tuning, cell: Vector2i) -> Dictionary:
	var sim := GameSim.new()
	sim.start(level, tuning, 0)
	sim.sandbox = true
	sim.hit_brick(cell, true)
	var steps := 0
	while sim.reactions.busy() and steps < 3000:
		sim.step(0.05, 0.0)
		steps += 1
	var length := 0
	for e in sim.events:
		if e.type == GameSim.Ev.CHAIN:
			length = maxi(length, e.length)
	var destroyed := sim.total_bricks - sim.left
	return {"length": length, "destroyed": destroyed, "share": float(destroyed) / sim.total_bricks, "cell": cell}


## The blocks a ball meets first when it flies straight from the paddle or once off a side wall.
static func first_hits(level: Level) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for from in range(50, 600, 10):
		for angle in range(-58, 59, 2):
			var way := Vector2.UP.rotated(deg_to_rad(angle)) * 3.0
			var pos := Vector2(from, 320)
			while pos.y > GameSim.TOP:
				pos += way
				if pos.x < GameSim.LEFT + 5 or pos.x > GameSim.RIGHT - 5:
					way.x = -way.x
					pos.x += way.x * 2.0
				# Three points stand for the width of the ball.
				var hit := false
				for side: float in [0.0, -4.0, 4.0]:
					var cell := Vector2i(((pos + Vector2(side, 0) - GameSim.GRID) / GameSim.CELL).floor())
					if cell.y >= 0 and cell.y < level.rows.size() and cell.x >= 0 and cell.x < Level.COLS and level.rows[cell.y][cell.x] != ".":
						found[cell] = true
						hit = true
						break
				if hit:
					break
	return found
