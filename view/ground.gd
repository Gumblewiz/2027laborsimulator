extends Node2D
## Paints the bare ground of the planet once, into the SubViewport above this node.
## The floor then shows that picture instead of drawing thousands of things each frame.

const P := 20.0                      ## Painted pixels per tile.
const EDGE := 3                      ## Tiles of wall around the planet.
const N := Data.SIZE
const Y := N * P
const DOT := preload("res://art/ui/dot.png")
const STENCIL := preload("res://fonts/MedievalSharp.ttf")
const SIGNS := ["MORE RUNES", "OBEY", "NO NAPS", "HE SEES YOU", "NO FROGS", "HOP TO IT"]

var _r: SeededRandom
var _look: Dictionary
var _map: PlanetMap


func _ready() -> void:
	get_parent().size = Vector2i.ONE * int((N + EDGE * 2) * P)
	position = Vector2.ONE * EDGE * P
	Game.colony_loaded.connect(repaint)
	Game.licences_changed.connect(repaint)
	repaint()


func repaint() -> void:
	queue_redraw()
	get_parent().render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	_map = Game.map
	_look = Data.LOOKS[_map.planet]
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
	_draw_craters()
	_draw_grit()
	_draw_liquids()
	_draw_pits()
	_draw_walls()


func _ellipse(x: float, y: float, w: float, h: float, color: Color, tilt := 0.0) -> void:
	draw_set_transform(Vector2(x, y), tilt)
	draw_texture_rect(DOT, Rect2(-w, -h, w * 2, h * 2), false, color)
	draw_set_transform(Vector2.ZERO)


func _spot() -> Vector2:
	var x := _r.next() * Y
	return Vector2(x, _r.next() * Y)


func _draw_blotches() -> void:
	for i in 240:
		var w := 30 + _r.next() * 170
		var at := _spot()
		_ellipse(at.x, at.y, w, w * 0.4, Color(Color(_look.blotches[i % 4]), 0.55), -0.3)


## Old cart tracks leading to the tower.
func _draw_ruts() -> void:
	var c := Color(_look.rut)
	c.a *= 0.4
	for k in 4:
		draw_set_transform(Vector2.ONE * 58.5 * P, k * PI / 2 + 0.12 * (1 if k % 2 else -1))
		for i in int(Y / 7):
			draw_rect(Rect2(i * 7, -P, 4, 9), c)
			draw_rect(Rect2(i * 7, 0.6 * P, 4, 9), c)
	draw_set_transform(Vector2.ZERO)


## Up to n * 2.5 open places, well away from ore, terrain and the tower.
func _open_places(n: int, clear: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in n * 75:
		if out.size() >= n * 2.5:
			break
		var x := 3 + _r.next() * (N - 6)
		var y := 3 + _r.next() * (N - 6)
		if _is_open(x, y, clear):
			out.append(Vector2(roundf(x), roundf(y)) * P)
	return out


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


## Broken flagstones with the wizard's messages on them.
func _draw_slabs() -> void:
	var moon := _map.planet > 0
	var k := 0
	for at in _open_places(20 if moon else 12, 2):
		k += 1
		var w := (4 + _r.below(3)) * P
		var h := 3 * P
		draw_set_transform(at - Vector2(w, h) / 2)
		draw_rect(Rect2(3, 5, w, h), Color(0, 0, 0, 0.27))
		draw_rect(Rect2(0, 0, w, h), Color("7a7285" if moon else "8b9080"))
		var x := P * 2
		while x < w:
			draw_line(Vector2(x, 0), Vector2(x, h), Color("55564c"), 1.5)
			x += P * 2
		x = 0
		var y := _r.next() * h
		var crack := PackedVector2Array([Vector2(x, y)])
		while x < w:
			x = minf(w, x + 8 + _r.next() * 16)
			y = clampf(y + (_r.next() - 0.5) * 22, 0, h)
			crack.append(Vector2(x, y))
		draw_polyline(crack, Color("55564c"), 1.5, true)
		var base := Color(_look.base)
		draw_colored_polygon([Vector2.ZERO, Vector2(_r.next() * 30 + 8, 0), Vector2(0, _r.next() * 26 + 8)], base)
		draw_colored_polygon([Vector2(w, h), Vector2(w - _r.next() * 30 - 8, h), Vector2(w, h - _r.next() * 26 - 8)], base)
		var text: String = SIGNS[k % 6]
		var width := STENCIL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_set_transform(at, 0, Vector2(minf(1, w * 0.85 / width), 1))
		draw_string(STENCIL, Vector2(-width / 2, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Color("e9e3d2") if k % 3 else Color("a5301d"), 0.42))
	draw_set_transform(Vector2.ZERO)


## Old mill wheels half sunk in the ground.
func _draw_wheels() -> void:
	for at in _open_places(6, 3):
		var big := P * (1.4 + _r.next())
		_ellipse(at.x + 4, at.y + 7, big * 1.12, big, Color(0, 0, 0, 0.33))
		_ellipse(at.x, at.y, big, big, Color("6b5030"))
		draw_set_transform(at)
		var from := _r.next() * 2
		var fan := PackedVector2Array([Vector2.ZERO])
		var to := 2.4 + _r.next() * 2
		for i in 25:
			fan.append(Vector2.from_angle(lerpf(from, to, i / 24.0)) * big * 0.86)
		draw_colored_polygon(fan, Color("3a2a18"))
		for i in 8:
			var d := Vector2.from_angle((i + 1) * PI / 4)
			draw_line(d * big * 0.22, d * big * (0.98 if i % 3 else 0.55), Color("96703f"), 2.5, true)
		draw_arc(Vector2.ZERO, big * 0.96, 0, TAU, 48, Color("96703f"), 2.5, true)
	draw_set_transform(Vector2.ZERO)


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
		draw_polyline(line, color, 2.4 if embers else 1.6, true)


func _draw_weather() -> void:
	if _look.has("meadow"):
		for i in 2600:               # Grass.
			var at := _spot()
			var c := Color("7fa052" if i % 3 else "425a2b", 0.75)
			for k in 3:
				draw_line(at + Vector2(k * 3 - 3, 0), at + Vector2(k * 4 - 4, -5 - _r.next() * 3), c, 1.4)
		for i in 420:                # Flowers, and the odd toadstool.
			var at := _spot()
			if i % 6:
				_ellipse(at.x, at.y, 2.6, 2.6, Color(["f4e7a0", "e6b3d8", "ffffff", "a9c8f0"][i % 4], 0.9))
				_ellipse(at.x, at.y, 1.1, 1.1, Color("c98a2c"))
			else:
				_ellipse(at.x, at.y + 3, 2, 3.4, Color("efe6d2"))
				_ellipse(at.x, at.y, 5, 3.4, Color("c0392b"))
				_ellipse(at.x - 1.5, at.y - 0.8, 1, 0.8, Color("ffffff"))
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


func _draw_craters() -> void:
	for i in 85:
		var at := _spot()
		var w := 6 + _r.next() * 20
		_ellipse(at.x, at.y, w, w * 0.7, Color(0, 0, 0, 0.2))
		_ellipse(at.x + w * 0.08, at.y + w * 0.16, w * 0.84, w * 0.5, Color(_look.blotches[1], 0.6))


func _draw_grit() -> void:
	for i in 16000:
		draw_rect(Rect2(_spot(), Vector2(1.6, 1.6)), Color(0, 0, 0, 0.13) if i % 3 else Color(1, 1, 1, 0.12))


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
				draw_texture_rect(DOT, Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, color)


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
				draw_polyline([at + Vector2(-9, -6), at + Vector2(4, 1), at + Vector2(12, 9)], Color("f4fbfd", 0.7), 1.4, true)
				draw_line(at + Vector2(4, 1), at + Vector2(10, -8), Color("f4fbfd", 0.7), 1.4, true)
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


## The wall round the land, with its watchtowers.
func _draw_walls() -> void:
	for k in 4:
		draw_set_transform(Vector2.ONE * Y / 2, k * PI / 2)
		var y := -Y / 2 - P * 1.05
		draw_rect(Rect2(-Y / 2 - P, y, Y + P * 2, P), Color("4a4556"))
		draw_rect(Rect2(-Y / 2 - P, y, Y + P * 2, P * 0.3), Color("6a637a"))
		var x := -Y / 2
		while x < Y / 2:
			draw_rect(Rect2(x, y, 4, P), Color("2f2f2b"))
			if int(x / P / 4) % 3 == 0:
				for i in 5:
					draw_rect(Rect2(x + 10 + i * 9, y + P * 0.45, 9, P * 0.35), Color("2f2a38" if i % 2 else "57506a"))
			x += P * 4
		for tower: float in [-Y / 2, -Y / 6, Y / 6]:
			draw_rect(Rect2(tower - P, y - P * 0.7, P * 2, P * 2), Color("2f2f2b"))
			draw_rect(Rect2(tower - P * 0.8, y - P * 0.5, P * 1.6, P * 1.5), Color("6f6880"))
			draw_texture_rect(DOT, Rect2(tower - P * 0.24, y + P * 0.01, P * 0.48, P * 0.48), false, Color("b57bff"))
	draw_set_transform(Vector2.ZERO)
