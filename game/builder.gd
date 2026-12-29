class_name Builder
extends RefCounted
## Placing, removing and undoing, with the prices and rules that go with it.

const REMOVE := -2                   ## Used in place of a machine type by the Remove tool.

var rotation := 0                    ## Which way the next machine will face.
var stroke_open := false

var _undo: Array = []
var _stroke: Array = []              ## Steps of {placed: spec or null, removed: [specs]}.

# While dragging:
var _last: Vector2i
var _heading := -1                   ## The way the last step went, -1 at the start.
var _gap := {}                       ## Where solid ground ended: {x, y, dir}.


# --- Prices ------------------------------------------------------------------

func price(type: int, owned := -1) -> float:
	var m: Dictionary = Data.MACHINES[type]
	if m.cost == 0:
		return 0
	if owned < 0:
		owned = Game.factory.count(type)
	return ceilf(m.cost * pow(m.growth, owned) * pow(0.85, Game.perks.cheap) * Game.planet().get("price", 1.0))


func pontoon_price() -> float:
	return ceilf(60 * pow(0.85, Game.perks.cheap))


## Price on this very tile, with a pontoon if it needs one.
func price_at(type: int, x: int, y: int, owned := -1) -> float:
	return price(type, owned) + (pontoon_price() if PlanetMap.inside(x, y) and Game.map.terrain[PlanetMap.at(x, y)] == "w" else 0.0)


func clearing_price() -> float:
	return ceilf(100 * pow(1.06, Game.colony.cleared.size()) * pow(0.85, Game.perks.cheap))


# --- Rules -------------------------------------------------------------------

## Why a machine cannot stand here, or "" if it can.
func why_not(type: int, x: int, y: int, dir := rotation) -> String:
	for c in Machine.cells_for(type, x, y, dir):
		var reason := _why_not_tile(type, c.x, c.y)
		if reason:
			return reason
	return ""


func _why_not_tile(type: int, x: int, y: int) -> String:
	if not PlanetMap.inside(x, y) or PlanetMap.is_ship(x, y):
		return "There is no room there."
	var map := Game.map
	if not map.is_mine(x, y):
		return "You do not own that land." + (" Pick Move, then tap it to buy it." if map.for_sale(PlanetMap.sector_of(x, y)) else "")
	var i := PlanetMap.at(x, y)
	var called := terrain_name(x, y)
	match map.terrain[i]:
		"r": return "Blocked by %s. Remove clears it for %s gold." % [called, Data.short_number(clearing_price())]
		"w":
			if not Data.is_belt(type):
				return "Only paths can cross %s." % called
			return "" if Game.licences.has("pont") else "Paths need the raft scroll to cross %s." % called
		"i": return "" if Data.is_belt(type) else "The ice only holds goblins, not benches."
		"":  pass
		_: return "Blocked by %s. %s" % [called, "A zipline can cross it." if Game.licences.has("lift") else "The zipline scroll would let you cross it."]
	if type == Data.EXTRACTOR:
		var ore := map.deposits[i]
		if ore == "":
			return "Pits go on runes or ink in the ground."
		var key := ore[1] if Shapes.is_dye(ore) else ore[0]
		if not Game.has_ore_licence(key):
			return "%s: you need that scroll. Buy it under Favor." % Data.LICENCES["paint" if key == "r" else key].name
	return ""


func terrain_name(x: int, y: int) -> String:
	return Data.TERRAIN_NAMES[Game.planet_id].get(Game.map.terrain[PlanetMap.at(x, y)], "rock")


# --- Building ----------------------------------------------------------------

func _spec(m: Machine) -> Array:
	return [m.type, m.x, m.y, m.dir]


func _sell(m: Machine) -> void:
	Game.credits += price_at(m.type, m.x, m.y, Game.factory.count(m.type) - 1)
	Game.factory.remove(m)


func _buy(type: int, x: int, y: int, dir: int) -> bool:
	var cost := price_at(type, x, y)
	if Game.credits < cost:
		Game.say("Need %s more gold for that." % Data.short_number(ceilf(cost - Game.credits)))
		return false
	Game.credits -= cost
	Game.factory.add(type, x, y, dir)
	return true


func remove(x: int, y: int) -> bool:
	var m := Game.factory.at(x, y)
	if not m:
		return false
	var spec := _spec(m)
	_sell(m)
	if stroke_open:
		_stroke.append({"placed": null, "removed": [spec]})
	return true


## Build one thing. Checks the whole outline and swaps out paths underneath.
func place(type: int, x: int, y: int, dir: int) -> bool:
	if not PlanetMap.inside(x, y) or PlanetMap.is_ship(x, y):
		return false
	var reason := why_not(type, x, y, dir)
	if reason:
		Game.say(reason)
		return false
	var under: Array[Machine] = []
	for c in Machine.cells_for(type, x, y, dir):
		var m := Game.factory.at(c.x, c.y)
		if m and not under.has(m):
			under.append(m)
	var same: Machine = null
	for m in under:
		if m.type == type and m.x == x and m.y == y:
			same = m
	if same and same.dir == dir:
		return false
	for m in under:
		if m != same and not Data.is_belt(m.type):
			Game.say("The %s is in the way. Remove it first." % Data.MACHINES[m.type].name.to_lower())
			return false
	var specs := under.map(_spec)
	if same and not same.covers_several():
		Game.factory.turn(same, dir)
	else:
		for m in under:
			_sell(m)
		if not _buy(type, x, y, dir):
			for s: Array in specs:
				_buy(s[0], s[1], s[2], s[3])
			return false
	if stroke_open:
		_stroke.append({"placed": [type, x, y, dir], "removed": specs})
	return true


func clear_rock(x: int, y: int) -> void:
	if not PlanetMap.inside(x, y) or not Game.map.is_mine(x, y):
		return
	var i := PlanetMap.at(x, y)
	if Game.map.terrain[i] != "r":
		return
	var cost := clearing_price()
	if Game.credits < cost:
		Game.say("Clearing that costs %s gold." % Data.short_number(cost))
		return
	Game.credits -= cost
	Game.map.terrain[i] = ""
	Game.map.changed()
	Game.colony.cleared.append(i)
	Game.factory.touch()
	Game.ground_changed.emit()
	Sound.beep(110, 0.15)
	Game.save()


# --- Strokes and undo --------------------------------------------------------

## Everything between open_stroke and close_stroke is undone in one go.
func open_stroke() -> void:
	stroke_open = true
	_stroke = []


func close_stroke() -> void:
	if stroke_open:
		_finish_loop()
	if stroke_open and not _stroke.is_empty():
		_undo.append(_stroke)
		if _undo.size() > 60:
			_undo.pop_front()
		Game.save()
		Game.built.emit()
	stroke_open = false
	_stroke = []


func cancel_stroke() -> void:
	if not stroke_open:
		return
	stroke_open = false
	_revert(_stroke)
	_stroke = []


func undo() -> void:
	if _undo.is_empty():
		Game.say("Nothing to undo.")
		return
	_revert(_undo.pop_back())
	Sound.beep(200, 0.05)
	Game.built.emit()


func forget_undo() -> void:
	_undo.clear()
	stroke_open = false
	_stroke = []


func _revert(steps: Array) -> void:
	for i in range(steps.size() - 1, -1, -1):
		var placed: Variant = steps[i].placed
		if placed:
			var m := Game.factory.at(placed[1], placed[2])
			if m and m.type == placed[0]:
				_sell(m)
		for s: Array in steps[i].removed:
			_buy(s[0], s[1], s[2], s[3])


## Turn the machine that is already here a quarter turn.
func turn_machine(m: Machine) -> void:
	open_stroke()
	place(m.type, m.x, m.y, (m.dir + 1) % 4)
	close_stroke()


# --- Dragging ----------------------------------------------------------------

## Start a stroke on a tile. tapped is for touch, where tapping the same machine again turns it.
func begin(tool: int, tile: Vector2i, tapped := false, quick_remove := false) -> void:
	open_stroke()
	_last = tile
	_heading = -1
	_gap = {}
	var here := Game.factory.at(tile.x, tile.y)
	if tool == REMOVE:
		if here:
			remove(tile.x, tile.y)
		elif not quick_remove:
			clear_rock(tile.x, tile.y)
	elif tapped and here and here.type == tool and tool != Data.CROSSING and tool != Data.VOID:
		rotation = (here.dir + 1) % 4
		place(tool, here.x, here.y, rotation)
	elif tool != Data.BELT or not here:
		place(tool, tile.x, tile.y, rotation)
	Sound.beep(260, 0.04)


## Carry the stroke on to a tile, one step at a time.
func drag_to(tool: int, tile: Vector2i) -> void:
	for guard in 300:
		if _last == tile:
			return
		var d := tile - _last
		var dir := (0 if d.x > 0 else 2) if absi(d.x) >= absi(d.y) else (1 if d.y > 0 else 3)
		var next := _last + Vector2i(Data.DX[dir], Data.DY[dir])
		if tool == Data.BELT:
			_drag_belt(next, dir)
			rotation = dir
		elif tool == REMOVE:
			remove(next.x, next.y)
		elif not Data.FOOTPRINTS.has(tool):
			var there := Game.factory.at(next.x, next.y)
			if (not there or there.type == Data.BELT) and not why_not(tool, next.x, next.y):
				place(tool, next.x, next.y, rotation)
		_heading = dir
		_last = next


func _drag_belt(next: Vector2i, dir: int) -> void:
	var there := Game.factory.at(next.x, next.y)
	if PlanetMap.is_ship(next.x, next.y) or (there and not there.is_path()):
		Game.say("Paths go past benches and the tower, not into them.")
		return
	var here := Game.factory.at(_last.x, _last.y)
	var blocked := "" if there else why_not(Data.BELT, next.x, next.y)
	if blocked:
		if _gap.is_empty():
			_gap = {"x": _last.x, "y": _last.y, "dir": dir if here and here.type == Data.BELT else -1}
		elif _gap.dir != dir:
			_gap.dir = -1
		Game.say(blocked)
		return
	if not _gap.is_empty():
		_bridge(next, dir, there != null)
		return
	if here and here.type == Data.BELT:
		var ours := _stroke.any(func(s: Dictionary) -> bool: return s.placed and s.placed[1] == here.x and s.placed[2] == here.y)
		if not ours and _heading >= 0 and here.dir % 2 != dir % 2:
			if _heading == dir:  # Straight across somebody else's path.
				place(Data.CROSSING, here.x, here.y, 0)
		else:
			place(Data.BELT, here.x, here.y, dir)
	elif here and here.type == Data.EXTRACTOR and _heading < 0:
		place(Data.EXTRACTOR, here.x, here.y, dir)
	if not there:
		place(Data.BELT, next.x, next.y, dir)


## If the line you drew ends close to where it began, lay the last few tiles so that the loop closes.
func _finish_loop() -> void:
	const NEAR := 3
	var drawn := _stroke.filter(func(s: Dictionary) -> bool: return s.placed and s.placed[0] == Data.BELT)
	if drawn.size() < 4:
		return
	var first := Vector2i(drawn[0].placed[1], drawn[0].placed[2])
	var last := Game.factory.at(drawn[-1].placed[1], drawn[-1].placed[2])
	if not last or last.type != Data.BELT or Game.factory.at(first.x, first.y) == null:
		return
	var ahead := Game.factory.at(last.x + Data.DX[last.dir], last.y + Data.DY[last.dir])
	var from := Vector2i(last.x, last.y)
	var gap := first - from
	if (ahead and ahead.is_path()) or absi(gap.x) + absi(gap.y) > NEAR:
		return
	for corner: Vector2i in [Vector2i(first.x, from.y), Vector2i(from.x, first.y)]:
		var route := _straight(from, corner) + _straight(corner, first)
		if route.is_empty() or not route.slice(0, -1).all(func(t: Vector2i) -> bool:
				return Game.factory.at(t.x, t.y) == null and not why_not(Data.BELT, t.x, t.y)):
			continue
		var at := from
		for t: Vector2i in route:
			place(Data.BELT, at.x, at.y, [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP].find(t - at))
			at = t
		return


## The tiles after a, up to and with b, which must be in line with it.
func _straight(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	while a != b:
		a += (b - a).sign()
		out.append(a)
	return out


## The drag came back to solid ground: span the gap with a pair of ziplines if they reach.
func _bridge(next: Vector2i, dir: int, taken: bool) -> void:
	var from := _gap
	_gap = {}
	var reach := absi(next.x - from.x) + absi(next.y - from.y)
	var straight: bool = from.dir == dir and Game.can_build(Data.LIFT)
	if straight and reach <= Data.LIFT_RANGE and not taken \
			and not why_not(Data.LIFT, next.x, next.y) and not why_not(Data.LIFT, from.x, from.y):
		if place(Data.LIFT, from.x, from.y, dir) and not place(Data.LIFT, next.x, next.y, dir):
			place(Data.BELT, from.x, from.y, dir)
	elif straight and reach > Data.LIFT_RANGE:
		Game.say("That gap is too wide for one zipline. Six tiles is the limit.")
	elif not taken:
		place(Data.BELT, next.x, next.y, dir)
