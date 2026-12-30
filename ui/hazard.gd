extends Control
## The line under the top bar, in the colour of whoever holds the planet.

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.accent)
