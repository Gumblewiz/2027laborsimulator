extends Node2D
## What lies on the ground: the ore you can dig, and pontoons under belts that cross water.
## Only redrawn when something is built or removed.

const PONTOON := preload("res://art/terrain/pontoon.png")

var _drawn := []


func _process(_delta: float) -> void:
	var now := [Game.factory, Game.factory.version, Game.licences.size()]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	var map := Game.map
	for i in map.deposits.size():
		var ore := map.deposits[i]
		if ore and not Game.factory.grid[i]:
			var usable := Game.has_ore_licence(ore[1] if Shapes.is_dye(ore) else ore[0])
			@warning_ignore("integer_division")
			draw_texture_rect(Art.shape(ore), Rect2(i % Data.SIZE + 0.12, i / Data.SIZE + 0.12, 0.76, 0.76), false, Color(1, 1, 1, 1.0 if usable else 0.3))
	for m in Game.factory.machines:
		if Data.is_belt(m.type) and map.terrain[PlanetMap.at(m.x, m.y)] == "w":
			draw_texture_rect(PONTOON, Rect2(m.x - 0.08, m.y - 0.08, 1.16, 1.16), false)
