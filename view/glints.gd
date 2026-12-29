extends Node2D
## The glint on liquids.

const DOT := preload("res://art/ui/dot.png")

var _glints: Array[Vector3] = []     ## x, y and a phase for each tile that glitters.

@onready var world: World = get_parent()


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
	if world.zoom <= 14:
		return
	var time := Game.factory.time
	var color := Color(Data.LOOKS[Game.planet_id].liquid[2])
	for g in _glints:
		if world.visible_tiles.has_point(Vector2i(int(g.x), int(g.y))):
			color.a = 0.16 + 0.3 * maxf(0, sin(time * 1.1 + g.z * 40))
			draw_texture_rect(DOT, Rect2(g.x + 0.2 + sin(time * 0.5 + g.z * 20) * 0.18, g.y + g.z - 0.05, 0.6, 0.1), false, color)
