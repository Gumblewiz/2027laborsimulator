class_name Pixels
## Helpers for the pixel look. The floor is drawn with 24 pixels to a tile and then enlarged,
## so everything on it should start on a whole pixel.

const TILE := 24.0
const _TEXT_SIZE := 27               ## The size at which this font falls neatly on pixels.

static var _font: FontFile


static func snap(v: float) -> float:
	return roundf(v * TILE) / TILE


static func snapped_at(v: Vector2) -> Vector2:
	return (v * TILE).round() / TILE


## A block of w by h pixels.
static func dab(on: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	on.draw_rect(Rect2(snap(x), snap(y), w / TILE, h / TILE), color)


## A picture, or a part of one, at its own size in pixels.
static func put(on: CanvasItem, tex: Texture2D, x: float, y: float, part := Rect2(), color := Color.WHITE) -> void:
	if not part.has_area():
		part.size = tex.get_size()
	on.draw_texture_rect_region(tex, Rect2(snapped_at(Vector2(x, y)), part.size / TILE), part, color)


## A soft puff of n by n pixels with its corners knocked off.
static func puff(on: CanvasItem, x: float, y: float, n: int, color: Color) -> void:
	var at := snapped_at(Vector2(x, y) - Vector2.ONE * n / 2 / TILE)
	if n < 3:
		on.draw_rect(Rect2(at, Vector2.ONE * n / TILE), color)
		return
	var e := maxi(1, roundi(n * 0.28))
	on.draw_rect(Rect2(at.x + e / TILE, at.y, (n - 2 * e) / TILE, e / TILE), color)
	on.draw_rect(Rect2(at.x, at.y + e / TILE, n / TILE, (n - 2 * e) / TILE), color)
	on.draw_rect(Rect2(at.x + e / TILE, at.y + (n - e) / TILE, (n - 2 * e) / TILE, e / TILE), color)


## A frame two pixels thick around a tile, open at the corners.
static func frame(on: CanvasItem, tile: Vector2i, color: Color) -> void:
	const T := 2 / TILE
	on.draw_rect(Rect2(tile.x + T, tile.y, 1 - 2 * T, T), color)
	on.draw_rect(Rect2(tile.x + T, tile.y + 1 - T, 1 - 2 * T, T), color)
	on.draw_rect(Rect2(tile.x, tile.y + T, T, 1 - 2 * T), color)
	on.draw_rect(Rect2(tile.x + 1 - T, tile.y + T, T, 1 - 2 * T), color)


## Centred lettering. at is the middle of the baseline.
static func write(on: CanvasItem, text: String, at: Vector2, color: Color, edge := Color.TRANSPARENT) -> void:
	if not _font:
		_font = preload("res://fonts/Jersey15.ttf").duplicate()
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.clear_cache()
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _TEXT_SIZE).x
	on.draw_set_transform(snapped_at(at - Vector2(width / 2 / TILE, 0)), 0, Vector2.ONE / TILE)
	if edge.a > 0:
		for d in 4:
			on.draw_string(_font, Vector2(Data.DX[d], Data.DY[d]), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _TEXT_SIZE, edge)
	on.draw_string(_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _TEXT_SIZE, color)
	on.draw_set_transform(Vector2.ZERO)
