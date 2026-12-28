class_name Machine
extends RefCounted
## One belt or machine standing on the floor.

## A place where shapes enter or leave: the tile, and the direction they travel.
class Port:
	var x: int
	var y: int
	var dir: int

	func _init(px: int, py: int, d: int) -> void:
		x = px
		y = py
		dir = d

## A shape riding on a tile. progress runs from 0 at the back edge to 1 at the front.
class Item:
	var code: String
	var progress: float
	var dir: int

	func _init(c: String, p: float, d: int) -> void:
		code = c
		progress = p
		dir = d

## A neighbour that feeds this belt, and the tile and direction it feeds from.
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

# Belts, crossings, splitters and lifts carry items in queues, front one first.
var queue: Array[Item] = []
var queue2: Array[Item] = []        ## Crossings only: the up and down line.
var sources: Array[Source] = []
var bend := 0                       ## Belts only: 0 straight, 1 and 3 curves.
var last_dir := -1                  ## Who went last, so that feeders take turns.
var held := false                   ## The front shape is waiting to leave.
var jammed := false
var next_out := 0                   ## Splitters only.

# Machines take shapes into slots, work, and hold the result until it can leave.
var slots: Array = [[], []]
var ready: Array = []               ## Results: [code, Port].
var working: Array = []             ## The same, while the work goes on.
var is_working := false
var countdown := 0.0
var clash := false                  ## Fusers and stackers: a piece is waiting that cannot join its partner.
var pulse := 0.0                    ## Drawing only: the little bump when something happens.

# Lifts.
var lift_to: Machine = null
var lift_span := 0
var cable: Array[Item] = []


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


func forget() -> void:
	sources.clear()
	lift_to = null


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


## The smallest rectangle round a machine, in tiles.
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
