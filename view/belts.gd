extends Node2D
## Belts, crossings and the shapes riding on them, plus the glint on liquids.

var _glints: Array[Vector3] = []     ## x, y and a phase for each tile that glitters.

@onready var world: World = World.current


func _ready() -> void:
	Game.colony_loaded.connect(_find_glints)
	_find_glints()


func _process(_delta: float) -> void:
	queue_redraw()


func _find_glints() -> void:
	_glints.clear()
	for i in Game.map.terrain.size():
		if Game.map.terrain[i] in ["w", "l"]:
			var x := i % Data.SIZE
			@warning_ignore("integer_division")
			var y := i / Data.SIZE
			var h := (x * 73 + y * 37) % 17 / 17.0
			if h > 0.45:
				_glints.append(Vector3(x, y, h))


func _draw() -> void:
	var view := world.visible_tiles
	var time := Game.factory.time
	var color := Color(Data.LOOKS[Game.planet_id].liquid[2])
	for g in _glints:
		if view.has_point(Vector2i(int(g.x), int(g.y))):
			color.a = 0.16 + 0.3 * maxf(0, sin(time * 1.1 + g.z * 40))
			var x := g.x + 0.2 + sin(time * 0.5 + g.z * 20) * 0.18
			Pixels.dab(self, x, g.y + g.z, 12, 1, color)
			Pixels.dab(self, x + 0.15, g.y + g.z + 0.08, 6, 1, color)
	var belts := Art.belts(Game.planet_id)
	var machines := Art.machines(Game.planet_id)
	var frame := int(time * Game.factory.belt_speed * 16) % 8
	var shown: Array[Machine] = []
	for m in Game.factory.machines:
		if not Data.is_belt(m.type) or not view.has_point(Vector2i(m.x, m.y)):
			continue
		shown.append(m)
		if m.type == Data.CROSSING:
			Pixels.put(self, machines, m.x, m.y, Art.machine_part(Data.CROSSING, 0))
		else:
			Pixels.put(self, belts, m.x, m.y, Art.belt_part(m.dir, m.bend, 0 if m.jammed else frame))
	for m in shown:
		for item in m.queue:
			_draw_item(m, item, m.dir if m.type == Data.BELT else item.dir)
		for item in m.queue2:
			_draw_item(m, item, item.dir)


## A shape comes in from the way it was going, and leaves the way the belt goes.
func _draw_item(m: Machine, item: Machine.Item, out_dir: int) -> void:
	const HALF := Art.ON_BELT / 2.0 / Pixels.TILE
	var d := item.dir if item.progress < 0.5 else out_dir
	var k := item.progress - 0.5
	Pixels.put(self, Art.shape(item.code, Art.ON_BELT), m.x + 0.5 + Data.DX[d] * k - HALF, m.y + 0.5 + Data.DY[d] * k - HALF)
