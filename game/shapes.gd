class_name Shapes
## Shape codes, and what machines do to them.
##
## A shape is four quarters of two letters each, clockwise from the top right:
## kind (see KIND_NAMES in data.gd) then colour (u r y b o p g w), or "--" for a gap.
##   "CrCrSbSb"           right half red circle, left half blue square
##   "CuCuCuCu:SrSrSrSr"  a red square nested inside a grey circle (made by the stacker)
## Dye is a star and a colour, such as "*r".

const EMPTY := "--------"

static var _steps_cache := {}


static func layers(code: String) -> PackedStringArray:
	return code.split(":")


static func is_dye(code: String) -> bool:
	return code.begins_with("*")


## A whole shape made of one quarter: "Cu" becomes "CuCuCuCu".
static func whole(quarter: String) -> String:
	return quarter.repeat(4)


static func quarters(layer: String) -> PackedStringArray:
	return PackedStringArray([layer.substr(0, 2), layer.substr(2, 2), layer.substr(4, 2), layer.substr(6, 2)])


## The different quarters in a layer, gaps left out.
static func parts(layer: String) -> PackedStringArray:
	var out := PackedStringArray()
	for q in quarters(layer):
		if q != "--" and not out.has(q):
			out.append(q)
	return out


## Which quarters hold this part, as "1100".
static func mask_of(layer: String, part: String) -> String:
	var m := ""
	for q in quarters(layer):
		m += "1" if q == part else "0"
	return m


# --- What the machines do ----------------------------------------------------

static func paint(code: String, color: String) -> String:
	var out := code
	for i in code.length():
		if code[i] >= "A" and code[i] <= "Z":
			out[i + 1] = color
	return out


static func evolve(code: String) -> String:
	var out := code
	for i in code.length():
		if Data.EVOLVES_TO.has(code[i]):
			out[i] = Data.EVOLVES_TO[code[i]]
	return out


## Joins two shapes side by side, layer by layer. Returns "" if they overlap.
static func fuse(left: String, right: String) -> String:
	var a := layers(left)
	var b := layers(right)
	var joined := PackedStringArray()
	for i in maxi(a.size(), b.size()):
		var x := a[i] if i < a.size() else EMPTY
		var y := b[i] if i < b.size() else EMPTY
		var layer := ""
		for j in [0, 2, 4, 6]:
			var p := x.substr(j, 2)
			var q := y.substr(j, 2)
			if p != "--" and q != "--":
				return ""
			layer += q if p == "--" else p
		joined.append(layer)
	return ":".join(joined)


## Puts one shape inside another. Returns "" if that would be too many layers.
static func stack(outer: String, inner: String) -> String:
	return "" if layers(outer).size() + layers(inner).size() > Data.MAX_LAYERS else outer + ":" + inner


## Returns [left half, right half]. Either can be "" if nothing was there.
static func cut(code: String) -> Array[String]:
	var left := PackedStringArray()
	var right := PackedStringArray()
	for l in layers(code):
		if l.substr(4) != "----":
			left.append("----" + l.substr(4))
		if l.left(4) != "----":
			right.append(l.left(4) + "----")
	return [":".join(left), ":".join(right)]


static func turn(code: String) -> String:
	var out := PackedStringArray()
	for l in layers(code):
		out.append(l.substr(6) + l.left(6))
	return ":".join(out)


static func turn_left(code: String) -> String:
	var out := PackedStringArray()
	for l in layers(code):
		out.append(l.substr(2) + l.left(2))
	return ":".join(out)


# --- What a shape is worth ---------------------------------------------------

const _COLOR_VALUE := {"u": 1.0, "r": 6.0, "y": 6.0, "b": 6.0, "o": 22.0, "p": 22.0, "g": 22.0, "w": 70.0}


## Base price in credits. The harder the pattern, the better it pays.
static func value(code: String) -> float:
	if is_dye(code):
		return 1.0
	var total := 0.0
	var all := layers(code)
	for l in all:
		var q := quarters(l)
		var filled := 0
		var borders := 0
		var sum := 0.0
		for i in 4:
			if q[i] != q[(i + 1) % 4]:
				borders += 1
			if q[i] != "--":
				filled += 1
				sum += _COLOR_VALUE[q[i][1]] * (3.0 if Data.EVOLVES_FROM.has(q[i][0]) else 1.0)
		var bonus := 1.0
		if borders > 0:
			if parts(l).size() == 1:
				bonus = [0.0, 8.0, 3.0 if borders == 2 else 10.0, 6.0][filled]
			else:
				bonus = [0.0, 0.0, 5.0, 11.0, 16.0][borders]
		total += sum / 2.0 * bonus
	return total * [1.0, 3.5, 9.0, 24.0][all.size() - 1]


# --- Names -------------------------------------------------------------------

const _HALVES := {"1100": "right half", "0011": "left half", "1001": "top half", "0110": "bottom half"}
const _QUARTERS := ["top right", "bottom right", "bottom left", "top left"]


static func _part_name(part: String) -> String:
	var c: String = Data.COLOR_NAMES[part[1]]
	return (c + " " if c else "") + Data.KIND_NAMES[part[0]]


static func _layer_name(layer: String) -> String:
	var u := parts(layer)
	var gap := layer.contains("--")
	var n: Array[String] = []
	for p in u:
		n.append(_part_name(p))
	var m := mask_of(layer, u[0])
	var count := m.count("1")
	if u.size() == 1:
		if count == 4:
			return n[0]
		if _HALVES.has(m):
			return _HALVES[m] + " of a " + n[0]
		if count == 1:
			return _QUARTERS[m.find("1")] + " quarter of a " + n[0]
		if count == 3:
			return n[0] + " missing its " + _QUARTERS[m.find("0")] + " quarter"
		return "two opposite quarters of a " + n[0]
	if u.size() == 2 and not gap:
		match m:
			"1100": return n[0] + " on the right, " + n[1] + " on the left"
			"0011": return n[0] + " on the left, " + n[1] + " on the right"
			"1001": return n[0] + " on top, " + n[1] + " below"
			"0110": return n[0] + " below, " + n[1] + " on top"
		if count == 3:
			return n[0] + " with a " + _QUARTERS[m.find("0")] + " quarter of " + n[1]
		if count == 1:
			return n[1] + " with a " + _QUARTERS[m.find("1")] + " quarter of " + n[0]
		return n[0] + " and " + n[1] + " checkerboard"
	return "patchwork of " + ", ".join(n.slice(0, -1)) + " and " + n[-1] + (", with a gap" if gap else "")


static func name_of(code: String) -> String:
	if is_dye(code):
		return Data.COLOR_NAMES[code[1]] + " dye"
	var names := PackedStringArray()
	for l in layers(code):
		names.append(_layer_name(l))
	var text := ", holding a ".join(names)
	for w in ["two", "top", "bottom", "left", "right", "patch"]:
		text = text.replace("holding a " + w, "holding " + w)
	return text.replace(" a o", " an o")


## What a deposit holds, such as "circles" or "red dye".
static func ore_name(code: String) -> String:
	return name_of(code) if is_dye(code) else Data.KIND_NAMES[code[0]] + "s"


# --- Recipes -----------------------------------------------------------------

## How to make a shape: a list of {machine, text, out}.
static func steps(code: String) -> Array:
	if not _steps_cache.has(code):
		_steps_cache[code] = _Recipe.new().build(code)
	return _steps_cache[code]


## Tiles covered by one of each machine in the recipe.
static func recipe_tiles(code: String) -> int:
	var n := 0
	for s in steps(code):
		n += Data.FOOTPRINTS[s.machine].cells.size() if Data.FOOTPRINTS.has(s.machine) else 1
	return n


## The licences needed to give a single layer its pattern.
static func pattern_licences(layer: String) -> Array:
	var u := parts(layer)
	if u.size() == 1:
		if not layer.contains("--"):
			return []
		var m := mask_of(layer, u[0])
		if m == "1100" or m == "0011":
			return ["cut"]
		if _HALVES.has(m) or m.count("1") == 1:
			return ["cut", "rot"]
		return ["cut", "rot", "fuse"]
	var q := quarters(layer)
	return ["cut", "fuse"] if q[0] == q[1] and q[2] == q[3] else ["cut", "rot", "fuse"]


class _Recipe:
	var list := []

	func build(code: String) -> Array:
		var made: Array[String] = []
		for l in Shapes.layers(code):
			var pieces: Array[String] = []
			for p in Shapes.parts(l):
				pieces.append(piece(p, Shapes.mask_of(l, p)))
			made.append(pieces.reduce(join))
		made.reduce(nest)
		return list

	func nest(outer: String, inner: String) -> String:
		return add(Data.STACKER, "Stack, with the inner shape in the side arm", outer + ":" + inner)

	func add(machine: int, text: String, out: String) -> String:
		for s in list:
			if s.out == out:
				return out
		list.append({"machine": machine, "text": text, "out": out})
		return out

	func dye(k: String) -> void:
		if Data.MIX_RECIPE.has(k):
			var pair: Array = Data.MIX_RECIPE[k]
			dye(pair[0])
			dye(pair[1])
			add(Data.MIXER, "Mix %s and %s dye" % [Data.COLOR_NAMES[pair[0]], Data.COLOR_NAMES[pair[1]]], "*" + k)
		else:
			add(Data.EXTRACTOR, "Dig %s dye" % Data.COLOR_NAMES[k], "*" + k)

	func full(part: String) -> void:
		var raw: String = Data.EVOLVES_FROM.get(part[0], part[0])
		add(Data.EXTRACTOR, "Dig %ss" % Data.KIND_NAMES[raw], Shapes.whole(raw + "u"))
		if raw != part[0]:
			add(Data.EVOLVER, "Evolve into %ss" % Data.KIND_NAMES[part[0]], Shapes.whole(part[0] + "u"))
		if part[1] != "u":
			dye(part[1])
			add(Data.PAINTER, "Paint them %s" % Data.COLOR_NAMES[part[1]], Shapes.whole(part))

	func masked(part: String, mask: String) -> String:
		var s := ""
		for c in mask:
			s += part if c == "1" else "--"
		return s

	func join(a: String, b: String) -> String:
		return add(Data.FUSER, "Fuse the pieces together", Shapes.fuse(a, b))

	func cut_keep(side: String, part: String, mask: String) -> String:
		return add(Data.CUTTER, "Cut, keep the %s piece" % side, masked(part, mask))

	func turned(part: String, mask: String) -> String:
		return add(Data.ROTATOR, "Rotate once", masked(part, mask))

	## Make only some quarters of a part.
	func piece(part: String, mask: String) -> String:
		match mask:
			"1111":
				full(part)
				return Shapes.whole(part)
			"1100":
				full(part)
				return cut_keep("right", part, mask)
			"0011":
				full(part)
				return cut_keep("left", part, mask)
			"0110":
				piece(part, "1100")
				return turned(part, mask)
			"1001":
				piece(part, "0011")
				return turned(part, mask)
			"0100":
				piece(part, "0110")
				return cut_keep("right", part, mask)
			"0010":
				piece(part, "0110")
				return cut_keep("left", part, mask)
			"1000":
				piece(part, "1001")
				return cut_keep("right", part, mask)
			"0001":
				piece(part, "1001")
				return cut_keep("left", part, mask)
			"1010": return join(piece(part, "1000"), piece(part, "0010"))
			"0101": return join(piece(part, "0100"), piece(part, "0001"))
			"1110": return join(piece(part, "1100"), piece(part, "0010"))
			"0111": return join(piece(part, "0011"), piece(part, "0100"))
			"1011": return join(piece(part, "0011"), piece(part, "1000"))
		return join(piece(part, "1100"), piece(part, "0001"))
