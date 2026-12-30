@tool
class_name PixelBox
extends StyleBox
## A flat box with hard edges for panels and buttons. The colours are names from palette.gd.

const STEP := 3.0                    ## How thick frames and bevels are.

@export var fill := ""
@export_range(0, 1) var strength := 1.0  ## Lower is see-through.
@export var frame := ""              ## A line around it.
@export var frame_width := STEP
@export var raised := false          ## Light along the top, dark along the bottom.
@export var pressed := false         ## Dark along the top.
@export var underline := ""          ## A line along the bottom.
@export var top_line := ""           ## A thin rule along the top.
@export var notched := false         ## Leave the corners of the frame open.
@export var drop := ""               ## A hard shadow under it.


func _draw(on: RID, box: Rect2) -> void:
	if drop:
		_bar(on, Rect2(box.position + Vector2(0, STEP), box.size), drop)
	if fill:
		_bar(on, box.grow(-frame_width) if notched else box, fill)
	var left := box.position.x
	var top := box.position.y
	var w := box.size.x
	var h := box.size.y
	if frame:
		var gap := frame_width if notched else 0.0
		_bar(on, Rect2(left + gap, top, w - 2 * gap, frame_width), frame)
		_bar(on, Rect2(left + gap, top + h - frame_width, w - 2 * gap, frame_width), frame)
		_bar(on, Rect2(left, top + frame_width, frame_width, h - 2 * frame_width), frame)
		_bar(on, Rect2(left + w - frame_width, top + frame_width, frame_width, h - 2 * frame_width), frame)
	if raised:
		RenderingServer.canvas_item_add_rect(on, Rect2(left, top, w, STEP), Color(1, 1, 1, 0.12 * strength))
		RenderingServer.canvas_item_add_rect(on, Rect2(left, top + h - STEP, w, STEP), Color(0, 0, 0, 0.33 * strength))
	if pressed:
		RenderingServer.canvas_item_add_rect(on, Rect2(left, top, w, STEP), Color(0, 0, 0, 0.4))
	if underline:
		_bar(on, Rect2(left, top + h - STEP, w, STEP), underline)
	if top_line:
		_bar(on, Rect2(left, top, w, 1), top_line)


func _bar(on: RID, box: Rect2, color: String) -> void:
	var c := Palette.of(color)
	c.a *= strength
	RenderingServer.canvas_item_add_rect(on, box, c)
