extends Node2D
## Machines, their lamps and smoke, and the cables between lifts.

const DOT := preload("res://art/ui/dot.png")
const ITEM := 0.52

@onready var world: World = get_parent()


func _process(_delta: float) -> void:
	queue_redraw()


func _dot(x: float, y: float, r: float, color: Color) -> void:
	draw_texture_rect(DOT, Rect2(x - r, y - r, r * 2, r * 2), false, color)


func _draw() -> void:
	var view := world.visible_tiles.grow(3)
	var shown: Array[Machine] = []
	for m in Game.factory.machines:
		if not Data.is_belt(m.type) and view.has_point(Vector2i(m.x, m.y)):
			shown.append(m)
	for m in shown:
		_draw_machine(m)
	if world.zoom > 20:
		for m in shown:
			if m.is_working and m.type in [Data.EXTRACTOR, Data.MIXER, Data.EVOLVER]:
				_draw_smoke(m)
	for m in Game.factory.machines:
		if m.lift_to and view.grow(Data.LIFT_RANGE).has_point(Vector2i(m.x, m.y)):
			_draw_cable(m)


func _draw_machine(m: Machine) -> void:
	var box := Rect2(Machine.bounds(m.type, m.x, m.y, m.dir))
	var swell := 1 + m.pulse * (0.04 if m.covers_several() else 0.08)
	draw_texture_rect(Art.machine(m.type, m.dir), Rect2(box.get_center() - box.size * swell / 2, box.size * swell), false)
	if m.type == Data.EXTRACTOR:
		draw_texture_rect(Art.shape(Game.map.deposits[PlanetMap.at(m.x, m.y)]), Rect2(m.x + 0.56, m.y + 0.54, 0.36, 0.36), false)
	if Data.MACHINES[m.type].time > 0:  # Green: working. Red: nowhere to put the result, or pieces that do not fit.
		var stuck := (not m.ready.is_empty() and m.pulse <= 0) or (m.clash and not m.is_working)
		var color := Color("ff3b22") if stuck else Color("8fdc6a") if m.is_working else Color("4b4b44")
		if stuck or m.is_working:
			_dot(m.x + 0.19, m.y + 0.2, 0.17, Color(color, 0.27))
		_dot(m.x + 0.19, m.y + 0.2, 0.1, Color("121312"))
		_dot(m.x + 0.19, m.y + 0.2, 0.065, color)


func _draw_smoke(m: Machine) -> void:
	for k in 2:
		var a := fmod(Game.factory.time * 0.45 + (m.x * 7 + m.y * 13) % 10 / 10.0 + k / 2.0, 1)
		_dot(m.x + 0.74 + a * 0.25, m.y + 0.1 - a * 0.75, 0.06 + a * 0.17, Color("1c1b19", 0.3 * (1 - a)))


func _draw_cable(m: Machine) -> void:
	var from := Vector2(m.x + 0.5, m.y + 0.29)
	var to := Vector2(m.lift_to.x + 0.5, m.lift_to.y + 0.29)
	draw_line(from + Vector2(0, 0.4), to + Vector2(0, 0.4), Color(0, 0, 0, 0.47), 0.1)
	for side: float in [-0.13, 0.13]:
		var off := Vector2(Data.DY[m.dir], Data.DX[m.dir]) * side
		draw_line(from + off, to + off, Color("121312"), 0.07)
		draw_line(from + off, to + off, Color("b3ad9b"), 0.025)
	for item in m.cable:
		draw_texture_rect(Art.shape(item.code), Rect2(
			m.x + 0.5 + Data.DX[m.dir] * (item.progress + 0.5) - ITEM / 2,
			m.y + 0.4 + Data.DY[m.dir] * (item.progress + 0.5) - ITEM / 2, ITEM, ITEM), false)
