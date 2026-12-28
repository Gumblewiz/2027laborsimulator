class_name FitScroll
extends ScrollContainer
## A scroll area that is only as tall as what is in it, up to a limit.

var max_height := 400.0


func _process(_delta: float) -> void:
	var content := get_child(0) as Control
	custom_minimum_size.y = minf(content.get_combined_minimum_size().y, max_height)
