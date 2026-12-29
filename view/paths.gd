extends Node2D
## What lies on the ground: the runes you can dig, the paths, and rafts under paths that cross water.
## Only redrawn when something is built or removed.

const RAFT := preload("res://art/terrain/pontoon.png")
const TILES := preload("res://art/paths/tiles.png")        ## One for each mix of sides the path runs on to.
const FEET := preload("res://art/paths/feet.png")
const ARROW := preload("res://art/paths/arrow.png")
const LOST := Color(0.62, 0.62, 0.7)                       ## Tint for paths that do not loop.

var _drawn := []

@onready var world: World = get_parent()


func _process(_delta: float) -> void:
	var laying := world.tool >= 0 and Data.is_path(world.tool)
	var now := [Game.factory, Game.factory.version, Game.licences.size(), laying]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	Game.factory.settle()
	var map := Game.map
	for i in map.deposits.size():
		var ore := map.deposits[i]
		if ore and not Game.factory.grid[i]:
			var usable := Game.has_ore_licence(ore[1] if Shapes.is_dye(ore) else ore[0])
			@warning_ignore("integer_division")
			draw_texture_rect(Art.shape(ore), Rect2(i % Data.SIZE + 0.12, i / Data.SIZE + 0.12, 0.76, 0.76), false, Color(1, 1, 1, 1.0 if usable else 0.3))
	for m in Game.factory.machines:
		if m.is_path():
			_draw_path(m, map.terrain[PlanetMap.at(m.x, m.y)] == "w")


func _draw_path(m: Machine, on_water: bool) -> void:
	if on_water:
		draw_texture_rect(RAFT, Rect2(m.x - 0.08, m.y - 0.08, 1.16, 1.16), false)
	var joins := m.joins
	if m.type == Data.CROSSING:  # The bridge itself is drawn between the goblins below and above.
		joins = 15 if m.joins == 15 and not m.sources.is_empty() else 10
	var tint := Color.WHITE if m.loop or m.loop2 else LOST
	draw_texture_rect_region(TILES, Rect2(m.x, m.y, 1, 1), Rect2(joins * 96, 0, 96, 96), Color(tint, 0.35) if on_water else tint)
	if m.type == Data.CROSSING:
		return
	var strong: bool = _drawn.size() > 3 and _drawn[3]
	draw_set_transform(Vector2(m.x + 0.5, m.y + 0.5), m.dir * PI / 2)
	draw_texture_rect(ARROW if strong else FEET, Rect2(-0.3, -0.3, 0.6, 0.6) if strong else Rect2(-0.5, -0.5, 1, 1), false, tint)
	draw_set_transform(Vector2.ZERO)
