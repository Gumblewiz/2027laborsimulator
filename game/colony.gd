class_name Colony
extends RefCounted
## What the game remembers about one planet you have landed on.

var base := "C"                      ## The kind of shape dug beside the ship.
var orders: Array[OrderBook.Order] = []
var orders_filled := 0
var clearance := 0                   ## 0 to 4, up one for every four orders.
var owned: Array = [Data.HOME_SECTOR]
var cleared: Array = []              ## Tiles where loose rock was removed.
var skipped := ""                    ## What the last order that left was waiting for.
var rates := {}                      ## Shapes a second reaching the ship, by code.
## Every machine as [type, x, y, dir]. A new colony gets one working line.
var machines: Array = [
	[Data.EXTRACTOR, Data.MID - 4, Data.MID, 0], [Data.BELT, Data.MID - 3, Data.MID, 0], [Data.BELT, Data.MID - 2, Data.MID, 0],
]


# The short names match the save codes of the web version, so the two can trade saves.
func pack() -> Dictionary:
	return {
		"ord": orders_filled, "st": clearance, "orders": orders.map(func(o: OrderBook.Order) -> Dictionary: return o.pack()),
		"rate": rates, "ents": machines, "clr": cleared, "own": owned, "base": base, "skip": skipped if skipped else null,
	}


static func unpack(d: Dictionary) -> Colony:
	var c := Colony.new()
	c.base = d.get("base", "C")
	c.orders_filled = int(d.get("ord", 0))
	c.clearance = int(d.get("st", 0))
	c.owned = _ints(d.get("own"), c.owned)
	c.cleared = _ints(d.get("clr"), [])
	c.skipped = d.skip if d.get("skip") is String else ""
	if d.get("rate") is Dictionary:
		c.rates = d.rate
	if d.get("orders") is Array:
		for o: Dictionary in d.orders:
			c.orders.append(OrderBook.Order.unpack(o))
	if d.get("ents") is Array:
		c.machines = d.ents.map(func(e: Array) -> Array: return _ints(e, []))
	return c


static func _ints(list: Variant, fallback: Array) -> Array:
	return list.map(func(v: Variant) -> int: return int(v)) if list is Array else fallback
