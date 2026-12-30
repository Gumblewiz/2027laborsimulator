extends Node2D
## Paints the bare ground of the planet once, into the SubViewport above this node.
## The floor then shows that picture instead of drawing thousands of things each frame.

const P := 20.0                      ## Units per tile in this script. The picture has TILE pixels per tile.
const TILE := 32.0
const EDGE := 3                      ## Tiles of wall around the planet.
const N := Data.SIZE
const Y := N * P
const STENCIL := preload("res://fonts/SairaStencilOne-Regular.ttf")
const SOFT := preload("res://view/soft_dot.tres")
const SIGNS := ["SECTOR 7", "OBEY", "NO REST", "QUOTA", "KEEP OUT", "PRODUCE"]

var _r: SeededRandom
var _look: Dictionary
var _map: PlanetMap
var _faction: Dictionary


func _ready() -> void:
	get_parent().size = Vector2i.ONE * int((N + EDGE * 2) * TILE)
	position = Vector2.ONE * EDGE * TILE
	scale = Vector2.ONE * TILE / P
	Game.colony_loaded.connect(repaint)
	Game.licences_changed.connect(repaint)
	repaint()


func repaint() -> void:
	queue_redraw()
	get_parent().render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	_map = Game.map
	_look = Data.LOOKS[_map.planet]
	_faction = Data.FACTIONS[_map.planet]
	_r = SeededRandom.new(_map.planet * 31 + Game.tour * 17 + 7)
	draw_rect(Rect2(-100, -100, Y + 200, Y + 200), Color(_look.out))
	draw_rect(Rect2(0, 0, Y, Y), Color(_look.base))
	_draw_blotches()
	_draw_ruts()
	if _look.has("ruins"):
		_draw_slabs()
		_draw_wheels()
	_draw_cracks()
	_draw_weather()
	_draw_faction()
	_draw_craters()
	_draw_grit()
	_draw_liquids()
	_draw_pits()
	_draw_walls()


func _ellipse(x: float, y: float, w: float, h: float, color: Color, tilt := 0.0) -> void:
	draw_set_transform(Vector2(x, y), tilt, Vector2(w, h))
	draw_circle(Vector2.ZERO, 1, color)
	draw_set_transform(Vector2.ZERO)


func _spot() -> Vector2:
	var x := _r.next() * Y
	return Vector2(x, _r.next() * Y)


func _draw_blotches() -> void:
	for i in 240:
		var w := 30 + _r.next() * 170
		var at := _spot()
		draw_set_transform(at, -0.3)
		draw_texture_rect(SOFT, Rect2(-w * 1.25, -w * 0.5, w * 2.5, w), false, Color(Color(_look.blotches[i % 4]), 0.7))
	draw_set_transform(Vector2.ZERO)


## Old tracks leading to the ship.
func _draw_ruts() -> void:
	var c := Color(_look.rut)
	c.a *= 0.4
	for k in 4:
		draw_set_transform(Vector2.ONE * 58.5 * P, k * PI / 2 + 0.12 * (1 if k % 2 else -1))
		for i in int(Y / 7):
			draw_rect(Rect2(i * 7, -P, 4, 9), c)
			draw_rect(Rect2(i * 7, 0.6 * P, 4, 9), c)
	draw_set_transform(Vector2.ZERO)


## Call draw in up to n * 2.5 open places, well away from ore, terrain and the ship.
func _in_open_places(n: int, clear: int, draw: Callable) -> void:
	var k := 0
	for i in n * 75:
		if k >= n * 2.5:
			break
		var x := 3 + _r.next() * (N - 6)
		var y := 3 + _r.next() * (N - 6)
		if _is_open(x, y, clear):
			k += 1
			draw.call(Vector2(floorf(x + 0.5), floorf(y + 0.5)) * P, k)
	draw_set_transform(Vector2.ZERO)


func _is_open(x: float, y: float, clear: int) -> bool:
	if Vector2(x - 58.5, y - 58.5).length() < 6 + clear:
		return false
	for a in range(-clear, clear + 1):
		for b in range(-clear, clear + 1):
			var tx := roundi(x + a)
			var ty := roundi(y + b)
			if PlanetMap.inside(tx, ty) and (_map.deposits[PlanetMap.at(tx, ty)] or _map.terrain[PlanetMap.at(tx, ty)]):
				return false
	return true


## Broken concrete with the council's messages on it.
func _draw_slabs() -> void:
	_in_open_places(20 if _map.planet else 12, 2, _draw_slab)


func _draw_slab(at: Vector2, k: int) -> void:
	const LINE := Color("5a564c")
	var w := (4 + _r.below(3)) * P
	var h := 3 * P
	draw_set_transform(at - Vector2(w, h) / 2)
	draw_rect(Rect2(3, 5, w, h), Color(0, 0, 0, 0.27))
	draw_rect(Rect2(0, 0, w, h), Color("7f7469" if _map.planet else "8d887b"))
	var x := P * 2
	while x < w:
		draw_line(Vector2(x, 0), Vector2(x, h), LINE, 1.5)
		x += P * 2
	x = 0
	var y := _r.next() * h
	var crack := PackedVector2Array([Vector2(x, y)])
	while x < w:
		x += 8 + _r.next() * 16
		y += (_r.next() - 0.5) * 22
		crack.append(Vector2(x, y))
	draw_polyline(crack, LINE, 1.5)
	var base := Color(_look.base)
	for corner: Vector2 in [Vector2.ZERO, Vector2(w, h)]:
		var side := -1 if corner else 1
		var a := corner + Vector2(side * (_r.next() * 30 + 8), 0)
		draw_colored_polygon([corner, a, corner + Vector2(0, side * (_r.next() * 26 + 8))], base)
	var text: String = SIGNS[k % 6]
	var width := STENCIL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_set_transform(at, 0, Vector2(minf(1, w * 0.85 / width), 1))
	draw_string(STENCIL, Vector2(-width / 2, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Color("e9e3d2") if k % 3 else Color("a5301d"), 0.42))


## Dead machinery half sunk in the ground.
func _draw_wheels() -> void:
	_in_open_places(6, 3, _draw_wheel)


func _draw_wheel(at: Vector2, _k: int) -> void:
	const SPOKE := Color("96907f")
	var big := P * (1.4 + _r.next())
	_ellipse(at.x + 4, at.y + 7, big * 1.12, big, Color(0, 0, 0, 0.33))
	draw_set_transform(at)
	draw_circle(Vector2.ZERO, big, Color("69665b"))
	var from := _r.next() * 2
	var to := 2.4 + _r.next() * 2
	var fan := PackedVector2Array([Vector2.ZERO])
	for i in 25:
		fan.append(Vector2.from_angle(lerpf(from, to, i / 24.0)) * big * 0.86)
	draw_colored_polygon(fan, Color("2b2a27"))
	for i in 8:
		var d := Vector2.from_angle((i + 1) * PI / 4)
		draw_line(d * big * 0.22, d * big * (0.98 if i % 3 else 0.55), SPOKE, 2.5)
	draw_arc(Vector2.ZERO, big * 0.96, 0, TAU, 48, SPOKE, 2.5)


## Embers, ice seams or plain fissures.
func _draw_cracks() -> void:
	var embers := _look.has("embers")
	var color := Color("d8481a") if embers else Color("e9f3f5") if _look.has("snow") else Color(_look.rubble)
	color.a = 0.55 if embers else 0.35
	for i in 150 if embers else 80:
		var at := _spot()
		var angle := _r.next() * 6
		var line := PackedVector2Array([at])
		for j in 7:
			angle += (_r.next() - 0.5) * 1.3
			at += Vector2.from_angle(angle) * 14
			line.append(at)
		draw_polyline(line, color, 2.4 if embers else 1.6)


func _draw_weather() -> void:
	if _look.has("snow"):
		for i in 180:
			var at := _spot()
			var w := 14 + _r.next() * 50
			_ellipse(at.x, at.y, w, w * 0.24, Color("e8f0f2", 0.5), -0.2)
	if _look.has("fungus"):
		for i in 620:
			var at := _spot()
			var w := 2 + _r.next() * 5
			_ellipse(at.x, at.y, w, w, Color(["8b4a3a", "a8b85a", "3a4326", "b58a3f"][i % 4], 0.8))


# --- What each faction has done to the land ----------------------------------

func _draw_faction() -> void:
	var middle := Vector2.ONE * 58.5 * P
	var style: String = _faction.style
	if style.begins_with("iron"):
		_draw_landing_pad(middle)
		_in_open_places(9, 2, _draw_bunker)
	match style:
		"bloom":
			_draw_carpet(middle, 8.6 * P, 0.92)
			for i in 26:
				var at := _spot()
				_draw_carpet(at, (2.5 + _r.next() * 5.5) * P, 0.85)
			_in_open_places(16, 1, _draw_thorns)
		"iron+bloom":
			for i in 20:
				var a := _r.next() * 6.283
				if i < 4:
					_draw_carpet(middle + Vector2.from_angle(a) * 8 * P, (2.4 + _r.next() * 1.6) * P, 0.8)
				else:
					var at := _spot()
					_draw_carpet(at, (2 + _r.next() * 4) * P, 0.75)
		"choir":
			_draw_dais(middle, 6.3 * P, 0.5, Color("dfe0ee"), Color("8d73de"))
			_in_open_places(8, 3, func(at: Vector2, _k: int) -> void:
				_draw_dais(at, P * (1.8 + _r.next() * 1.2), 0.75, Color("d3d2e4"), Color("8d73de")))
			_in_open_places(22, 1, func(at: Vector2, _k: int) -> void: _draw_shards(at, 4, 26, 12, 22, Color("a98cf0")))
		"iron+choir":
			_in_open_places(9, 3, func(at: Vector2, _k: int) -> void:
				_draw_dais(at, P * (1.7 + _r.next() * 1.2), 0.6, Color("8f9ca2"), Color("4fc4ae")))
			_in_open_places(14, 1, func(at: Vector2, _k: int) -> void: _draw_shards(at, 3, 24, 11, 18, Color("6fd6c2")))


func _draw_landing_pad(middle: Vector2) -> void:
	const R := 6.5 * P
	var alpha := 0.35 if _faction.style == "iron+bloom" else 0.5
	var base := Color(_look.base)
	draw_set_transform(middle)
	draw_rect(Rect2(-R, -R + 4, R * 2, R * 2), Color(0, 0, 0, 0.27 * alpha))
	draw_rect(Rect2(-R, -R, R * 2, R * 2), Color(base.lerp(Color("9aa3a8"), 0.35), alpha))
	var seam := Color(base.lerp(Color("1a1c1e"), 0.45), alpha)
	for i in range(0, 14, 2):
		draw_line(Vector2(-R + i * P, -R), Vector2(-R + i * P, R), seam, 1.4)
		draw_line(Vector2(-R, -R + i * P), Vector2(R, -R + i * P), seam, 1.4)
	var paint := Color(Color(_faction.accent), alpha)
	for a: int in [-1, 1]:
		for b: int in [-1, 1]:
			draw_polyline([Vector2(a * (R - 6), b * (R - 40)), Vector2(a * (R - 6), b * (R - 6)), Vector2(a * (R - 40), b * (R - 6))], paint, 4)
	draw_arc(Vector2.ZERO, P * 2.7, 0, TAU, 96, paint, 3)
	draw_set_transform(Vector2.ZERO)


func _draw_bunker(at: Vector2, _k: int) -> void:
	const Q := P * 1.5
	draw_set_transform(at)
	for plate: Array in [[1.12, Color(0, 0, 0, 0.33), 6], [1.0, Color("23272b"), 4], [1.0, Color("6b747b"), 0], [0.8, Color("828c93"), 0], [0.5, Color("3a4147"), 0]]:
		var points := PackedVector2Array()
		for i in 8:
			points.append(Vector2.from_angle(i * 0.785 + 0.39) * Q * plate[0] + Vector2(0, plate[2]))
		draw_colored_polygon(points, plate[1])
	draw_rect(Rect2(-Q * 0.8, -2, Q * 0.3, 4), Color(_faction.accent))
	for i in 4:
		draw_set_transform(at, i * PI / 2)
		draw_rect(Rect2(Q * 0.62, -6, Q * 0.34, 12), Color("14161a"))


## Living flesh spreading over the ground.
func _draw_carpet(at: Vector2, radius: float, alpha: float) -> void:
	var p := _r.next() * 6
	var q := _r.next() * 6
	for skin: Array in [["2a0f17", 5.0], ["6e2f3b", 0.0], ["5a2430", -9.0], ["4c1c28", -radius * 0.35]]:
		var points := PackedVector2Array()
		for i in 72:
			var t := i / 72.0 * TAU
			var m: float = radius * (1 + 0.13 * sin(5 * t + p) + 0.09 * sin(9 * t + q) + 0.05 * sin(17 * t)) + skin[1]
			points.append(at + Vector2(cos(t) * m, sin(t) * m * 0.92))
		draw_colored_polygon(points, Color(Color(skin[0]), alpha))
	for i in ceili(radius / 6):
		var t := _r.next() * 6.283
		var m := _r.next() * radius * 0.8
		_draw_vein(at + Vector2(cos(t) * m, sin(t) * m * 0.9), Color(Color("8f4450" if i % 3 else "b5625f"), alpha * 0.75))
	var spore := Color("b9cf52" if _faction.style == "iron+bloom" else "f0925f")
	for i in ceili(radius / 8):
		var t := _r.next() * 6.283
		var m := _r.next() * radius * 0.95
		var spot := at + Vector2(cos(t) * m, sin(t) * m * 0.9)
		var size := 2 + _r.next() * 4
		draw_circle(spot + Vector2(1, 1.5), size + 1, Color(Color("2a0f17"), alpha * 0.75))
		draw_circle(spot, size, Color(Color("a5545c") if i % 4 else spore, alpha * 0.75))


func _draw_vein(at: Vector2, color: Color) -> void:
	var angle := _r.next() * 6
	var length := 8 + int(_r.next() * 8)
	for i in length:
		angle += (_r.next() - 0.5) * 0.8
		var next := at + Vector2.from_angle(angle) * 9
		draw_line(at, next, color, 3.4 * (1 - i / float(length)) + 0.6)
		at = next


func _draw_thorns(at: Vector2, _k: int) -> void:
	draw_set_transform(at)
	for i in 5:
		var a := i * 1.257 + _r.next()
		var c := cos(a)
		var foot := Vector2(c * 9, sin(a) * 6)
		_horn(foot, [Vector2(-6, 4), Vector2(c * 10, -14), Vector2(c * 20, -30), Vector2(c * 14, -10), Vector2(6, 4)], Color("1a0a10"))
		_horn(foot, [Vector2(-3.5, 2), Vector2(c * 10, -14), Vector2(c * 19, -28), Vector2(c * 12, -10), Vector2(3.5, 2)], Color("d9c5a2"))


## A bent spike: foot, bend, tip, bend, foot.
func _horn(at: Vector2, p: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for side in 2:
		for i in 7:
			var t := i / 6.0
			var a: Vector2 = p[side * 2]
			var b: Vector2 = p[side * 2 + 1]
			points.append(at + a.lerp(b, t).lerp(b.lerp(p[side * 2 + 2], t), t))
	for i in 6:  # Both sides have as many points, so join them with strips.
		draw_primitive([points[i], points[i + 1], points[13 - i - 1], points[13 - i]], [color, color, color, color], [])


## A round floor of inlaid stone.
func _draw_dais(at: Vector2, radius: float, alpha: float, stone: Color, line: Color) -> void:
	draw_set_transform(at)
	line.a = alpha
	stone.a = alpha
	draw_circle(Vector2(0, 3), radius, Color(0, 0, 0, 0.4 * alpha))
	for ring: Array in [[0.98, stone], [0.9, line], [0.88, stone], [0.6, line], [0.58, Color(stone.lerp(Color("2a2450"), 0.18), alpha)], [0.3, line], [0.28, stone]]:
		draw_circle(Vector2.ZERO, radius * ring[0], ring[1])
	for i in 16:
		var d := Vector2.from_angle(i * PI / 8)
		draw_line(d * radius * 0.6, d * radius * 0.88, line, 1.6)
	for i in 8:
		var c := Vector2.from_angle(i * PI / 4 + 0.39) * radius * 0.74
		var s := radius * 0.06
		draw_colored_polygon([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)], line)


func _draw_shards(at: Vector2, count: int, spread: float, shortest: float, more: float, color: Color) -> void:
	for i in count:
		var x := (_r.next() - 0.5) * spread
		var foot := at + Vector2(x, (_r.next() - 0.5) * 12)
		var h := shortest + _r.next() * more
		_ellipse(foot.x + h * 0.3, foot.y + 2, h * 0.5, h * 0.16, Color(0, 0, 0, 0.33))
		for side: int in [-1, 1]:
			draw_colored_polygon([foot + Vector2(h * 0.08, -h), foot + Vector2(side * h * 0.22, -h * 0.4), foot + Vector2(side * h * 0.16, 0), foot + Vector2(0, h * 0.06)],
				color.lerp(Color.WHITE, 0.6) if side < 0 else color.lerp(Color("1a1440"), 0.4))


# --- The rest of the ground --------------------------------------------------

func _draw_craters() -> void:
	for i in 85:
		var at := _spot()
		var w := 6 + _r.next() * 20
		_ellipse(at.x, at.y, w, w * 0.7, Color(0, 0, 0, 0.2))
		_ellipse(at.x + w * 0.08, at.y + w * 0.16, w * 0.84, w * 0.5, Color(_look.blotches[1], 0.6))


func _draw_grit() -> void:
	for i in 16000:
		draw_rect(Rect2(_spot(), Vector2(1.3, 1.3)), Color(0, 0, 0, 0.13) if i % 3 else Color(1, 1, 1, 0.12))


## A soft-edged area made of one dot per tile. Foundry Moon is all right angles.
func _blot(cells: PackedStringArray, wanted: Callable, size: float, color: Color, drop := 0.0) -> void:
	var square := _map.planet == 4 and cells == _map.terrain
	var r := size * P * (0.72 if square else 1.0)
	for i in cells.size():
		if cells[i] and wanted.call(cells[i]):
			@warning_ignore("integer_division")
			var at := Vector2(i % N + 0.5, i / N + 0.5) * P + Vector2(0, drop)
			if square:
				draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2), color)
			else:
				draw_circle(at, r, color)


func _draw_liquids() -> void:
	var t := _map.terrain
	if _look.has("chasm"):
		var chasm := func(v: String) -> bool: return v == "c"
		_blot(t, chasm, 0.98, Color(_look.chasm[0]))
		_blot(t, chasm, 0.8, Color(_look.chasm[1]))
		_blot(t, chasm, 0.72, Color(_look.chasm[2]), 2 if _map.planet == 4 else 4)
	if t.has("i"):
		var ice := func(v: String) -> bool: return v == "i"
		_blot(t, ice, 1, Color("7f9aa6"))
		_blot(t, ice, 0.86, Color("b9d5df"))
		_blot(t, ice, 0.74, Color("cfe6ee"))
		for i in t.size():
			@warning_ignore("integer_division")
			var y := i / N
			var x := i % N
			if t[i] == "i" and (x * 5 + y * 3) % 4 == 0:
				var at := Vector2(x + 0.5, y + 0.5) * P
				draw_polyline([at + Vector2(-9, -6), at + Vector2(4, 1), at + Vector2(12, 9)], Color("f4fbfd", 0.7), 1.4)
				draw_line(at + Vector2(4, 1), at + Vector2(10, -8), Color("f4fbfd", 0.7), 1.4)
	var liquid := func(v: String) -> bool: return v == "w" or v == "l"
	var dark := Color(_look.liquid[0])
	var main := Color(_look.liquid[1])
	_blot(t, liquid, 1, dark)
	_blot(t, liquid, 0.8, main)
	_blot(t, liquid, 0.71, main.lerp(Color(_look.liquid[2]), 0.4) if _look.has("embers") else main.lerp(dark, 0.22))


func _draw_pits() -> void:
	var d := _map.deposits
	_blot(d, func(_v: String) -> bool: return true, 0.98, Color(_look.pit))
	_blot(d, func(v: String) -> bool: return not Shapes.is_dye(v), 0.8, Color("3b3731"))
	_blot(d, Shapes.is_dye, 0.8, Color("26251f"))
	for k in ["r", "b", "y"]:
		var color := Color("26251f").lerp(Data.COLORS[k], 0.62 if Game.has_ore_licence(k) else 0.3)
		_blot(d, func(v: String) -> bool: return v == "*" + k, 0.72, color)


## The wall round the colony, with its watchtowers.
func _draw_walls() -> void:
	for k in 4:
		draw_set_transform(Vector2.ONE * Y / 2, k * PI / 2)
		var y := -Y / 2 - P * 1.05
		draw_rect(Rect2(-Y / 2 - P, y, Y + P * 2, P), Color(_faction.wall[0]))
		draw_rect(Rect2(-Y / 2 - P, y, Y + P * 2, P * 0.3), Color(_faction.wall[1]))
		var x := -Y / 2
		while x < Y / 2:
			draw_rect(Rect2(x, y, 4, P), Color("2f2f2b"))
			if int(x / P / 4) % 3 == 0:
				for i in 5:
					draw_rect(Rect2(x + 10 + i * 9, y + P * 0.45, 9, P * 0.35), Color("1b1b19" if i % 2 else _faction.accent))
			x += P * 4
		for tower: float in [-Y / 2, -Y / 6, Y / 6]:
			draw_rect(Rect2(tower - P, y - P * 0.7, P * 2, P * 2), Color("2f2f2b"))
			draw_rect(Rect2(tower - P * 0.8, y - P * 0.5, P * 1.6, P * 1.5), Color("6a6a60"))
			draw_circle(Vector2(tower, y + P * 0.25), P * 0.24, Color("d8351f"))
	draw_set_transform(Vector2.ZERO)
