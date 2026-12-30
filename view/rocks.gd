extends Node2D
## Loose and tall rock, standing in front of the belts.

func _ready() -> void:
	Game.colony_loaded.connect(queue_redraw)
	Game.ground_changed.connect(queue_redraw)


func _draw() -> void:
	var map := Game.map
	var rocks := Art.rocks(map.planet)
	for i in map.terrain.size():
		var t := map.terrain[i]
		if t == "r" or t == "x":
			var x := i % Data.SIZE
			@warning_ignore("integer_division")
			var y := i / Data.SIZE
			Pixels.put(self, rocks, x - 0.2, y - 0.45, Art.rock_part(t, x, y))
