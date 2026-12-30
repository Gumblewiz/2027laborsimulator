extends Control
## Ash, snow, embers or spores drifting past, and the tint of the air.

const COUNT := 46

@onready var world: World = World.current


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var look: Dictionary = Data.LOOKS[Game.planet_id]
	draw_rect(Rect2(Vector2.ZERO, size), look.tint)
	var time := Game.factory.time
	var color := Color(look.air[0])
	var speed := size.x / world.get_viewport_rect().size.x
	var grain := 1.0 if world.enlarged else 2.0
	for i in COUNT:
		var x := fmod(i * 0.618, 1)
		var k := 0.4 + fmod(i * 0.271, 1)
		var at := Vector2(
			fposmod(x * size.x + time * look.air[1] * k * speed, size.x),
			fposmod(fmod(i * 0.377, 1) * size.y + (time * look.air[2] * k + sin(time * k + x * 9) * 8) * speed, size.y))
		color.a = 0.16 + 0.3 * (k - 0.4)
		draw_rect(Rect2((at / grain).round() * grain, Vector2.ONE * grain * (2 if k > 0.9 else 1)), color)
