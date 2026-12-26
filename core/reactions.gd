class_name Reactions
extends RefCounted
## Chain reactions. An activated block sends its trigger to blocks in its radius. The table below
## says what each trigger does to each material. Everything runs through one queue with its own
## clock, so a chain always gives the same result at every frame rate.
##
## A chain always ends: a block activates once per chain, every reaction uses up a hit or the block,
## and ice can melt only once.

## "trigger > material": result. Results are the _do_* functions.
const TABLE: Dictionary[String, String] = {
	"electric > water": "electrify",
	"electric > steel": "conduct",
	"electric > explosive": "destroy",
	"electric > firework": "destroy",
	"explosive > explosive": "destroy",
	"explosive > glass": "shatter",
	"explosive > water": "destroy",
	"fire > wood": "burn",
	"fire > ice": "melt",
	"fire > explosive": "fuse",
	"fire > firework": "fuse",
	"fire > balloon": "pop",
	"fire > water": "steam",
	"water > fire": "steam",
	"water > sand": "collapse",
	"water > electric": "destroy"}

## What a trigger does to materials that are not in the table. Fire and water only act on
## materials that react to them.
const DEFAULTS: Dictionary[String, String] = {
	"electric": "hit", "shock": "hit", "explosive": "destroy", "firework": "hit", "steam": "hit",
	"bell": "weaken", "fire": "", "water": ""}

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
const ALL_HITS := 99


class Chain:
	## Reactions so far. Blocks that are only damaged do not count.
	var length := 0
	var destroyed := 0
	var drops := 0
	var pending := 0
	var seen: Dictionary[GameSim.Block, bool] = {}


class Task:
	var at := 0.0
	var order := 0
	var chain: Chain
	var trigger := ""
	## Set when the result is already decided.
	var result := ""
	var cell := Vector2i.ZERO
	var block: GameSim.Block
	var from := Vector2.ZERO


static var _offsets: Dictionary[float, Array] = {}

var clock := 0.0
var _tasks: Array[Task] = []
var _order := 0


static func result_of(trigger: String, material: String) -> String:
	return TABLE.get("%s > %s" % [trigger, material], DEFAULTS[trigger])


func busy() -> bool:
	return not _tasks.is_empty()


func clear() -> void:
	_tasks.clear()


func advance(sim: GameSim, dt: float) -> void:
	clock += dt
	while not _tasks.is_empty() and _tasks[0].at <= clock:
		var task: Task = _tasks.pop_front()
		_run(sim, task)
		task.chain.pending -= 1
		if task.chain.pending == 0:
			sim.chain_ended(task.chain)


## Starts or continues a chain at a block that was just hit or destroyed.
func activate(sim: GameSim, chain: Chain, cell: Vector2i, block: GameSim.Block, at: float) -> void:
	if chain == null:
		chain = Chain.new()
		chain.destroyed = int(sim.bricks.get(cell) != block)
	if chain.seen.has(block):
		return
	_count(sim, chain, cell, block)
	var step := sim.tuning.chain_step
	var here := GameSim.block_rect(cell, block).get_center()
	var radius := Materials.value(block.id, "radius", sim.tuning, 0.0)
	match Materials.TABLE[block.id].effect:
		"explode":
			sim.effect("blast", here, here, chain, radius + 12.0 * (maxi(block.size.x, block.size.y) - 1))
			for c in _near(sim, cell, radius, block.size):
				_send(chain, "explosive", c, sim.bricks[c], here, at + step)
		"rocket":
			sim.effect("rocket", here, Vector2(here.x, GameSim.TOP), chain, step)
			var sent: Dictionary[Vector2i, bool] = {}
			for y in range(cell.y - 1, -1, -1):
				for x in block.size.x:
					var c := sim.anchor(Vector2i(cell.x + x, y))
					if c.x < 0 or sent.has(c):
						continue
					sent[c] = true
					_send(chain, "firework", c, sim.bricks[c], here, at + step * (cell.y - y))
		"lightning":
			sim.effect("spark", here, here, chain, radius)
			var targets := _near(sim, cell, radius, block.size)
			# Conductive ones first. The order inside each group stays: nearest first.
			var chosen := targets.filter(func(c: Vector2i) -> bool: return Materials.has(sim.bricks[c].id, "conducts"))
			chosen.append_array(targets.filter(func(c: Vector2i) -> bool: return not Materials.has(sim.bricks[c].id, "conducts")))
			for c: Vector2i in chosen.slice(0, sim.tuning.electric_targets):
				_send(chain, "electric", c, sim.bricks[c], here, at + step)
		"splash":
			sim.effect("splash", here, here, chain, radius)
			for c in _near(sim, cell, radius, block.size):
				_send(chain, "water", c, sim.bricks[c], here, at + step)
		"ignite":
			sim.effect("flame", here, here, chain, radius)
			for c in _near(sim, cell, radius, block.size):
				_send(chain, "fire", c, sim.bricks[c], here, at + step)
		"ring":
			sim.effect("ring", here, here, chain, radius)
			for c in _near(sim, cell, radius, block.size):
				_send(chain, "bell", c, sim.bricks[c], here, at + step)
	if chain.pending == 0:
		sim.chain_ended(chain)


func _count(sim: GameSim, chain: Chain, cell: Vector2i, block: GameSim.Block) -> void:
	chain.seen[block] = true
	chain.length += 1
	sim.chain_grew(chain, cell)


func _run(sim: GameSim, task: Task) -> void:
	# The ball may have destroyed it in the meantime.
	if sim.bricks.get(task.cell) != task.block:
		return
	var result := task.result if task.result != "" else result_of(task.trigger, task.block.id)
	var here := GameSim.block_rect(task.cell, task.block).get_center()
	var chain := task.chain
	var step := sim.tuning.chain_step
	match result:
		"hit":
			_link(sim, task, here)
			sim.damage(task.cell, 1, chain, task.at)
		"destroy":
			_link(sim, task, here)
			sim.damage(task.cell, ALL_HITS, chain, task.at)
		"weaken":
			if task.block.hits > 1 and not Materials.is_solid(task.block.id):
				sim.damage(task.cell, 1, chain, task.at)
		"electrify":
			_link(sim, task, here)
			_electrify(sim, task)
		"conduct":
			_link(sim, task, here)
			_conduct(sim, task)
		"shatter":
			var wave := _group(sim, task.cell)
			for c in wave:
				if not chain.seen.has(sim.bricks[c]):
					chain.seen[sim.bricks[c]] = true
					_send(chain, "", c, sim.bricks[c], here, task.at + wave[c] * step, "react")
		"burn":
			if chain.seen.has(task.block):
				return
			_count(sim, chain, task.cell, task.block)
			sim.effect("flame", task.from, here, chain, 0.0)
			task.block.burning = true
			_send(chain, "", task.cell, task.block, here, task.at + step, "burnt")
		"burnt":
			sim.remove(task.cell, chain)
			for c in _near(sim, task.cell, sim.tuning.fire_radius, task.block.size):
				_send(chain, "fire", c, sim.bricks[c], here, task.at + step)
		"melt":
			sim.effect("flame", task.from, here, chain, 0.0)
			_count(sim, chain, task.cell, task.block)
			sim.transform(task.cell, "water")
			# The new water may react once more.
			chain.seen.erase(task.block)
		"fuse":
			if not task.block.burning:
				task.block.burning = true
				sim.effect("flame", task.from, here, chain, 0.0)
				_send(chain, "", task.cell, task.block, here, task.at + sim.tuning.fuse_time, "destroy")
		"steam":
			_count(sim, chain, task.cell, task.block)
			sim.effect("steam", here, here, chain, sim.tuning.water_radius)
			sim.remove(task.cell, chain)
			for c in _near(sim, task.cell, sim.tuning.water_radius, task.block.size):
				_send(chain, "steam", c, sim.bricks[c], here, task.at + step)
		"pop", "collapse", "react":
			_count(sim, chain, task.cell, task.block)
			sim.remove(task.cell, chain)


## The whole pool bursts in a wave, then every block touching it takes one hit.
func _electrify(sim: GameSim, task: Task) -> void:
	var chain := task.chain
	var step := sim.tuning.chain_step
	var pool := _group(sim, task.cell)
	var touched: Dictionary[Vector2i, bool] = {}
	for c in pool:
		var block := sim.bricks[c]
		if chain.seen.has(block):
			continue
		chain.seen[block] = true
		var here := GameSim.block_rect(c, sim.bricks[c]).get_center()
		sim.effect("spark", here, here, chain, 14.0)
		_send(chain, "", c, block, here, task.at + pool[c] * step, "react")
		for next in _beside(sim, c):
			if not pool.has(next) and not touched.has(next):
				touched[next] = true
				_send(chain, "shock", next, sim.bricks[next], here, task.at + (pool[c] + 1) * step)


## Current runs through connected steel to every block behind it. The steel stays whole.
func _conduct(sim: GameSim, task: Task) -> void:
	var chain := task.chain
	if chain.seen.has(task.block):
		return
	var step := sim.tuning.chain_step
	var metal := _group(sim, task.cell)
	var touched: Dictionary[Vector2i, bool] = {}
	for c in metal:
		chain.seen[sim.bricks[c]] = true
		var here := GameSim.block_rect(c, sim.bricks[c]).get_center()
		sim.effect("spark", here, here, chain, 14.0)
		for next in _beside(sim, c):
			if not metal.has(next) and not touched.has(next):
				touched[next] = true
				_send(chain, "electric", next, sim.bricks[next], here, task.at + (metal[c] + 1) * step)


## Shows the way from the trigger to its target.
func _link(sim: GameSim, task: Task, here: Vector2) -> void:
	if task.trigger in ["electric", "shock"]:
		sim.effect("arc", task.from, here, task.chain, 0.0)


func _send(chain: Chain, trigger: String, cell: Vector2i, block: GameSim.Block, from: Vector2, at: float, result: String = "") -> void:
	if trigger != "" and result == "" and result_of(trigger, block.id) == "" and block.id != "ice":
		return
	var task := Task.new()
	task.at = at
	task.order = _order
	task.chain = chain
	task.trigger = trigger
	task.result = result
	task.cell = cell
	task.block = block
	task.from = from
	_order += 1
	chain.pending += 1
	# Sorted by time, then by order of creation.
	var i := _tasks.size()
	while i > 0 and _tasks[i - 1].at > at:
		i -= 1
	_tasks.insert(i, task)


## Blocks with a cell whose centre is within the radius of a cell of the source, nearest first, then
## from the top left. A bigger source therefore reaches further.
static func _near(sim: GameSim, cell: Vector2i, radius: float, size: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if sim.cover.is_empty() and size == Vector2i.ONE:
		# Only small blocks: the usual case, and full grids ask for it very often.
		for offset in _offsets_within(radius):
			if sim.bricks.has(cell + offset):
				found.append(cell + offset)
		return found
	for own in GameSim.cells_of(cell, size):
		for offset in _offsets_within(radius):
			var at := sim.anchor(own + offset)
			if at.x >= 0 and at != cell and at not in found:
				found.append(at)
	return found


## Blocks that share an edge with this one.
static func _beside(sim: GameSim, cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if sim.cover.is_empty():
		for side in SIDES:
			if sim.bricks.has(cell + side):
				found.append(cell + side)
		return found
	for own in GameSim.cells_of(cell, sim.bricks[cell].size):
		for side in SIDES:
			var at := sim.anchor(own + side)
			if at.x >= 0 and at != cell and at not in found:
				found.append(at)
	return found


## Sorted once for each radius, because full grids ask for this hundreds of times in a frame.
static func _offsets_within(radius: float) -> Array[Vector2i]:
	if _offsets.has(radius):
		return _offsets[radius]
	var found: Array[Vector2i] = []
	var reach := Vector2i((Vector2(radius, radius) / GameSim.CELL).floor())
	for y in range(-reach.y, reach.y + 1):
		for x in range(-reach.x, reach.x + 1):
			var c := Vector2i(x, y)
			if c != Vector2i.ZERO and _distance(c, Vector2i.ZERO) <= radius:
				found.append(c)
	found.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := _distance(a, Vector2i.ZERO)
		var db := _distance(b, Vector2i.ZERO)
		if not is_equal_approx(da, db):
			return da < db
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	_offsets[radius] = found
	return found


static func _distance(a: Vector2i, b: Vector2i) -> float:
	return (Vector2(a - b) * GameSim.CELL).length()


## Blocks of the same material connected by shared edges, with their distance in steps.
static func _group(sim: GameSim, start: Vector2i) -> Dictionary[Vector2i, int]:
	var id := sim.bricks[start].id
	var found: Dictionary[Vector2i, int] = {start: 0}
	var queue: Array[Vector2i] = [start]
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		for next in _beside(sim, c):
			if not found.has(next) and sim.bricks[next].id == id:
				found[next] = found[c] + 1
				queue.append(next)
	return found
