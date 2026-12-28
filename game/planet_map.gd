class_name PlanetMap
extends RefCounted
## The land of one planet: terrain, deposits and which squares you own.

const N := Data.SIZE
const S := Data.SECTOR
const SN := Data.SECTORS
const MID := Data.MID

var planet: int
var terrain := PackedStringArray()   ## "" is open ground, letters are in Data.TERRAIN_NAMES.
var deposits := PackedStringArray()  ## "" or the shape code that is dug there.
var owned := {}                      ## Set of square numbers.

var _reach_cache := {}
var _acreage := -1
var _r: SeededRandom


static func at(x: int, y: int) -> int:
	return y * N + x


static func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < N and y < N


static func is_ship(x: int, y: int) -> bool:
	return x >= Data.SHIP and x < Data.SHIP + 3 and y >= Data.SHIP and y < Data.SHIP + 3


static func sector_of(x: int, y: int) -> int:
	@warning_ignore("integer_division")
	return (y / S) * SN + x / S


## The square's four neighbours by direction, -1 where the planet ends.
static func neighbours(sector: int) -> Array[int]:
	return [
		sector + 1 if sector % SN < SN - 1 else -1,
		sector + SN if sector + SN < SN * SN else -1,
		sector - 1 if sector % SN else -1,
		sector - SN if sector >= SN else -1,
	]


## Lay out the planet. keep lists squares that hold on to their old, larger ore fields. Tries again until every ore it promises can be reached.
func generate(id: int, tour: int, base: String, own: Array, cleared: Array, keep := []) -> void:
	planet = id
	var info: Dictionary = Data.PLANETS[id]
	owned = {Data.HOME_SECTOR: true}
	for attempt in 80:
		_lay_out(id * 7919 + tour * 104729 + attempt * 613 + 41, base)
		_reach_cache.clear()
		if _is_fair(info):
			break
	_scatter(base, keep)
	owned = {}
	for s in own:
		owned[int(s)] = true
	for i in cleared:
		terrain[int(i)] = ""
	changed()


## Call after the terrain or the land you own has changed.
func changed() -> void:
	_reach_cache.clear()
	_acreage = -1


func _is_fair(info: Dictionary) -> bool:
	var near := reach("wide", false)
	var far := reach("all", true)
	var close := 0
	for k in info.shapes:
		var raw := Shapes.whole(k + "u")
		if near.has(raw):
			close += 1
		if not far.has(raw):
			return false
	for k in info.dyes:
		if not far.has("*" + k):
			return false
	return close > 1


# --- Land --------------------------------------------------------------------

func is_mine(x: int, y: int) -> bool:
	return owned.has(sector_of(x, y))


func for_sale(sector: int) -> bool:
	return not owned.has(sector) and neighbours(sector).any(func(n: int) -> bool: return owned.has(n))


func ores_in(sector: int) -> Array[String]:
	var found: Array[String] = []
	@warning_ignore("integer_division")
	var top := sector / SN * S
	for y in S:
		for x in S:
			var d := deposits[at(sector % SN * S + x, top + y)]
			if d and not found.has(d):
				found.append(d)
	return found


## Tiles you own that can hold a machine.
func acreage() -> int:
	if _acreage < 0:
		_acreage = _count_open(func(_i: int) -> bool: return true)
	return _acreage


func vacant(grid: Array) -> int:
	return _count_open(func(i: int) -> bool: return grid[i] == null)


func _count_open(ok: Callable) -> int:
	var n := 0
	for s: int in owned:
		@warning_ignore("integer_division")
		var top := s / SN * S
		for y in range(top, top + S):
			for x in range(s % SN * S, s % SN * S + S):
				var t := terrain[at(x, y)]
				if (t == "" or t == "i") and not is_ship(x, y) and ok.call(at(x, y)):
					n += 1
	return n


## The ores that can be belted home without lifts, as a set.
## land: "own" is your squares, "wide" adds the ones for sale, "all" is the whole planet.
func reach(land: String, pontoons: bool) -> Dictionary:
	var key := land + str(pontoons)
	if _reach_cache.has(key):
		return _reach_cache[key]
	var allowed := PackedByteArray()
	allowed.resize(SN * SN)
	for s in SN * SN:
		allowed[s] = 1 if land == "all" or owned.has(s) or (land == "wide" and for_sale(s)) else 0
	var seen := PackedByteArray()
	seen.resize(N * N)
	var found := {}
	var queue := PackedInt32Array([at(MID, MID)])
	seen[queue[0]] = 1
	while not queue.is_empty():
		var i := queue[-1]
		queue.resize(queue.size() - 1)
		if deposits[i]:
			found[deposits[i]] = true
		var x := i % N
		@warning_ignore("integer_division")
		var y := i / N
		for d in 4:
			var nx := x + Data.DX[d]
			var ny := y + Data.DY[d]
			if not inside(nx, ny):
				continue
			var j := at(nx, ny)
			if seen[j] or not allowed[sector_of(nx, ny)]:
				continue
			var t := terrain[j]
			if t == "" or t == "r" or t == "i" or (t == "w" and pontoons):
				seen[j] = 1
				queue.append(j)
	_reach_cache[key] = found
	return found


# --- Laying out the ground ---------------------------------------------------

func _lay_out(seed_value: int, base: String) -> void:
	_r = SeededRandom.new(seed_value)
	terrain = PackedStringArray()
	terrain.resize(N * N)
	deposits = PackedStringArray()
	deposits.resize(N * N)
	var a := _angle()
	match planet:
		0:
			_river("w", 11 + _r.next() * 2, a, 1.1)
			_river("w", 27 + _r.next() * 3, _angle(), 1.4)
			_river("w", 44 + _r.next() * 4, _angle(), 1.6)
			_patches("r", 46, 6)
			_patches("x", 20, 3)
		1:
			_river("l", 12 + _r.next() * 2, a, 1, true)
			_river("l", 27 + _r.next() * 3, a + 1 + _r.next() * 2, 1.5, true)
			_river("l", 45, _angle(), 1.8, true)
			_river("c", 20 + _r.next() * 2, a + 2.6 + _r.next(), 1, true)
			_river("c", 37, _angle(), 1.2, true)
			_patches("r", 32, 5)
			_patches("x", 48, 2)
		2:
			_river("c", 12 + _r.next() * 2, a, 0.9, true)
			_river("c", 26 + _r.next() * 3, a + 1.2 + _r.next() * 2, 1.2, true)
			_river("c", 44, _angle(), 1.5, true)
			for i in 22:
				_pond("i", _anywhere(), _anywhere(), 3 + _r.next() * 4)
			_patches("r", 38, 5)
			_patches("x", 34, 4)
		3:
			_river("w", 11 + _r.next() * 2, a, 1.4)
			_river("w", 21 + _r.next() * 3, a + 1.6, 1.6)
			_river("w", 32, a + 3.4, 1.7)
			_river("w", 45, _angle(), 2)
			for i in 34:
				_pond("w", _anywhere(), _anywhere(), 1.6 + _r.next() * 3)
			_patches("r", 80, 8)
			_patches("x", 38, 2)
		4:
			for vertical: bool in [false, true]:
				_trench(vertical, MID + 10 + _r.below(4), 2)
				_trench(vertical, MID + 25 + _r.below(4), 3)
				_trench(vertical, MID + 42 + _r.below(4), 2)
				_trench(vertical, MID - 13 - _r.below(4), 2)
				_trench(vertical, MID - 29 - _r.below(4), 3)
				_trench(vertical, MID - 46 - _r.below(4), 2)
			for i in 70:
				_ruin()
	_place_ores(base)


func _angle() -> float:
	return _r.next() * 6.283


func _anywhere() -> float:
	return 4 + _r.next() * (N - 8)


## The ground around the ship is always clear.
func _near_ship(x: int, y: int) -> bool:
	return absi(x - MID) <= 6 and absi(y - MID) <= 6


func _lay(fx: float, fy: float, kind: String) -> void:
	var x := floori(fx)
	var y := floori(fy)
	if inside(x, y) and not _near_ship(x, y) and terrain[at(x, y)] == "":
		terrain[at(x, y)] = kind


## A winding line across the planet, q tiles from the ship. Broken ones leave gaps to pass through.
func _river(kind: String, q: float, angle: float, width: float, broken := false) -> void:
	var nx := cos(angle)
	var ny := sin(angle)
	var p := _r.next() * 6
	var o := _r.next() * 6
	var h := _r.next() * 15
	var t := -86.0
	while t < 86.0:
		if not (broken and fmod(fmod(t + h, 15.0) + 15.0, 15.0) < 3.6):
			var f := q + 1.9 * sin(t * 0.17 + p) + 0.9 * sin(t * 0.43 + o)
			var cx := 58.5 + nx * f - ny * t
			var cy := 58.5 + ny * f + nx * t
			var y := -width
			while y <= width:
				var x := -width
				while x <= width:
					if x * x + y * y <= width * width:
						_lay(cx + x, cy + y, kind)
					x += 0.5
				y += 0.5
		t += 0.4


func _pond(kind: String, x: float, y: float, radius: float) -> void:
	var p := _r.next() * 6
	var b := -radius - 1
	while b <= radius + 1:
		var a := -radius - 1
		while a <= radius + 1:
			var bb := b * 1.25
			if sqrt(a * a + bb * bb) < radius * (1 + 0.2 * sin(3 * atan2(b, a) + p)):
				_lay(x + a, y + b, kind)
			a += 1
		b += 1


func _patches(kind: String, count: int, size: float) -> void:
	for i in count:
		var x := 3 + _r.next() * (N - 6)
		var y := 3 + _r.next() * (N - 6)
		var j := 0
		while j < size * (0.6 + _r.next()):
			_lay(x, y, kind)
			x += _r.below(3) - 1
			y += _r.below(3) - 1
			j += 1


func _trench(vertical: bool, q: int, width: int) -> void:
	var h := _r.below(13)
	for t in N:
		if (t + h) % 14 < 3:
			continue
		for i in width:
			if vertical:
				_lay(q + i, t, "c")
			else:
				_lay(t, q + i, "c")


func _ruin() -> void:
	var x := 2 + _r.below(N - 9)
	var y := 2 + _r.below(N - 9)
	var w := 3 + _r.below(4)
	var h := 3 + _r.below(3)
	for a in w:
		for b in h:
			if a == 0 or b == 0 or a == w - 1 or b == h - 1:
				if _r.next() < 0.75:
					_lay(x + a, y + b, "x" if _r.next() < 0.4 else "r")


## One field of the base shape beside the ship, one other shape next door, dyes further
## off, and a couple of rich fields of each far away.
func _place_ores(base: String) -> void:
	var info: Dictionary = Data.PLANETS[planet]
	var raw := Shapes.whole(base + "u")
	for x in [4, 5, 6]:
		for y in range(-2, 3):
			if x < 6 or (y > -2 and y < 2):
				deposits[at(MID - x, MID + y)] = raw
	var rest: Array[String] = []
	var dyes: Array[String] = []
	for k in info.shapes:
		if k != base:
			rest.append(Shapes.whole(k + "u"))
	for k in info.dyes:
		dyes.append("*" + k)
	for i in rest.size():
		var angle := _r.below(4) * PI / 2 + (_r.next() - 0.5) * 0.6
		_field(rest[i], angle, 18.0 if i else 11.5, 2.2)
	for i in dyes.size():
		var angle := _angle()
		_field(dyes[i], angle, 17 + i * 5 + _r.next() * 3, 2.3)
	for j in 2:
		for code: String in [raw] + rest + dyes:
			var angle := _angle()
			var dist := 29 + j * 15 + _r.next() * 7
			_field(code, angle, dist, 3 + _r.next() * 0.8)


## Swap the big fields for small nodes, spread over every square of the planet.
## The first layout still decides the terrain, and squares in keep hold on to its ore,
## so factories in older saves stay on their deposits.
func _scatter(base: String, keep: Array) -> void:
	var info: Dictionary = Data.PLANETS[planet]
	var home := keep if not keep.is_empty() else [Data.HOME_SECTOR]
	for i in deposits.size():
		@warning_ignore("integer_division")
		if deposits[i] and not keep.has(sector_of(i % N, i / N)):
			deposits[i] = ""
	var raw := Shapes.whole(base + "u")
	if keep.is_empty():
		# Two nodes of the base shape in the first square.
		for c: Array in [[-4, -1], [-4, 0], [-4, 1], [-5, -1], [-5, 0], [-5, 1], [-6, 0]]:
			deposits[at(MID + c[0], MID + c[1])] = raw
		var side := 4 if _r.next() < 0.5 else -4
		for c: Array in [[4, 0], [3, 0], [5, 0], [4, -1], [4, 1], [5, 1]]:
			deposits[at(MID + c[0], MID + side + c[1])] = raw
	var ores: Array[String] = [raw]
	var others: Array[String] = []
	for k in info.shapes + info.more:
		if k != base:
			others.append(Shapes.whole(k + "u"))
	ores.append_array(others)
	for k in info.dyes:
		ores.append("*" + k)
	# One node of every other shape in the squares you can buy first.
	owned = {}
	for s: int in home:
		owned[s] = true
	var rest := _shuffled(range(SN * SN).filter(func(s: int) -> bool: return not owned.has(s)))
	var near := rest.filter(for_sale)
	var used := {}
	for i in others.size():
		for attempt in near.size() * 8:
			var s: int = near[(i + attempt) % near.size()]
			if used.get(s, 0) >= (1 if attempt < near.size() * 4 else 2) or not _node(s, others[i]):
				continue
			used[s] = used.get(s, 0) + 1
			_reach_cache.clear()
			if reach("wide", false).has(others[i]):
				break
	# Then deal the ores out evenly over the whole planet.
	var bag := []
	for s: int in rest:
		var count := 2 if _r.next() < Data.SECOND_NODE_CHANCE else 1
		for i in count - used.get(s, 0):
			if bag.is_empty():
				bag = _shuffled(ores)
			if _node(s, bag[-1]):
				bag.pop_back()


func _shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _r.below(i + 1)
		var x: Variant = out[i]
		out[i] = out[j]
		out[j] = x
	return out


## Put a small node somewhere in this square. False if there is no room.
func _node(sector: int, code: String) -> bool:
	for t in 40:
		@warning_ignore("integer_division")
		var x := sector % SN * S + 2 + _r.below(S - 4)
		@warning_ignore("integer_division")
		var y := sector / SN * S + 2 + _r.below(S - 4)
		if x > 3 and y > 3 and x < N - 4 and y < N - 4 and _good_spot(x, y):
			_blob(x, y, code, lerpf(Data.NODE_SIZE[0], Data.NODE_SIZE[1], _r.next()))
			return true
	return false


## Look for a good spot near this angle and distance, and put a deposit there.
func _field(code: String, angle: float, dist: float, radius: float) -> void:
	for t in 70:
		var b := angle + (_r.next() - 0.5) * t * 0.05
		var l := dist + (_r.next() - 0.5) * t * 0.12
		var x := floori(MID + cos(b) * l + 0.5)
		var y := floori(MID + sin(b) * l + 0.5)
		if x < 4 or y < 4 or x > N - 5 or y > N - 5:
			continue
		if _good_spot(x, y):
			_blob(x, y, code, radius)
			return


func _good_spot(x: int, y: int) -> bool:
	for v in range(-3, 4):
		for u in range(-3, 4):
			var i := at(x + u, y + v)
			var d := sqrt(float(u * u + v * v))
			var t := terrain[i]
			if deposits[i] or (d < 2.4 and t and t != "r" and t != "x") or (d < 2.6 and _near_ship(x + u, y + v)):
				return false
	return true


func _blob(cx: int, cy: int, code: String, radius: float) -> void:
	var p := _r.next() * 6
	for y in range(-4, 5):
		for x in range(-4, 5):
			if not inside(cx + x, cy + y) or is_ship(cx + x, cy + y):
				continue
			var i := at(cx + x, cy + y)
			var t := terrain[i]
			if sqrt(float(x * x + y * y)) < radius * (1 + 0.18 * sin(3 * atan2(y, x) + p)) \
					and deposits[i] == "" and (t == "" or t == "r" or t == "x"):
				terrain[i] = ""
				deposits[i] = code
