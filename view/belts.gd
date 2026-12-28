extends Node2D
## Belts, crossings and the shapes riding on them, plus the glint on liquids.

const SHEET := preload("res://art/machines/belts.png")   ## 8 frames across; 4 directions x 3 bends down.
const CROSSING := preload("res://art/machines/cross_0.png")
const DOT := preload("res://art/ui/dot.png")
const ITEM := 0.52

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
	var view := world.visible_tiles
	var time := Game.factory.time
	if world.zoom > 14:
		var color := Color(Data.LOOKS[Game.planet_id].liquid[2])
		for g in _glints:
			if view.has_point(Vector2i(int(g.x), int(g.y))):
				color.a = 0.16 + 0.3 * maxf(0, sin(time * 1.1 + g.z * 40))
				draw_texture_rect(DOT, Rect2(g.x + 0.2 + sin(time * 0.5 + g.z * 20) * 0.18, g.y + g.z - 0.05, 0.6, 0.1), false, color)
	var frame := int(time * Game.factory.belt_speed * 16) % 8
	var shown: Array[Machine] = []
	for m in Game.factory.machines:
		if not Data.is_belt(m.type) or not view.has_point(Vector2i(m.x, m.y)):
			continue
		shown.append(m)
		var tile := Rect2(m.x, m.y, 1.01, 1.01)
		if m.type == Data.CROSSING:
			draw_texture_rect(CROSSING, tile, false)
		else:
			var row: int = m.dir * 3 + [0, 1, 0, 2][m.bend]
			draw_texture_rect_region(SHEET, tile, Rect2((0 if m.jammed else frame) * 128 + 16, row * 128 + 16, 96, 96))
	for m in shown:
		for item in m.queue:
			_draw_item(m, item, m.dir if m.type == Data.BELT else item.dir)
		for item in m.queue2:
			_draw_item(m, item, item.dir)


## A shape comes in from the way it was going, and leaves the way the belt goes.
func _draw_item(m: Machine, item: Machine.Item, out_dir: int) -> void:
	var d := item.dir if item.progress < 0.5 else out_dir
	var k := item.progress - 0.5
	draw_texture_rect(Art.shape(item.code), Rect2(
		m.x + 0.5 + Data.DX[d] * k - ITEM / 2, m.y + 0.5 + Data.DY[d] * k - ITEM / 2, ITEM, ITEM), false)
