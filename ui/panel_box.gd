@tool
class_name PanelBox
extends StyleBox
## A rounded box for panels and buttons. The colours are names from palette.gd, so it
## follows whoever holds the planet.

@export var fill := ""
@export_range(0, 1) var strength := 1.0  ## Lower is see-through.
@export var radius := 7
@export var frame := ""              ## A line around it.
@export var frame_width := 1
@export var raised := false          ## Lit from above, with a small shadow.
@export var underline := ""          ## A short bar near the bottom edge.
@export var top_line := ""           ## A thin rule along the top.
@export var shadow := 0              ## How far a soft shadow spreads.


func _draw(on: RID, box: Rect2) -> void:
	var flat := StyleBoxFlat.new()
	flat.set_corner_radius_all(radius)
	flat.draw_center = fill != ""
	if fill:
		flat.bg_color = Palette.of(fill)
		flat.bg_color.a *= strength
	if frame:
		flat.border_color = Palette.of(frame)
		flat.set_border_width_all(frame_width)
	if shadow:
		flat.shadow_color = Color(0, 0, 0, 0.4)
		flat.shadow_size = shadow
		flat.shadow_offset = Vector2(0, shadow / 3.0)
	elif raised:
		flat.shadow_color = Color(0, 0, 0, 0.3 * strength)
		flat.shadow_size = 2
		flat.shadow_offset = Vector2(0, 1.5)
	flat.draw(on, box)
	if raised:  # A bright edge that fades out towards the bottom.
		var shine := StyleBoxFlat.new()
		shine.draw_center = false
		shine.set_corner_radius_all(radius)
		shine.border_width_top = 1
		shine.border_color = Color(1, 1, 1, 0.22 * strength)
		shine.draw(on, box)
	if underline:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Palette.of(underline)
		bar.set_corner_radius_all(2)
		bar.draw(on, Rect2(box.position + Vector2(12, box.size.y - 6), Vector2(box.size.x - 24, 3)))
	if top_line:
		RenderingServer.canvas_item_add_rect(on, Rect2(box.position, Vector2(box.size.x, 1)), Palette.of(top_line))
