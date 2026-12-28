class_name ToolButton
extends Button
## A button in the toolbar: picture, name, price.

@export var title := "":
	set(v):
		title = v
		if is_node_ready():
			%Title.text = v
@export var note := "":
	set(v):
		note = v
		if is_node_ready():
			%Price.text = v
@export var icon_texture: Texture2D:
	set(v):
		icon_texture = v
		if is_node_ready():
			%Picture.texture = v

var tool := World.NONE
var affordable := true


func _ready() -> void:
	%Title.text = title
	%Price.text = note
	%Picture.texture = icon_texture
	%Picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func set_on(on: bool) -> void:
	set_pressed_no_signal(on)
	refresh()


func refresh() -> void:
	%Title.theme_type_variation = "ToolNameOn" if button_pressed else "ToolName"
	%Price.theme_type_variation = "ToolPriceOn" if button_pressed else "ToolPrice" if affordable else "ToolPriceHigh"
	%Picture.modulate = Color(0.2, 0.2, 0.2) if button_pressed and tool == World.NONE else Color.WHITE


## On small screens the four actions shrink to their pictures.
func set_compact(on: bool, width := 76.0) -> void:
	%Title.visible = not on
	%Price.visible = not on
	custom_minimum_size = Vector2(width, 44 if on else 88)
	%Picture.custom_minimum_size = Vector2(28, 28) if on else Vector2(40, 40)
