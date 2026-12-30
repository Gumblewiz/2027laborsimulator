extends Node2D
## Machines, their lamps and smoke, and the cables between lifts.

const PX := 1 / Pixels.TILE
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
	var box := Machine.bounds(m.type, m.x, m.y, m.dir)
	var hop := PX if m.pulse > 0.4 else 0.0
	Pixels.put(self, Art.machines(Game.planet_id), box.position.x, box.position.y - hop, Art.machine_part(m.type, m.dir))
	if m.type == Data.EXTRACTOR:
		Pixels.put(self, Art.shape(Game.map.deposits[PlanetMap.at(m.x, m.y)], Art.ON_MACHINE), m.x + 13 * PX, m.y + 13 * PX - hop)
	if Data.MACHINES[m.type].time > 0:  # Green: working. Red: nowhere to put the result, or pieces that do not fit.
		var stuck := m.clash or (not m.ready.is_empty() and m.pulse <= 0)
		var color := Color("ff3b22") if stuck else Color("8fdc6a") if m.is_working else Color("4b4b44")
		Pixels.dab(self, m.x + 2 * PX, m.y + 2 * PX, 5, 5, DARK)
		Pixels.dab(self, m.x + 3 * PX, m.y + 3 * PX, 3, 3, color)
		if stuck or m.is_working:
			Pixels.dab(self, m.x + 3 * PX, m.y + 3 * PX, 1, 1, Color(1, 1, 1, 0.6))


func _draw_smoke(m: Machine) -> void:
	var color := Color(Data.FACTIONS[Game.planet_id].smoke)
	for k in 2:
		var a := fmod(Game.factory.time * 0.45 + (m.x * 7 + m.y * 13) % 10 / 10.0 + k / 2.0, 1)
		color.a = 0.36 if a < 0.4 else 0.24 if a < 0.7 else 0.12
		Pixels.puff(self, m.x + 0.74 + a * 0.25, m.y + 0.1 - a * 0.75, roundi(3 + a * 8), color)


func _draw_cable(m: Machine) -> void:
	const HALF := Art.ON_BELT / 2.0 / Pixels.TILE
	var x := minf(m.x, m.lift_to.x) + 0.5
	var y := minf(m.y, m.lift_to.y) + 0.29
	var length := (m.lift_span + 1) * Pixels.TILE
	var flat := m.dir % 2 == 0
	_strip(x, y + 0.4, 0 if flat else -1, length, 2, flat, Color(0, 0, 0, 0.47))
	for side: int in [-4, 3]:
		_strip(x, y, side - 1, length, 3, flat, DARK)
		_strip(x, y, side, length, 1, flat, Color("b3ad9b"))
	for item in m.cable:
		Pixels.put(self, Art.shape(item.code, Art.ON_BELT),
			m.x + 0.5 + Data.DX[m.dir] * (item.progress + 0.5) - HALF,
			m.y + 0.4 + Data.DY[m.dir] * (item.progress + 0.5) - HALF)


## A line of pixels, moved sideways by some.
func _strip(x: float, y: float, side: int, length: float, width: int, flat: bool, color: Color) -> void:
	if flat:
		Pixels.dab(self, x, y + side * PX, length, width, color)
	else:
		Pixels.dab(self, x + side * PX, y, width, length, color)
