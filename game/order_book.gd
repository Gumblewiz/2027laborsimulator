class_name OrderBook
extends RefCounted
## Decides what the overlords ask for on the current planet, and what they pay.

class Order:
	var code: String
	var amount: int
	var delivered := 0.0
	var overlord: int
	var quip: String
	var favor: float                 ## Before it shrinks for repeats.

	func pack() -> Dictionary:
		return {"c": code, "n": amount, "p": delivered, "w": overlord, "q": quip, "f": favor}

	static func unpack(d: Dictionary) -> Order:
		var o := Order.new()
		o.code = d.c
		o.amount = int(d.n)
		o.delivered = d.get("p", 0)
		o.overlord = int(d.get("w", 0))
		o.quip = d.get("q", "")
		o.favor = d.get("f", 0)
		return o

## What can be made with a set of licences on some stretch of land.
class Ability:
	var licences: Dictionary
	var kinds: Array[String] = []    ## Raw and evolved kinds, simplest first.
	var colors: Array[String] = []

static var _quip_patterns: Array[RegEx] = []


# --- What can be made --------------------------------------------------------

func ability(licences: Dictionary = Game.licences, land := "own") -> Ability:
	var a := Ability.new()
	a.licences = licences
	var have := Game.map.reach(land, licences.has("pont"))
	for k in Data.BASIC_KINDS:
		if (k == "C" or licences.has(k)) and have.has(Shapes.whole(k + "u")):
			a.kinds.append(k)
	if licences.has("evo"):
		for k: String in a.kinds.duplicate():
			if k == "C" or licences.has(Data.EVOLVES_TO[k]):
				a.kinds.append(Data.EVOLVES_TO[k])
	if licences.has("paint"):
		for c in ["r", "y", "b"]:
			if (c == "r" or licences.has(c)) and have.has("*" + c):
				a.colors.append(c)
		var basic := a.colors.duplicate()
		if licences.has("mix"):
			for c in ["o", "p", "g"]:
				if Data.MIX_RECIPE[c].all(func(x: String) -> bool: return basic.has(x)):
					a.colors.append(c)
			if licences.has("w") and basic.size() == 3:
				a.colors.append("w")
	return a


func can_make(a: Ability, code: String) -> bool:
	var layers := Shapes.layers(code)
	if layers.size() > Data.MAX_LAYERS or (layers.size() > 1 and not a.licences.has("fuse")):
		return false
	for l in layers:
		for k in Shapes.pattern_licences(l):
			if not a.licences.has(k):
				return false
		for p in Shapes.parts(l):
			if not a.kinds.has(p[0]) or (p[1] != "u" and not a.colors.has(p[1])):
				return false
	return true


func _with(key: String) -> Dictionary:
	var l := Game.licences.duplicate()
	l[key] = true
	return l


## Licences you could buy next.
func licences_within_reach() -> Array[String]:
	var out: Array[String] = []
	for k: String in Data.LICENCES:
		if not Game.licences.has(k) and Game.licence_unlocked(k):
			out.append(k)
	return out


## What an order is waiting for: "" if you can make it now, "land", or a licence key.
func needs(o: Order, a: Ability = null) -> String:
	if can_make(a if a else ability(), o.code):
		return ""
	if can_make(ability(Game.licences, "wide"), o.code):
		return "land"
	for k in licences_within_reach():
		if can_make(ability(_with(k), "wide"), o.code):
			return k
	return "?"


## The ores an order needs that you cannot reach yet.
func missing_ores(o: Order) -> Array[String]:
	var have := Game.map.reach("own", Game.licences.has("pont"))
	var out: Array[String] = []
	for s in Shapes.steps(o.code):
		if s.machine == Data.EXTRACTOR and not have.has(s.out):
			out.append(s.out)
	return out


# --- What it pays ------------------------------------------------------------

func times(code: String) -> int:
	return Game.orders_done.get(code, 0)


## Favor for an order. It shrinks each time they get the same shape.
func pays(o: Order) -> float:
	return _pays(o.code, o.favor)


func _pays(code: String, favor: float) -> float:
	return floorf(favor * pow(Data.REPEAT_PAY, times(code)) * 10 + 1e-6) / 10


func _worth(code: String) -> float:
	@warning_ignore("integer_division")
	return 2 + Game.planet_id + mini(9, Shapes.steps(code).size() / 3)


## Spent shapes are never asked for again.
func _is_spent(code: String) -> bool:
	return times(code) > 0 and _pays(code, _worth(code)) <= 0


## Out of orders you can make, and too poor for any licence they ask for:
## the favor the council can sell you. 0 if you are not stuck.
func shortfall() -> float:
	var a := ability()
	var cheapest := INF
	for o in Game.colony.orders:
		var k := needs(o, a)
		if k == "":
			return 0
		if Data.LICENCES.has(k):
			cheapest = minf(cheapest, Data.LICENCES[k].cost)
	return 0.0 if cheapest == INF else maxf(0, Data.tenth(cheapest - Game.favor))


# --- Writing orders ----------------------------------------------------------

func is_full() -> bool:
	return Game.colony.orders.size() >= Data.OPEN_ORDERS and Game.colony.orders.all(func(o: Order) -> bool: return pays(o) > 0)


## Withdraw orders that nobody could make, such as stacked shapes from an older save.
func drop_impossible() -> void:
	var able := ability()
	Game.colony.orders.assign(Game.colony.orders.filter(func(o: Order) -> bool: return needs(o, able) != "?"))


## Keep three orders open: two you can make now, and one or more that is a single licence away.
func fill(last_code := "") -> void:
	var c := Game.colony
	var able := ability()
	var wide := ability(Game.licences, "wide")
	var raw := Shapes.whole(c.base + "u")
	c.orders.assign(c.orders.filter(func(o: Order) -> bool:
		return pays(o) > 0 and needs(o, able) != "?"))
	if c.orders.is_empty() and c.orders_filled == 0 and not _is_spent(raw):
		c.orders.append(_write(raw))
	# Now and then, one that needs a new shape or colour.
	var waits := c.orders.map(func(o: Order) -> String: return needs(o, able))
	if _makeable(able) > 0 and randf() < Data.NEW_LOOK_CHANCE and not waits.any(_is_new_look):
		_add_locked(licences_within_reach().filter(_is_new_look), able, wide, 1)
	# A second possible order, but only if it is a new shape.
	while c.orders.size() < Data.OPEN_ORDERS and _makeable(able) < 2 and _add_easy(able, last_code, _makeable(able) > 0):
		pass
	if randf() < 0.5 and c.orders.size() < Data.OPEN_ORDERS - 1:
		_add_far(able, wide)
	var used := c.orders.map(func(o: Order) -> String: return needs(o, able))
	var next := licences_within_reach().filter(func(k: String) -> bool: return not used.has(k))
	var others := next.filter(func(k: String) -> bool: return not _is_new_look(k))
	_add_locked(next if _makeable(able) == 0 else others, able, wide)
	_add_far(able, wide)
	while c.orders.size() < Data.OPEN_ORDERS and _add_easy(able, last_code, false):
		pass
	# Still short: a second order for the same licence, and only then a new shape or colour.
	_add_locked(licences_within_reach().filter(func(k: String) -> bool: return not _is_new_look(k)), able, wide)
	_add_locked(next, able, wide)
	if c.orders.is_empty():
		c.orders.append(_write(raw))


func _is_new_look(key: String) -> bool:
	return Data.LICENCES.has(key) and Data.LICENCES[key].group != "machine"


## Sometimes withdraw an untouched order for a new shape or colour, so that it does not hold its place for ever.
func rotate_new_looks() -> void:
	var able := ability()
	Game.colony.orders.assign(Game.colony.orders.filter(func(o: Order) -> bool:
		return o.delivered > 0 or not _is_new_look(needs(o, able)) or randf() >= Data.NEW_LOOK_LEAVES))


## Add orders that are one of these licences away, one for each,
## until the list is full or there are enough.
func _add_locked(keys: Array, able: Ability, wide: Ability, most := Data.OPEN_ORDERS) -> void:
	var orders := Game.colony.orders
	var left := keys.duplicate()
	while most > 0 and orders.size() < Data.OPEN_ORDERS and not left.is_empty():
		var k := _pick_cheap(left)
		left.erase(k)
		var o := _draft(ability(_with(k), "wide"), _codes(), func(x: String) -> bool: return not can_make(wide, x))
		if o:
			orders.append(o)
			most -= 1
			if orders.size() == Data.OPEN_ORDERS - 1:
				_add_far(able, wide)


func _codes() -> Array:
	return Game.colony.orders.map(func(o: Order) -> String: return o.code)


func _makeable(a: Ability) -> int:
	return Game.colony.orders.filter(func(o: Order) -> bool: return can_make(a, o.code)).size()


func _add_easy(a: Ability, last_code: String, only_new: bool) -> bool:
	var o := _draft(a, _codes() + [last_code])
	if not o:
		o = _draft(a, _codes())
	if not o or (only_new and times(o.code) > 0):
		return false
	Game.colony.orders.append(o)
	return true


## An order that needs a neighbouring square of land. One at a time.
func _add_far(able: Ability, wide: Ability) -> void:
	var orders := Game.colony.orders
	if orders.size() >= Data.OPEN_ORDERS or orders.any(func(o: Order) -> bool: return needs(o, able) == "land"):
		return
	var o := _draft(wide, _codes(), func(x: String) -> bool: return not can_make(able, x))
	if o:
		orders.append(o)


## Pick a licence at random, cheap ones far more often.
func _pick_cheap(keys: Array) -> String:
	var weight := func(k: String) -> float: return 1.0 / pow(Data.LICENCES[k].cost, 2)
	var x := 0.0
	for k: String in keys:
		x += weight.call(k)
	x *= randf()
	for k: String in keys:
		x -= weight.call(k)
		if x <= 0:
			return k
	return keys[0]


## Later entries are harder, and are picked more often.
func _late(list: Array) -> String:
	return list[list.size() - 1 - int(list.size() * pow(randf(), 1.4))]


func _random_part(a: Ability, colors: Array[String]) -> String:
	var kind := _late(a.kinds)
	if colors.is_empty() or (Game.colony.clearance == 0 and randf() < 0.3):
		return kind + "u"
	return kind + _late(colors)


func _random_layer(a: Ability) -> String:
	var colors := a.colors
	if randf() < Data.BASIC_COLORS_CHANCE:
		colors = colors.filter(func(c: String) -> bool: return not Data.MIX_RECIPE.has(c))
	var p := _random_part(a, colors)
	var q := p
	var s := p
	for i in 6:
		if q == p:
			q = _random_part(a, colors)
	for i in 6:
		if s == p or s == q:
			s = _random_part(a, colors)
	const N := "--"
	var halves := []
	var quarters := []
	if a.licences.has("cut"):
		halves.append([p, p, N, N] if randf() < 0.5 else [N, N, p, p])
		if a.licences.has("rot"):
			halves.append([N, p, p, N] if randf() < 0.5 else [p, N, N, p])
			var one := [N, N, N, N]
			one[randi() % 4] = p
			quarters.append(one)
		if a.licences.has("fuse"):
			halves.append([p, p, q, q])
			if a.licences.has("rot"):
				var z := randi() % 4
				var odd := [p, p, p, p]
				var gap := [p, p, p, p]
				odd[z] = q
				gap[z] = N
				halves.append([p, q, q, p])
				quarters.append_array([odd, gap, [p, q, p, q],
					[p, p, q, s] if z % 2 else [p, q, q, s], [p, q, s, p if z % 2 else q]])
	if randi() % (1 + halves.size() + quarters.size()) == 0:
		return Shapes.whole(p)
	var use_halves := quarters.is_empty() or randf() < Data.HALVES_CHANCE
	return "".join((halves if use_halves else quarters).pick_random())


## Dream up an order this ability can make. test, if given, must accept it.
func _draft(a: Ability, skip: Array, test := Callable()) -> Order:
	if a.kinds.is_empty():
		return null
	var c := Game.colony
	var best := ""
	var picky := test.is_valid()
	for t in 90 if picky else 40:
		var most := 1
		if a.licences.has("fuse"):
			most = 1 + int(c.orders_filled >= 6) + int(c.orders_filled >= 13) + int(c.orders_filled >= 20)
			most = mini(most, Data.MAX_LAYERS)
		var code := ""
		var nests := true
		for i in most - int(most * pow(randf(), 1.3)):
			var layer := _random_layer(a)
			if code == "":
				code = layer
			else:
				nests = nests and Shapes.fuse(code, layer) == code + ":" + layer
				code += ":" + layer
		if not nests or skip.has(code) or _is_spent(code) or (picky and not test.call(code)):
			continue
		if Shapes.steps(code).size() > 5 + c.clearance * 4 + (4 if picky else 0):
			continue
		# Three times the machines leaves room for belts.
		if Shapes.recipe_tiles(code) * 3 > Game.map.acreage() + (100 if picky else 0):
			continue
		if best == "" or times(code) < times(best):
			best = code
		if times(best) == 0 or t > 24:
			break
	return _write(best) if best else null


## Turn a shape into an order: how many, for how much, and who asks.
func _write(code: String) -> Order:
	var c := Game.colony
	var size := Shapes.steps(code).size()
	var n := (75.0 + 30 * mini(c.orders_filled, 20)) * pow(1.06, maxi(0, c.orders_filled - 20)) * (1 + 0.25 * Game.planet_id)
	n *= 1.0 if size <= 2 else 0.85 if size <= 6 else 0.7 if size <= 12 else 0.55
	if _quip_patterns.is_empty():
		for q in Data.QUIPS:
			_quip_patterns.append(RegEx.create_from_string(q[1]))
	var said := c.orders.map(func(o: Order) -> String: return o.quip)
	var asking := c.orders.map(func(o: Order) -> int: return o.overlord)
	var fits := []
	for i in Data.QUIPS.size():
		if _quip_patterns[i].search(code) and not said.has(Data.QUIPS[i][2]):
			fits.append(Data.QUIPS[i])
	var fresh := fits.filter(func(q: Array) -> bool: return not asking.has(q[0]))
	if not fresh.is_empty():
		fits = fresh
	var special := fits.filter(func(q: Array) -> bool: return q[1] != ".")
	var line: Array = special.pick_random() if not special.is_empty() and randf() < 0.75 else fits.pick_random()
	var o := Order.new()
	o.code = code
	o.amount = maxi(5, roundi(n / 5) * 5)
	o.overlord = line[0]
	o.quip = line[2]
	o.favor = _worth(code)
	return o
