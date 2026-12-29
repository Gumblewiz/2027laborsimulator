extends Node2D
## The wizard's tower, his gaze, and the darkness over land you do not own.

const PLINTH := preload("res://art/tower/plinth.png")
const TOWER := preload("res://art/tower/tower.png")
const BALCONY := preload("res://art/tower/balcony.png")
const DOT := preload("res://art/ui/dot.png")
const STENCIL := preload("res://fonts/MedievalSharp.ttf")
const TEXT := preload("res://fonts/alegreya_medium.tres")
const LIME := Color("e3b02c")
const CREAM := Color("e9e3d2")
const MIDDLE := Vector2(58.5, 58.5)
const TIP := MIDDLE + Vector2(0.4, -1.78)

var _filled_at := 0.0

@onready var world: World = get_parent()


func _ready() -> void:
	Game.order_filled.connect(func() -> void: _filled_at = Time.get_ticks_msec() / 1000.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_land()
	_draw_tower()
	_draw_gaze()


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
				draw_line(from, to, Color("1b1511"), 0.2)
				draw_line(from, to, Color("8a5f30"), 0.1)
				for i in S + 1:       # Fence posts.
					var post := from.lerp(to, i / float(S))
					draw_rect(Rect2(post - Vector2(0.14, 0.24), Vector2(0.28, 0.42)), Color("1b1511"))
					draw_rect(Rect2(post - Vector2(0.09, 0.19), Vector2(0.18, 0.32)), Color("b98748"))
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
	write(self, TEXT, "Buy plot", at + Vector2(0, 0.82), 0.62, CREAM, world.zoom)


## Centred text on the floor, sharp at any zoom. size is in tiles.
static func write(on: Node2D, font: Font, text: String, at: Vector2, size: float, color: Color, zoom: float, outline := 0.0) -> void:
	var px := maxi(1, roundi(size * zoom))
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	on.draw_set_transform(at, 0, Vector2.ONE / zoom)
	if outline:
		on.draw_string_outline(font, Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(outline * zoom), Color(Color("121312"), color.a))
	on.draw_string(font, Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	on.draw_set_transform(Vector2.ZERO)


# --- Tower -------------------------------------------------------------------

func _draw_tower() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var box := Rect2(MIDDLE - Vector2(1.5, 1.5), Vector2(3, 3))
	draw_texture_rect(PLINTH, box, false)
	_oval(MIDDLE, 1.3, 1.3, Color(0.72, 0.5, 1, 0.1 + 0.05 * sin(now * 1.7)))
	box = box.grow_side(SIDE_TOP, 0.6)
	draw_texture_rect(TOWER, box, false)
	# He paces, and jumps for joy when an order is filled.
	var joy := maxf(0, 1.6 - (now - _filled_at)) if _filled_at else 0.0
	BenchArt.prop(self, "wizard", MIDDLE + Vector2(sin(now * 0.7) * 0.13, 0.62 - absf(sin(now * 9)) * 0.14 * minf(1, joy) + sin(now * 2.4) * 0.012), 0.44)
	draw_texture_rect(BALCONY, box, false)
	_oval(TIP, 0.34, 0.34, Color(0.75, 0.5, 1, 0.25 + 0.12 * sin(now * 3)))
	_oval(TIP, 0.11, 0.11, Color("f0dcff"))


## The wizard's eye sweeps over the works.
func _draw_gaze() -> void:
	const REACH := 10.0
	var warm := Color(0.8, 0.62, 1, 0.16)
	for turn: float in [0.0, PI]:
		var a := Game.factory.time * 0.35 + turn
		var l := Vector2.from_angle(a - 0.17)
		var r := Vector2.from_angle(a + 0.17)
		var none := Color(warm, 0)
		draw_polygon([TIP, TIP + l * 1.5, TIP + r * 1.5], [warm, warm, warm])
		draw_polygon([TIP + l * 1.5, TIP + l * REACH, TIP + r * REACH, TIP + r * 1.5], [warm, none, none, warm])
