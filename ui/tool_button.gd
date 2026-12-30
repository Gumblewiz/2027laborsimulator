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


enum { TALL, WIDE, BARE }


## Name under the picture, name beside it, or only the picture.
func set_shape(shape: int, width: float) -> void:
	%Column.vertical = shape == TALL
	%Column.add_theme_constant_override("separation", 0 if shape == TALL else 4)
	%Title.visible = shape != BARE
	%Price.visible = shape == TALL
	custom_minimum_size = Vector2(width, 88 if shape == TALL else 48)
	%Picture.custom_minimum_size = Vector2.ONE * (40 if shape == TALL else 26)
	theme_type_variation = "WideToolButton" if shape == WIDE else "ToolButton"
