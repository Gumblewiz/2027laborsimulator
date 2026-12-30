extends Node2D
## Belts, crossings and the shapes riding on them, plus the glint on liquids.

const ITEM := 0.54                   ## How wide a shape is, in tiles.
const FRAMES := 16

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
	if world.zoom > 14:
		var color := Color(Data.LOOKS[Game.planet_id].liquid[2])
		for g in _glints:
			if view.has_point(Vector2i(int(g.x), int(g.y))):
				color.a = 0.12 + 0.3 * maxf(0, sin(time * 1.1 + g.z * 40))
				draw_texture_rect(Art.DOT, Rect2(g.x + 0.2 + sin(time * 0.5 + g.z * 20) * 0.18, g.y + g.z - 0.04, 0.6, 0.08), false, color)
	var frame := int(time * Game.factory.belt_speed * 2 * FRAMES) % FRAMES
	var shown: Array[Machine] = []
	for m in Game.factory.machines:
		if not Data.is_belt(m.type) or not view.has_point(Vector2i(m.x, m.y)):
			continue
		shown.append(m)
		if m.type == Data.CROSSING:
			Art.draw_machine(self, Data.CROSSING, m.x, m.y, 0)
		else:
			Art.draw_belt(self, m.x, m.y, m.dir, m.bend, 0 if m.jammed else frame)
	for soft: bool in [true, false]:  # Every shadow lies under every shape.
		if soft and world.zoom < 20:
			continue
		for m in shown:
			for item in m.queue:
				_draw_item(m, item, m.dir if m.type == Data.BELT else item.dir, soft)
			for item in m.queue2:
				_draw_item(m, item, item.dir, soft)


## A shape comes in from the way it was going, and leaves the way the belt goes.
func _draw_item(m: Machine, item: Machine.Item, out_dir: int, shadow: bool) -> void:
	var d := item.dir if item.progress < 0.5 else out_dir
	var k := item.progress - 0.5
	var at := Vector2(m.x + 0.5 + Data.DX[d] * k, m.y + 0.5 + Data.DY[d] * k)
	if shadow:
		Art.draw_dot(self, at.x + 0.02, at.y + 0.06, ITEM * 0.47, Color(0, 0, 0, 0.35))
	else:
		draw_texture_rect(Art.shape(item.code), Rect2(at - Vector2(ITEM, ITEM) / 2, Vector2(ITEM, ITEM)), false)
