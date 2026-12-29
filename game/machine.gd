class_name Machine
extends RefCounted
## One path tile or workbench standing on the ground.

## A place where runes enter or leave: the tile, and the direction they travel.
class Port:
	var x: int
	var y: int
	var dir: int

	func _init(px: int, py: int, d: int) -> void:
		x = px
		y = py
		dir = d

## A goblin on a path tile. progress runs from 0 at the back edge to 1 at the front.
class Goblin:
	static var born := 0

	var code := ""                   ## The rune or ink in its hands. "" if they are empty.
	var progress: float
	var dir: int                     ## The way it was walking when it stepped on this tile.
	var traded := false              ## It has looked around for benches on this tile.
	var number: int                  ## Drawing only: picks its clothes and its step.

	func _init(p: float, d: int) -> void:
		progress = p
		dir = d
		number = born
		born += 1

## Paths that lead back to where they start, and the goblins who walk them.
class Loop:
	var tiles: Array = []            ## [Machine, direction] pairs. The direction only matters on footbridges.
	var wanted := 0                  ## How many goblins should walk here.
	var walking := 0
	var laden := 0                   ## How many of them carry something.
	var has_bench := false           ## Fetches from a bench, not only from pits.

## A path that leads onto this one, and the tile and direction it feeds from.
class Source:
	var machine: Machine
	var x: int
	var y: int
	var dir: int

var type: int
var x: int
var y: int
var dir: int
var cells: Array[Vector2i] = []
var inputs: Array[Port] = []
var outputs: Array[Port] = []

# Paths, footbridges, signposts and ziplines hold goblins in queues, front one first.
var queue: Array[Goblin] = []
var queue2: Array[Goblin] = []      ## Footbridges only: the up and down line.
var sources: Array[Source] = []
var loop: Loop = null               ## Null if goblins cannot get back from here. They stay away then.
var loop2: Loop = null              ## Footbridges only: the up and down line.
var joins := 0                      ## Drawing only: which sides the path runs on to, one bit for each direction.
var last_dir := -1                  ## Who went last, so that side paths take turns.
var next_out := 0                   ## Signposts only.

# Benches take runes into slots, work, and hold the result until it can leave.
var slots: Array = [[], []]
var ready: Array = []               ## Results: [code, Port].
var working: Array = []             ## The same, while the work goes on.
var is_working := false
var job := ""                       ## Drawing only: what is being made.
var countdown := 0.0
var clash := false                  ## Joining and stacking benches: a piece is waiting that cannot join its partner.
var waiting := 0.0                  ## Seconds that a result has lain here.
var pulse := 0.0                    ## Drawing only: the little bump when something happens.

# Ziplines.
var lift_to: Machine = null
var lift_span := 0
var cable: Array[Goblin] = []


func _init(t: int, px: int, py: int, d: int) -> void:
	type = t
	x = px
	y = py
	turn_to(d)


func turn_to(d: int) -> void:
	dir = d
	cells = cells_for(type, x, y, d)
	inputs = _ports("in")
	outputs = _ports("out")


func covers_several() -> bool:
	return Data.FOOTPRINTS.has(type)


## Something goblins walk on, rather than a bench they work at.
func is_path() -> bool:
	return Data.is_path(type)


## The goblins crossing this tile in a direction.
func line(d: int) -> Array[Goblin]:
	return queue2 if type == Data.CROSSING and d % 2 else queue


func loop_for(d: int) -> Loop:
	return loop2 if type == Data.CROSSING and d % 2 else loop


func forget() -> void:
	sources.clear()
	lift_to = null
	loop = null
	loop2 = null


static func step(px: int, py: int, d: int, forward: int, right: int) -> Vector2i:
	var r := (d + 1) % 4
	return Vector2i(px + forward * Data.DX[d] + right * Data.DX[r], py + forward * Data.DY[d] + right * Data.DY[r])


static func cells_for(t: int, px: int, py: int, d: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if Data.FOOTPRINTS.has(t):
		for c in Data.FOOTPRINTS[t].cells:
			out.append(step(px, py, d, c[0], c[1]))
	else:
		out.append(Vector2i(px, py))
	return out


## The smallest rectangle round a bench, in tiles.
static func bounds(t: int, px: int, py: int, d: int) -> Rect2i:
	var r := Rect2i(px, py, 1, 1)
	for c in cells_for(t, px, py, d):
		r = r.merge(Rect2i(c, Vector2i.ONE))
	return r


func _ports(side: String) -> Array[Port]:
	var out: Array[Port] = []
	if Data.FOOTPRINTS.has(type):
		for p in Data.FOOTPRINTS[type][side]:
			var c := step(x, y, dir, p[0], p[1])
			out.append(Port.new(c.x, c.y, (dir + (p[2] if p.size() > 2 else 0)) % 4))
	elif side == "out":
		var dirs: Array = []
		match type:
			Data.CROSSING: dirs = [0, 1, 2, 3]
			Data.SPLITTER: dirs = [dir, (dir + 3) % 4, (dir + 1) % 4]
			Data.VOID: pass
			_: dirs = [dir]
		for d in dirs:
			out.append(Port.new(x, y, d))
	return out
