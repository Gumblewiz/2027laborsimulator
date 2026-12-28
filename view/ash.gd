extends Control
## Ash, snow, embers or spores drifting past, and the tint of the air.

const COUNT := 46


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var look: Dictionary = Data.LOOKS[Game.planet_id]
	draw_rect(Rect2(Vector2.ZERO, size), look.tint)
	var time := Game.factory.time
	var color := Color(look.air[0])
	for i in COUNT:
		var x := fmod(i * 0.618, 1)
		var k := 0.4 + fmod(i * 0.271, 1)
		var at := Vector2(
			fposmod(x * size.x + time * look.air[1] * k, size.x),
			fposmod(fmod(i * 0.377, 1) * size.y + time * look.air[2] * k + sin(time * k + x * 9) * 8, size.y))
		color.a = 0.16 + 0.3 * (k - 0.4)
		draw_rect(Rect2(at, Vector2.ONE * (look.air[3] + k * 1.6)), color)
