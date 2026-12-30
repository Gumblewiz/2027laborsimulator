extends Node2D
## Machines, their lamps and smoke, and the cables between lifts.

const ITEM := 0.54
const DARK := Color("121312")

@onready var world: World = World.current


func _process(_delta: float) -> void:
	queue_redraw()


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
	Art.draw_machine(self, m.type, m.x, m.y, m.dir, 1 + m.pulse * (0.03 if m.covers_several() else 0.06))
	if m.type == Data.EXTRACTOR:
		draw_texture_rect(Art.shape(Game.map.deposits[PlanetMap.at(m.x, m.y)]), Rect2(m.x + 0.55, m.y + 0.53, 0.38, 0.38), false)
	if Data.MACHINES[m.type].time > 0:  # Green: working. Red: nowhere to put the result, or pieces that do not fit.
		var stuck := m.clash or (not m.ready.is_empty() and m.pulse <= 0)
		var color := Color("ff3b22") if stuck else Color("8fdc6a") if m.is_working else Color("4b4b44")
		var inset := 0.25 if Data.FACTIONS[Game.planet_id].style == "bloom" else 0.185  # Those are rounder.
		var at := Vector2(m.x + inset, m.y + inset)
		if stuck or m.is_working:
			Art.draw_dot(self, at.x, at.y, 0.19, Color(color, 0.16))
			Art.draw_dot(self, at.x, at.y, 0.14, Color(color, 0.22))
		Art.draw_dot(self, at.x, at.y, 0.095, DARK)
		Art.draw_dot(self, at.x, at.y, 0.065, color)
		if stuck or m.is_working:
			Art.draw_dot(self, at.x - 0.018, at.y - 0.02, 0.022, Color(1, 1, 1, 0.75))


func _draw_smoke(m: Machine) -> void:
	var color := Color(Data.FACTIONS[Game.planet_id].smoke)
	for k in 3:
		var a := fmod(Game.factory.time * 0.45 + (m.x * 7 + m.y * 13) % 10 / 10.0 + k / 3.0, 1)
		color.a = 0.3 * (1 - a) * minf(1, a * 6)
		Art.draw_dot(self, m.x + 0.74 + a * 0.25, m.y + 0.1 - a * 0.8, 0.05 + a * 0.18, color)


func _draw_cable(m: Machine) -> void:
	var from := Vector2(m.x + 0.5, m.y + 0.29)
	var to := Vector2(m.lift_to.x + 0.5, m.lift_to.y + 0.29)
	draw_line(from + Vector2(0, 0.4), to + Vector2(0, 0.4), Color(0, 0, 0, 0.35), 0.1, true)
	for side: float in [-0.13, 0.13]:
		var off := Vector2(Data.DY[m.dir], Data.DX[m.dir]) * side
		draw_line(from + off, to + off, DARK, 0.07, true)
		draw_line(from + off, to + off, Color("b3ad9b"), 0.025, true)
	for item in m.cable:
		draw_texture_rect(Art.shape(item.code), Rect2(
			m.x + 0.5 + Data.DX[m.dir] * (item.progress + 0.5) - ITEM / 2,
			m.y + 0.4 + Data.DY[m.dir] * (item.progress + 0.5) - ITEM / 2, ITEM, ITEM), false)
