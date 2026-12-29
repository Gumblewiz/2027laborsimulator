class_name Colony
extends RefCounted
## What the game remembers about one land you have settled.

var base := "C"                      ## The kind of shape dug beside the tower.
var orders: Array[OrderBook.Order] = []
var orders_filled := 0
var clearance := 0                   ## 0 to 4, up one for every four orders.
var owned: Array = [Data.HOME_SECTOR]
var cleared: Array = []              ## Tiles where loose rock was removed.
var old_land: Array = []             ## Squares that keep the ore they had before nodes became small.
var rates := {}                      ## Shapes a second reaching the ship, by code.
## Every path tile and bench as [type, x, y, dir]. A new land gets one pit and one small loop past the tower.
var machines: Array = [
	[Data.EXTRACTOR, Data.MID - 4, Data.MID, 0],
	[Data.BELT, Data.MID - 3, Data.MID + 1, 3], [Data.BELT, Data.MID - 3, Data.MID, 3], [Data.BELT, Data.MID - 3, Data.MID - 1, 0],
	[Data.BELT, Data.MID - 2, Data.MID - 1, 1], [Data.BELT, Data.MID - 2, Data.MID, 1], [Data.BELT, Data.MID - 2, Data.MID + 1, 2],
]


# The short names are the ones Tribute Factory uses.
func pack() -> Dictionary:
	return {
		"ord": orders_filled, "st": clearance, "orders": orders.map(func(o: OrderBook.Order) -> Dictionary: return o.pack()),
		"rate": rates, "ents": machines, "clr": cleared, "own": owned, "keep": old_land, "base": base,
	}


## most_layers is how high you can stack.
static func unpack(d: Dictionary, most_layers: int) -> Colony:
	var c := Colony.new()
	c.base = d.get("base", "C")
	c.orders_filled = int(d.get("ord", 0))
	c.clearance = int(d.get("st", 0))
	c.owned = _ints(d.get("own"), c.owned)
	c.cleared = _ints(d.get("clr"), [])
	c.old_land = _ints(d.get("keep"), c.owned.duplicate())
	if d.get("rate") is Dictionary:
		for code: String in d.rate:  # Older saves may hold stacks from before the stacker.
			if Shapes.layers(code).size() <= most_layers:
				c.rates[code] = d.rate[code]
	if d.get("orders") is Array:
		for o: Dictionary in d.orders:
			c.orders.append(OrderBook.Order.unpack(o))
	if d.get("ents") is Array:
		c.machines = d.ents.map(func(e: Array) -> Array: return _ints(e, []))
	return c


static func _ints(list: Variant, fallback: Array) -> Array:
	return list.map(func(v: Variant) -> int: return int(v)) if list is Array else fallback
