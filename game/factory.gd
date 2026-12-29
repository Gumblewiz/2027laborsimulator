class_name Factory
extends RefCounted
## The rune works: what stands where, how goblins walk the paths, and what the benches make.
##
## Goblins never leave their loop. On every tile they look around once: with a rune in hand they
## give it to a bench or the tower beside them, and with empty hands they take what a bench has ready.

signal delivered(code: String)

const N := Data.SIZE
const GAP := 1.0 / Data.BELT_SLOTS   ## The least distance between two goblins on a path.
const EPS := 1e-6
const FAR := 9.0
const MUSTER_EVERY := 0.5            ## Seconds between counting heads.

var map: PlanetMap
var grid: Array = []                 ## The Machine on each tile, or null.
var machines: Array[Machine] = []    ## Downstream first once sorted, so lines move without gaps.
var counts := {}                     ## How many of each type stand here.
var version := 0                     ## Goes up whenever something is built or removed.
var time := 0.0

# Set by Game whenever upgrades or the planet change.
var walk_speed := 2.0               ## Tiles a second with a rune. Empty hands go faster.
var crew := 0.5                      ## Goblins for each path tile.
var machine_speeds: Array[float] = []  ## One for each type in Data.MACHINES.
var dig_speed := 1.0
var dye_speed := 1.0
var max_layers := 1                  ## How high the stacking bench may go.
var licences := {}

var loops: Array[Machine.Loop] = []

var _dirty := true
var _since_muster := 0.0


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
	for l in loops:
		l.tiles.clear()
	loops.clear()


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


## Work out loops and order after a change, if that has not been done yet.
func settle() -> void:
	if _dirty:
		_sort()


## Where a path that does not loop breaks off.
func is_loose_end(m: Machine) -> bool:
	return m.is_path() and not m.loop and not m.loop2 and (m.sources.is_empty() or _steps_from(m, m.dir).is_empty())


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
		if not m.is_path():
			continue
		match m.type:
			Data.CROSSING: m.sources = _sources(m, [0, 1, 2, 3])
			Data.BELT: m.sources = _sources(m, [m.dir, (m.dir + 1) % 4, (m.dir + 3) % 4])
			_: m.sources = _sources(m, [m.dir])
		m.joins = 0
		for p in m.outputs:
			m.joins |= 1 << p.dir
		for src in m.sources:
			m.joins |= 1 << ((src.dir + 2) % 4)
	_find_loops()
	_muster(true)


# --- Loops -------------------------------------------------------------------

## Where a goblin can step from a path tile, as [Machine, direction] pairs.
func _steps_from(m: Machine, dir: int) -> Array:
	if m.lift_to:
		return [[m.lift_to, m.dir]]
	var out := []
	for d: int in [dir] if m.type == Data.CROSSING else m.outputs.map(func(p: Machine.Port) -> int: return p.dir):
		var next := at(m.x + Data.DX[d], m.y + Data.DY[d])
		if next and _lets_in(next, d):
			out.append([next, d])
	return out


## Can a goblin walk onto this tile, going this way?
func _lets_in(m: Machine, dir: int) -> bool:
	match m.type:
		Data.BELT: return (dir - m.dir + 4) % 4 != 2
		Data.CROSSING: return true
		Data.SPLITTER, Data.LIFT: return dir == m.dir
	return false


## Group the tiles from which you can walk away and come back (Tarjan's algorithm, without recursion).
## All other tiles get no loop, and goblins keep off them.
func _find_loops() -> void:
	for l in loops:
		l.tiles.clear()
	loops.clear()
	var nodes := []
	var number := {}                 # Machine to its first node. Footbridges have four, one for each direction.
	for m in machines:
		if m.is_path():
			m.loop = null
			m.loop2 = null
			number[m] = nodes.size()
			if m.type == Data.CROSSING:
				for d in 4:
					nodes.append([m, d])
			else:
				nodes.append([m, m.dir])
	var next := []
	for n: Array in nodes:
		next.append(_steps_from(n[0], n[1]).map(func(s: Array) -> int:
			return number[s[0]] + (s[1] if s[0].type == Data.CROSSING else 0)))
	var index := PackedInt32Array()
	var low := PackedInt32Array()
	var waiting := PackedByteArray()
	index.resize(nodes.size())
	index.fill(-1)
	low.resize(nodes.size())
	waiting.resize(nodes.size())
	var count := 0
	var pile: Array[int] = []
	for start in nodes.size():
		if index[start] >= 0:
			continue
		var walk := [[start, 0]]
		while not walk.is_empty():
			var top: Array = walk[-1]
			var n: int = top[0]
			if top[1] == 0 and index[n] < 0:
				index[n] = count
				low[n] = count
				count += 1
				pile.append(n)
				waiting[n] = 1
			if top[1] < next[n].size():
				var to: int = next[n][top[1]]
				top[1] += 1
				if index[to] < 0:
					walk.append([to, 0])
				elif waiting[to]:
					low[n] = mini(low[n], index[to])
				continue
			walk.pop_back()
			if not walk.is_empty():
				low[walk[-1][0]] = mini(low[walk[-1][0]], low[n])
			if low[n] != index[n]:
				continue
			var group: Array[int] = []
			while true:
				var other: int = pile.pop_back()
				waiting[other] = 0
				group.append(other)
				if other == n:
					break
			if group.size() > 1:
				_add_loop(group.map(func(i: int) -> Array: return nodes[i]))


func _add_loop(tiles: Array) -> void:
	var l := Machine.Loop.new()
	l.tiles = tiles
	for t: Array in tiles:
		if t[0].type == Data.CROSSING and t[1] % 2:
			t[0].loop2 = l
		else:
			t[0].loop = l
		for d in 4:
			var x: int = t[0].x + Data.DX[d]
			var y: int = t[0].y + Data.DY[d]
			var bench := at(x, y)
			if bench and not bench.is_path() and bench.type != Data.EXTRACTOR:
				l.has_bench = l.has_bench or bench.outputs.any(func(p: Machine.Port) -> bool:
					return p.x == x and p.y == y and p.dir == (d + 2) % 4)
	loops.append(l)


## Send home goblins who lost their loop, and call up new ones where they are missing.
## at_once fills a new loop straight away. Otherwise they turn up a few at a time.
func _muster(at_once := false) -> void:
	for m in machines:
		if m.is_path():
			if not m.loop:
				m.queue.clear()
				m.cable.clear()
			if not m.loop2:
				m.queue2.clear()
	for l in loops:
		l.wanted = maxi(1, roundi(l.tiles.size() * crew))
		l.walking = 0
		l.laden = 0
		for t: Array in l.tiles:
			for g: Machine.Goblin in t[0].line(t[1]) + t[0].cable:
				l.walking += 1
				l.laden += 1 if g.code else 0
		var missing := l.wanted - l.walking
		var most := missing if at_once else mini(missing, 1 + l.tiles.size() / 16)
		var spots := l.tiles.size() if missing > 0 else 0
		var offset := 0 if at_once else randi() % l.tiles.size()
		for i in spots:
			if most <= 0:
				break
			# Spread them out: go round in steps as long as the space between two goblins.
			var stride := maxi(1, l.tiles.size() / l.wanted)
			var t: Array = l.tiles[(offset + i * stride + i * stride / l.tiles.size()) % l.tiles.size()]
			var line: Array[Machine.Goblin] = t[0].line(t[1])
			if line.is_empty() or (line.size() < Data.BELT_SLOTS and line[-1].progress > GAP + 0.1):
				line.append(Machine.Goblin.new(0.05, t[1]))
				l.walking += 1
				most -= 1
		for t: Array in l.tiles if missing < 0 else []:
			var line: Array[Machine.Goblin] = t[0].line(t[1])
			for g in line.duplicate():
				if l.walking > l.wanted and g.code == "":
					line.erase(g)
					l.walking -= 1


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
		if not other or not other.is_path():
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


# --- Handing runes over ------------------------------------------------------

## Put a goblin at the back of a line, if there is room for it.
func _push(line: Array[Machine.Goblin], g: Machine.Goblin, dir: int, progress: float) -> bool:
	if not line.is_empty():
		var last := line[-1]
		if line.size() >= Data.BELT_SLOTS or last.progress < GAP - EPS:
			return false
		progress = minf(progress, last.progress - GAP)
	g.progress = maxf(0, progress)
	g.dir = dir
	g.traded = false
	line.append(g)
	return true


## Which input of a bench takes this rune when it comes to tile x, y. -1 if none.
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
	if _is_pointless(m, code):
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


## Goblins pass benches again and again, so a bench turns down whatever it would not change.
func _is_pointless(m: Machine, code: String) -> bool:
	match m.type:
		Data.EVOLVER: return not can_evolve(code) or Shapes.evolve(code) == code
		Data.CUTTER: return Shapes.cut(code).has("")
		Data.PAINTER: return not Shapes.is_dye(code) and not m.slots[1].is_empty() and Shapes.paint(code, m.slots[1][0][1]) == code
	return false


func can_evolve(code: String) -> bool:
	for k: String in Data.EVOLVES_TO:
		if k != "C" and code.contains(k) and not licences.has(Data.EVOLVES_TO[k]):
			return false
	return true


## Hand something to the tower or a bench on this tile. Paths do not take things: goblins fetch them.
func _give(code: String, dir: int, x: int, y: int) -> bool:
	if not PlanetMap.inside(x, y):
		return false
	if PlanetMap.is_ship(x, y):
		delivered.emit(code)
		return true
	var m: Machine = grid[y * N + x]
	if not m or m.is_path():
		return false
	if m.type == Data.VOID:
		m.pulse = 1
		return true
	var i := _slot(m, x, y, code, dir)
	if i < 0:
		return false
	m.slots[i].append(code)
	return true


## A goblin looks around once on every tile. Benches come before the tower.
func _trade(m: Machine, g: Machine.Goblin) -> void:
	g.traded = true
	var loop := m.loop_for(g.dir)
	if g.code:
		var tower := -1
		for d in 4:
			var x := m.x + Data.DX[d]
			var y := m.y + Data.DY[d]
			if PlanetMap.is_ship(x, y):
				tower = d
			elif _give(g.code, d, x, y):
				g.code = ""
				loop.laden -= 1
				break
		if g.code and tower >= 0 and _give(g.code, tower, m.x + Data.DX[tower], m.y + Data.DY[tower]):
			g.code = ""
			loop.laden -= 1
	if g.code:
		return
	# Keep some hands free, or pits would fill them all and nobody could clear the benches.
	var no_pits := loop.has_bench and loop.laden >= maxi(1, floori(loop.walking * Data.PIT_SHARE))
	for d in 4:
		var x := m.x + Data.DX[d]
		var y := m.y + Data.DY[d]
		var bench := at(x, y)
		if not bench or bench.ready.is_empty() or (no_pits and bench.type == Data.EXTRACTOR):
			continue
		for r in bench.ready:
			var p: Machine.Port = r[1]
			if p.x == x and p.y == y and p.dir == (d + 2) % 4:
				g.code = r[0]
				loop.laden += 1
				bench.ready.erase(r)
				return


## Let a goblin step onto the next tile, if that belongs to its loop. over is how far it is past the edge.
func _walk(g: Machine.Goblin, dir: int, over: float, from: Machine, loop: Machine.Loop) -> bool:
	var m := at(from.x + Data.DX[dir], from.y + Data.DY[dir])
	if not m or not m.is_path() or not _lets_in(m, dir) or m.loop_for(dir) != loop:
		return false
	if m.type == Data.BELT and m.last_dir == dir:  # Side paths take turns.
		for s in m.sources:
			if s.dir != dir and _is_waiting(s):
				return false
	if not _push(m.line(dir), g, dir, over):
		return false
	m.last_dir = dir
	return true


func _is_waiting(s: Machine.Source) -> bool:
	var line := s.machine.line(s.dir)
	return not line.is_empty() and line[0].progress >= 0.9


## How far the front goblin may go without bumping into the last one on the next tile.
func _room(from: Machine, dir: int) -> float:
	var m := at(from.x + Data.DX[dir], from.y + Data.DY[dir])
	if not m or not m.is_path():
		return FAR
	var line := m.line(dir)
	if line.is_empty():
		return FAR
	var last := line[-1].progress
	var limit := 1 + maxf(0, last - GAP + (0.0 if line.size() >= Data.BELT_SLOTS else EPS))
	return limit - (GAP - last if last < GAP - EPS else 0.0)


# --- Moving ------------------------------------------------------------------

func _pace(g: Machine.Goblin, distance: float) -> float:
	return distance if g.code else distance * Data.SCURRY


## Move a line of goblins, let them trade, and pass on whoever reaches the front edge.
func _run(m: Machine, line: Array[Machine.Goblin], distance: float, limit := FAR) -> void:
	for i in line.size():
		var g := line[i]
		if i == 0:
			g.progress = minf(g.progress + _pace(g, distance), maxf(limit, g.progress))
		else:
			g.progress = maxf(g.progress, minf(g.progress + _pace(g, distance), line[i - 1].progress - GAP))
		if g.progress >= 0.5 and not g.traded:
			_trade(m, g)
	while not line.is_empty() and line[0].progress >= 1:
		if _pass_on(m, line[0], line[0].progress - 1):
			line.pop_front()
			continue
		line[0].progress = 1
		for i in range(1, line.size()):
			line[i].progress = minf(line[i].progress, line[i - 1].progress - GAP)
		break


func _pass_on(m: Machine, g: Machine.Goblin, over: float) -> bool:
	match m.type:
		Data.CROSSING:
			return _walk(g, g.dir, over, m, m.loop_for(g.dir))
		Data.SPLITTER:
			for k in 3:
				var j := (m.next_out + k) % 3
				if _walk(g, m.outputs[j].dir, over, m, m.loop):
					m.next_out = (j + 1) % 3
					return true
			return false
		Data.LIFT:
			if m.lift_to:
				return _hang(m, g, over)
	return _walk(g, m.dir, over, m, m.loop)


func _hang(m: Machine, g: Machine.Goblin, over: float) -> bool:
	var p := minf(over, m.lift_span)
	if not m.cable.is_empty():
		var last := m.cable[-1].progress
		if last < GAP - EPS:
			return false
		p = minf(over, last - GAP)
	g.progress = maxf(0, p)
	g.dir = m.dir
	m.cable.append(g)
	return true


func _run_cable(m: Machine, distance: float) -> void:
	for i in m.cable.size():
		m.cable[i].progress = minf(m.cable[i].progress + distance * Data.SCURRY, m.cable[i - 1].progress - GAP if i else float(m.lift_span))
	while not m.cable.is_empty() and m.cable[0].progress >= m.lift_span - EPS:
		if not _push(m.lift_to.queue, m.cable[0], m.dir, 0):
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
				m.job = m.working[0][0] if m.working else ""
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
	# Hand it straight to a bench or the tower if one stands right there. If not, a goblin has to come by.
	if m.ready.is_empty():
		m.waiting = 0
	else:
		m.waiting += dt
		m.ready.assign(m.ready.filter(func(r: Array) -> bool:
			var p: Machine.Port = r[1]
			return not _give(r[0], p.dir, p.x + Data.DX[p.dir], p.y + Data.DY[p.dir])))


## Advance everything by dt seconds.
func step(dt: float) -> void:
	if _dirty:
		_sort()
	_since_muster += dt
	if _since_muster > MUSTER_EVERY:
		_since_muster = 0
		_muster()
	var distance := walk_speed * dt
	time += dt
	for m in machines:
		if m.pulse > 0:
			m.pulse = maxf(0, m.pulse - dt * 4)
		if m.type == Data.VOID:
			continue
		if not m.is_path():
			_run_machine(m, dt)
			continue
		if m.lift_to:
			_run_cable(m, distance)
		if not m.queue.is_empty():
			_run(m, m.queue, distance, FAR if m.lift_to or m.type == Data.SPLITTER else _room(m, m.queue[0].dir if m.type == Data.CROSSING else m.dir))
		if not m.queue2.is_empty():
			_run(m, m.queue2, distance, _room(m, m.queue2[0].dir))
