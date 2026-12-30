extends Control
## The broken line under the top bar.

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.dark)
	for i in ceili(size.x / 24):
		draw_rect(Rect2(i * 24, 0, 12, size.y), Palette.accent)
