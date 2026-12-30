extends Node2D
## Loose and tall rock, standing in front of the belts.

func _ready() -> void:
	Game.colony_loaded.connect(queue_redraw)
	Game.ground_changed.connect(queue_redraw)


func _draw() -> void:
	var map := Game.map
	for i in map.terrain.size():
		var t := map.terrain[i]
		if t == "r" or t == "x":
			var x := i % Data.SIZE
			@warning_ignore("integer_division")
			var y := i / Data.SIZE
			Art.draw_rock(self, t, x, y)
