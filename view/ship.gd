extends Node2D
## The mothership, its searchlight, and the darkness over land you do not own.

const DOCK := preload("res://art/ship/dock.png")
const HULL := preload("res://art/ship/hull.png")
const DOT := preload("res://art/ui/dot.png")
const STENCIL := preload("res://fonts/SairaStencilOne-Regular.ttf")
const TEXT := preload("res://fonts/saira_medium.tres")
const LIME := Color("e3b02c")
const CREAM := Color("e9e3d2")
const MIDDLE := Vector2(58.5, 58.5)

@onready var world: World = get_parent()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_land()
	_draw_ship()
	_draw_searchlight()


func _oval(at: Vector2, w: float, h: float, color: Color) -> void:
	draw_texture_rect(DOT, Rect2(at.x - w, at.y - h, w * 2, h * 2), false, color)


# --- Land --------------------------------------------------------------------

func _draw_land() -> void:
	const S := Data.SECTOR
	var map := Game.map
	var view := Rect2(world.visible_tiles)
	var signs: Array[int] = []
	for s in Data.SECTORS * Data.SECTORS:
		@warning_ignore("integer_division")
		var at := Vector2(s % Data.SECTORS, s / Data.SECTORS) * S
		if not map.owned.has(s) and view.intersects(Rect2(at, Vector2(S, S))):
			var buyable := map.for_sale(s)
			draw_rect(Rect2(at, Vector2(S, S)), Color(0.03, 0.03, 0.027, 0.5 if buyable else 0.74))
			if buyable:
				signs.append(s)
	for s: int in map.owned:
		@warning_ignore("integer_division")
		var at := Vector2(s % Data.SECTORS, s / Data.SECTORS) * S
		var next := PlanetMap.neighbours(s)
		for d in 4:
			if next[d] < 0 or not map.owned.has(next[d]):
				var from := at + Vector2(S if d == 0 else 0, S if d == 1 else 0)
				var to := from + (Vector2(S, 0) if d % 2 else Vector2(0, S))
				draw_line(from, to, Color("121312"), 0.22)
				draw_dashed_line(from, to, LIME, 0.13, 0.5)
	for s in signs:
		_draw_sign(s)
	if world.land >= 0:
		@warning_ignore("integer_division")
		var at := Vector2(world.land % Data.SECTORS, world.land / Data.SECTORS) * S
		draw_rect(Rect2(at + Vector2(0.2, 0.2), Vector2(S - 0.4, S - 0.4)), CREAM, false, 0.2)


func _draw_sign(sector: int) -> void:
	@warning_ignore("integer_division")
	var at := Vector2(sector % Data.SECTORS + 0.5, sector / Data.SECTORS + 0.5) * Data.SECTOR
	var price := Game.land_price()
	var can := Game.credits >= price
	var box := Rect2(at - Vector2(2.3, 1.15), Vector2(4.6, 2.3))
	draw_rect(box, Color("121312", 0.82))
	draw_rect(box, CREAM if sector == world.land else LIME if can else Color("77756a"), false, 0.16 if sector == world.land else 0.07)
	write(self, STENCIL, Data.short_number(price), at + Vector2(0, 0.05), 1, LIME if can else Color("b3ad9b"), world.zoom)
	write(self, TEXT, "Buy land", at + Vector2(0, 0.82), 0.62, CREAM, world.zoom)


## Centred text on the floor, sharp at any zoom. size is in tiles.
static func write(on: Node2D, font: Font, text: String, at: Vector2, size: float, color: Color, zoom: float, outline := 0.0) -> void:
	var px := maxi(1, roundi(size * zoom))
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	on.draw_set_transform(at, 0, Vector2.ONE / zoom)
	if outline:
		on.draw_string_outline(font, Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(outline * zoom), Color(Color("121312"), color.a))
	on.draw_string(font, Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	on.draw_set_transform(Vector2.ZERO)


# --- Ship --------------------------------------------------------------------

func _draw_ship() -> void:
	var now := Time.get_ticks_msec()
	var box := Rect2(MIDDLE - Vector2(1.5, 1.5), Vector2(3, 3))
	draw_texture_rect(DOCK, box, false)
	_oval(MIDDLE + Vector2(0, 0.5), 0.95, 0.5, Color(0.784, 0.176, 0.078, 0.32 + 0.1 * sin(now / 600.0)))
	var bob := Vector2(0, sin(now / 900.0) * 0.05 - 0.08)
	draw_texture_rect(HULL, Rect2(box.position + bob, box.size), false)
	@warning_ignore("integer_division")
	var blink := now / 700
	for i in 7:
		if i != 3:
			draw_rect(Rect2(MIDDLE + bob + Vector2((i - 3) * 0.29 - 0.05, 0.13 - absi(i - 3) * 0.035), Vector2(0.1, 0.05)), LIME if (i + blink) % 6 else Color("5b4a1c"))
	_oval(MIDDLE + bob + Vector2(sin(now / 1300.0) * 0.13, -0.2), 0.05, 0.12, Color("ffb08a"))


func _draw_searchlight() -> void:
	const REACH := 10.0
	var warm := Color(1, 0.84, 0.59, 0.26)
	for turn: float in [0.0, PI]:
		var a := Game.factory.time * 0.35 + turn
		var l := Vector2.from_angle(a - 0.17)
		var r := Vector2.from_angle(a + 0.17)
		var none := Color(warm, 0)
		draw_polygon([MIDDLE, MIDDLE + l * 1.5, MIDDLE + r * 1.5], [warm, warm, warm])
		draw_polygon([MIDDLE + l * 1.5, MIDDLE + l * REACH, MIDDLE + r * REACH, MIDDLE + r * 1.5], [warm, none, none, warm])
