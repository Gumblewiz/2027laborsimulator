class_name Factory
extends RefCounted
## The factory floor: what stands where, and how shapes move through it.

signal delivered(code: String)

const N := Data.SIZE
const GAP := 1.0 / Data.BELT_SLOTS   ## The least distance between two shapes on a belt.
const EPS := 1e-6
const FAR := 9.0

var map: PlanetMap
var grid: Array = []                 ## The Machine on each tile, or null.
var machines: Array[Machine] = []    ## Downstream first once sorted, so queues move without gaps.
var counts := {}                     ## How many of each type stand here.
var version := 0                     ## Goes up whenever something is built or removed.
var time := 0.0

# Set by Game whenever upgrades or the planet change.
var belt_speed := 2.0
var machine_speeds: Array[float] = []  ## One for each type in Data.MACHINES.
var dig_speed := 1.0
var dye_speed := 1.0
var max_layers := 1                  ## How high the stacker may go.
var licences := {}

var _dirty := true


func _init(planet_map: PlanetMap) -> void:
	map = planet_map
	grid.resize(N * N)
	machine_speeds.resize(Data.MACHINES.size())
	machine_speeds.fill(1.0)


## Machines point at each other, so let go of them when the floor is thrown away.
func dispose() -> void:
	for m in machines:
		m.forget()
	machines.clear()
	grid.clear()


func at(x: int, y: int) -> Machine:
	return grid[y * N + x] if PlanetMap.inside(x, y) else null


func count(type: int) -> int:
	return counts.get(type, 0)


func add(type: int, x: int, y: int, dir: int) -> Machine:
	var m := Machine.new(type, x, y, dir)
	for c in m.cells:
		if PlanetMap.inside(c.x, c.y):
			grid[c.y * N + c.x] = m
	machines.append(m)
	counts[type] = count(type) + 1
	touch()
	return m


func remove(m: Machine) -> void:
	for c in m.cells:
		if at(c.x, c.y) == m:
			grid[c.y * N + c.x] = null
	machines.erase(m)
	counts[m.type] -= 1
	m.forget()
	touch()


## Turn a machine that covers a single tile, keeping what is on it.
func turn(m: Machine, dir: int) -> void:
	m.turn_to(dir)
	touch()


func touch() -> void:
	_dirty = true
	version += 1


# --- Order of work -----------------------------------------------------------

func _first_tile(m: Machine) -> int:
	var first := N * N
	for c in m.cells:
		first = mini(first, c.y * N + c.x)
	return first


func _sort() -> void:
	_dirty = false
	var tiles := {}
	for m in machines:
		tiles[m] = _first_tile(m)
	machines.sort_custom(func(a: Machine, b: Machine) -> bool: return tiles[a] < tiles[b])
	for m in machines:
		if m.type == Data.LIFT:
			_link_lift(m)
	# Walk downstream from every machine, and list each one after everything it feeds.
	var sorted: Array[Machine] = []
	var seen := {}
	for start in machines:
		if seen.has(start):
			continue
		seen[start] = true
		var stack := [[start, 0]]
		while not stack.is_empty():
			var top: Array = stack[-1]
			var m: Machine = top[0]
			var i: int = top[1]
			if i >= (1 if m.lift_to else m.outputs.size()):
				sorted.append(m)
				stack.pop_back()
				continue
			top[1] = i + 1
			var next := m.lift_to
			if not next:
				var p := m.outputs[i]
				next = at(p.x + Data.DX[p.dir], p.y + Data.DY[p.dir])
			if next and not seen.has(next):
				seen[next] = true
				stack.append([next, 0])
	machines = sorted
	for m in machines:
		if m.type == Data.CROSSING:
			m.sources = _sources(m, [0, 1, 2, 3])
		elif m.type == Data.BELT:
			var l := (m.dir + 1) % 4
			var r := (m.dir + 3) % 4
			m.sources = _sources(m, [m.dir, l, r])
			var back := m.sources.any(func(s: Machine.Source) -> bool: return s.dir == m.dir)
			m.bend = 0
			if not back and m.sources.size() == 1:
				m.bend = 1 if m.sources[0].dir == l else 3


func _link_lift(m: Machine) -> void:
	var target: Machine = null
	for k in range(1, Data.LIFT_RANGE + 1):
		var other := at(m.x + Data.DX[m.dir] * k, m.y + Data.DY[m.dir] * k)
		if other and other.type == Data.LIFT and other.dir == m.dir:
			target = other
			m.lift_span = k - 1
			break
	if target != m.lift_to:
		m.cable.clear()
	m.lift_to = target


func _sources(m: Machine, dirs: Array) -> Array[Machine.Source]:
	var out: Array[Machine.Source] = []
	for d: int in dirs:
		var x := m.x - Data.DX[d]
		var y := m.y - Data.DY[d]
		var other := at(x, y)
		if not other:
			continue
		for p in other.outputs:
			if p.x == x and p.y == y and p.dir == d and not other.lift_to:
				var s := Machine.Source.new()
				s.machine = other
				s.x = x
				s.y = y
				s.dir = d
				out.append(s)
				break
	return out


# --- Handing shapes over -----------------------------------------------------

func _push(queue: Array[Machine.Item], code: String, dir: int, progress: float) -> bool:
	if not queue.is_empty():
		var last := queue[-1]
		if queue.size() >= Data.BELT_SLOTS or last.progress < GAP - EPS:
			return false
		progress = minf(progress, last.progress - GAP)
	queue.append(Machine.Item.new(code, maxf(0, progress), dir))
	return true


## Which input of a machine takes this shape arriving at tile x, y. -1 if none.
func _slot(m: Machine, x: int, y: int, code: String, dir: int) -> int:
	var i := -1
	for k in m.inputs.size():
		var p := m.inputs[k]
		if p.x == x and p.y == y and p.dir == dir:
			i = k
			break
	if i < 0:
		return -1
	var wants_dye := m.type == Data.MIXER or (m.type == Data.PAINTER and i == 1)
	if Shapes.is_dye(code) != wants_dye:
		return -1
	if m.type == Data.EVOLVER and not can_evolve(code):
		return -1
	var slot: Array = m.slots[i]
	if slot.size() > 1:
		return -1
	if m.type == Data.MIXER:
		if not slot.is_empty() and slot[0] != code:
			return -1
		var other: Array = m.slots[1 - i]
		if not other.is_empty():
			var mixed: String = Data.MIXES.get(other[0][1] + code[1], "")
			if mixed == "" or (mixed == "w" and not licences.has("w")):
				return -1
	if m.type == Data.FUSER:  # Refuse a piece that overlaps the one it would be joined to.
		var partners: Array = m.slots[1 - i]
		if partners.size() > slot.size():
			var pair := [code, partners[slot.size()]]
			if Shapes.fuse(pair[i], pair[1 - i]) == "":
				m.clash = true
				return -1
	if m.type == Data.STACKER:  # Refuse what would make the stack too tall.
		var others: Array = m.slots[1 - i]
		var partner := Shapes.layers(others[slot.size()]).size() if others.size() > slot.size() else 1
		if Shapes.layers(code).size() + partner > max_layers:
			m.clash = true
			return -1
	return i


func can_evolve(code: String) -> bool:
	for k: String in Data.EVOLVES_TO:
		if k != "C" and code.contains(k) and not licences.has(Data.EVOLVES_TO[k]):
			return false
	return true


## Try to hand a shape to whatever is one step on. over is how far it has already gone past the edge.
func _give(code: String, dir: int, over: float, from_x: int, from_y: int) -> bool:
	var x := from_x + Data.DX[dir]
	var y := from_y + Data.DY[dir]
	if not PlanetMap.inside(x, y):
		return false
	if PlanetMap.is_ship(x, y):
		delivered.emit(code)
		return true
	var m: Machine = grid[y * N + x]
	if not m:
		return false
	var turn_by := (dir - m.dir + 4) % 4
	match m.type:
		Data.BELT:
			if turn_by == 2:
				return false
			if m.last_dir == dir:  # Feeders take turns.
				for s in m.sources:
					if s.dir != dir and _is_waiting(s):
						return false
			if not _push(m.queue, code, dir, over):
				return false
			m.last_dir = dir
			return true
		Data.CROSSING:
			# One shape on the tile, and whoever went last yields to anyone else who could go.
			if not m.queue.is_empty() or not m.queue2.is_empty() or not _fits(m, code, dir):
				return false
			if m.last_dir == dir:
				for s in m.sources:
					if s.dir != dir:
						var front := _front(s)
						if front and _fits(m, front, s.dir):
							return false
			m.last_dir = dir
			return _push(m.queue2 if dir % 2 else m.queue, code, dir, over)
		Data.SPLITTER, Data.LIFT:
			return turn_by == 0 and _push(m.queue, code, dir, over)
		Data.VOID:
			m.pulse = 1
			return true
	var i := _slot(m, x, y, code, dir)
	if i < 0:
		return false
	m.slots[i].append(code)
	return true


func _ready_at(s: Machine.Source) -> String:
	for r in s.machine.ready:
		if r[1].dir == s.dir and r[1].x == s.x and r[1].y == s.y:
			return r[0]
	return ""


func _source_queue(s: Machine.Source) -> Array[Machine.Item]:
	return s.machine.queue2 if s.machine.type == Data.CROSSING and s.dir % 2 else s.machine.queue


func _is_waiting(s: Machine.Source) -> bool:
	if _ready_at(s):
		return true
	var q := _source_queue(s)
	return not q.is_empty() and (s.machine.held or q[0].progress >= 0.9) \
			and (s.machine.type != Data.CROSSING or q[0].dir == s.dir)


func _front(s: Machine.Source) -> String:
	var r := _ready_at(s)
	if r:
		return r
	return _source_queue(s)[0].code if _is_waiting(s) else ""


## Could this shape leave a crossing in this direction? Keeps a jam on one line from blocking the other.
func _fits(from: Machine, code: String, dir: int) -> bool:
	var x := from.x + Data.DX[dir]
	var y := from.y + Data.DY[dir]
	if not PlanetMap.inside(x, y):
		return false
	if PlanetMap.is_ship(x, y):
		return true
	var m: Machine = grid[y * N + x]
	if not m:
		return false
	var turn_by := (dir - m.dir + 4) % 4
	match m.type:
		Data.BELT: return turn_by != 2 and not (m.queue.size() >= Data.BELT_SLOTS and m.jammed)
		Data.SPLITTER, Data.LIFT: return turn_by == 0 and m.queue.size() < Data.BELT_SLOTS
		Data.CROSSING: return m.queue.is_empty() and m.queue2.is_empty()
		Data.VOID: return true
	return _slot(m, x, y, code, dir) >= 0


## How far the front shape may travel without touching the last shape on the next tile.
func _room(from: Machine, dir: int) -> float:
	var x := from.x + Data.DX[dir]
	var y := from.y + Data.DY[dir]
	if not PlanetMap.inside(x, y):
		return FAR
	var m: Machine = grid[y * N + x]
	if not m:
		return FAR
	if m.type == Data.CROSSING:
		return FAR if m.queue.is_empty() and m.queue2.is_empty() else 1.0
	if m.queue.is_empty():
		return FAR
	var last := m.queue[-1].progress
	var limit := 1 + maxf(0, last - GAP + (0.0 if m.queue.size() >= Data.BELT_SLOTS else EPS))
	return limit - (GAP - last if last < GAP - EPS else 0.0)


# --- Moving ------------------------------------------------------------------

## Move everything in a queue, and pass on what reaches the front edge.
func _run(m: Machine, queue: Array[Machine.Item], distance: float, limit := FAR) -> void:
	for i in queue.size():
		var item := queue[i]
		if i == 0:
			item.progress = minf(item.progress + distance, maxf(limit, item.progress))
		else:
			item.progress = maxf(item.progress, minf(minf(item.progress + distance, FAR), queue[i - 1].progress - GAP))
	while not queue.is_empty() and queue[0].progress >= 1:
		if _pass_on(m, queue[0], queue[0].progress - 1):
			queue.pop_front()
			continue
		queue[0].progress = 1
		for i in range(1, queue.size()):
			queue[i].progress = minf(queue[i].progress, queue[i - 1].progress - GAP)
		break


func _pass_on(m: Machine, item: Machine.Item, over: float) -> bool:
	match m.type:
		Data.CROSSING:
			return _give(item.code, item.dir, over, m.x, m.y)
		Data.SPLITTER:
			for k in 3:
				var j := (m.next_out + k) % 3
				if _give(item.code, m.outputs[j].dir, over, m.x, m.y):
					m.next_out = (j + 1) % 3
					return true
			return false
		Data.LIFT:
			if m.lift_to:
				var p := minf(over, m.lift_span)
				if not m.cable.is_empty():
					var last := m.cable[-1].progress
					if last < GAP - EPS:
						return false
					p = minf(over, last - GAP)
				m.cable.append(Machine.Item.new(item.code, maxf(0, p), m.dir))
				return true
	return _give(item.code, m.dir, over, m.x, m.y)


func _run_cable(m: Machine, distance: float) -> void:
	for i in m.cable.size():
		m.cable[i].progress = minf(m.cable[i].progress + distance, m.cable[i - 1].progress - GAP if i else float(m.lift_span))
	while not m.cable.is_empty() and m.cable[0].progress >= m.lift_span - EPS:
		if not _push(m.lift_to.queue, m.cable[0].code, m.dir, 0):
			break
		m.cable.pop_front()


## Take what a machine needs from its slots and return what it will make, or null if it must wait.
func _start_work(m: Machine) -> Variant:
	var a: Array = m.slots[0]
	var b: Array = m.slots[1]
	if m.type == Data.EXTRACTOR:
		return [[map.deposits[m.y * N + m.x], m.outputs[0]]]
	if a.is_empty() or (m.inputs.size() > 1 and b.is_empty()):
		return null
	match m.type:
		Data.EVOLVER: return [[Shapes.evolve(a.pop_front()), m.outputs[0]]]
		Data.ROTATOR: return [[Shapes.turn(a.pop_front()), m.outputs[0]]]
		Data.PAINTER: return [[Shapes.paint(a.pop_front(), b.pop_front()[1]), m.outputs[0]]]
		Data.FUSER: return [[Shapes.fuse(a.pop_front(), b.pop_front()), m.outputs[0]]]
		Data.STACKER: return [[Shapes.stack(a.pop_front(), b.pop_front()), m.outputs[0]]]
		Data.MIXER: return [["*" + Data.MIXES[a.pop_front()[1] + b.pop_front()[1]], m.outputs[0]]]
		Data.CUTTER:
			var halves := Shapes.cut(a.pop_front())
			var made := []
			for i in 2:
				if halves[i]:
					made.append([halves[i], m.outputs[i]])
			return made
	return null


func _run_machine(m: Machine, dt: float) -> void:
	m.clash = false
	if m.ready.is_empty():
		if not m.is_working:
			var work: Variant = _start_work(m)
			if work != null:
				m.working = work
				m.is_working = true
				m.countdown = Data.MACHINES[m.type].time + minf(0, maxf(m.countdown, -0.2))
		if m.is_working:
			var speed := machine_speeds[m.type]
			if m.type == Data.EXTRACTOR:
				speed = dig_speed
				if Shapes.is_dye(map.deposits[m.y * N + m.x]):
					speed *= dye_speed
			m.countdown -= dt * speed
			if m.countdown <= 0:
				m.ready = m.working
				m.working = []
				m.is_working = false
				m.pulse = 1
	if not m.ready.is_empty():
		var left := []
		for r in m.ready:
			var p: Machine.Port = r[1]
			if not _give(r[0], p.dir, 0, p.x, p.y):
				left.append(r)
		m.ready = left


## Advance the whole floor by dt seconds.
func step(dt: float) -> void:
	if _dirty:
		_sort()
	var distance := belt_speed * dt
	time += dt
	for m in machines:
		if m.pulse > 0:
			m.pulse = maxf(0, m.pulse - dt * 4)
		match m.type:
			Data.BELT:
				if m.queue.is_empty():
					m.held = false
					m.jammed = false
				else:
					var before := m.queue[0].progress
					var limit := _room(m, m.dir)
					_run(m, m.queue, distance, limit)
					m.held = not m.queue.is_empty() and m.queue[0].progress >= minf(limit, 1) - 0.02
					m.jammed = not m.queue.is_empty() and m.queue[0].progress <= before and m.queue[0].progress > 0.45
			Data.CROSSING:
				if not m.queue.is_empty():
					_run(m, m.queue, distance, _room(m, m.queue[0].dir))
				if not m.queue2.is_empty():
					_run(m, m.queue2, distance, _room(m, m.queue2[0].dir))
			Data.SPLITTER:
				if not m.queue.is_empty():
					_run(m, m.queue, distance)
			Data.LIFT:
				if m.lift_to:
					_run_cable(m, distance)
				if not m.queue.is_empty():
					_run(m, m.queue, distance, FAR if m.lift_to else _room(m, m.dir))
			Data.VOID:
				pass
			_:
				_run_machine(m, dt)
