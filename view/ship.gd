extends Node2D
## The tribute hub, its searchlight, and the darkness over land you do not own.

const CREAM := Color("e9e3d2")
const DARK := Color("121312")
const STENCIL := preload("res://fonts/SairaStencilOne-Regular.ttf")
const TEXT := preload("res://fonts/saira_medium.tres")
const MIDDLE := Vector2(58.5, 58.5)
const FRAMES := 96                   ## In every ship sheet, 12 across, for a loop of LOOP seconds.
const LOOP := 11.31

@onready var world: World = World.current


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_land()
	# Each frame fades into the next, so the ship moves smoothly.
	var now := fmod(Time.get_ticks_msec() / 1000.0 / LOOP * FRAMES, FRAMES)
	var box := Rect2(MIDDLE - Vector2(2.25, 2.25), Vector2(4.5, 4.5))
	Art.draw_ship(self, box, int(now))
	Art.draw_ship(self, box, (int(now) + 1) % FRAMES, Color(1, 1, 1, fmod(now, 1)))
	_draw_searchlight()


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
				_draw_fence(at + Vector2(S if d == 0 else 0, S if d == 1 else 0), d % 2 == 1)
	for s in signs:
		_draw_sign(s)
	if world.land >= 0:
		@warning_ignore("integer_division")
		var at := Vector2(world.land % Data.SECTORS, world.land / Data.SECTORS) * S
		draw_rect(Rect2(at + Vector2(0.2, 0.2), Vector2(S - 0.4, S - 0.4)), CREAM, false, 0.2)


func _draw_fence(from: Vector2, flat: bool) -> void:
	var to := from + (Vector2(Data.SECTOR, 0) if flat else Vector2(0, Data.SECTOR))
	draw_line(from, to, Color(0, 0, 0, 0.3), 0.34, true)
	draw_line(from, to, DARK, 0.2, true)
	draw_dashed_line(from, to, Palette.accent, 0.09, 0.5, true, true)


func _draw_sign(sector: int) -> void:
	@warning_ignore("integer_division")
	var at := Vector2(sector % Data.SECTORS + 0.5, sector / Data.SECTORS + 0.5) * Data.SECTOR
	var price := Game.land_price()
	var can := Game.credits >= price
	var picked := sector == world.land
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(DARK, 0.88)
	plate.border_color = CREAM if picked else Palette.accent if can else Color("77756a")
	plate.set_border_width_all(4 if picked else 2)
	plate.set_corner_radius_all(roundi(world.zoom * 0.22))
	draw_set_transform(at, 0, Vector2.ONE / world.zoom)
	draw_style_box(plate, Rect2(Vector2(-2.3, -1.15) * world.zoom, Vector2(4.6, 2.3) * world.zoom))
	draw_set_transform(Vector2.ZERO)
	Art.write(self, STENCIL, Data.short_number(price), at + Vector2(0, 0.05), 1, Palette.accent if can else Color("b3ad9b"), world.zoom)
	Art.write(self, TEXT, "Buy land", at + Vector2(0, 0.82), 0.62, CREAM, world.zoom)


## Two beams, brightest along the middle, that fade out to the sides and with distance.
func _draw_searchlight() -> void:
	const REACH := 10.0
	const HALF := 0.2
	var warm := Color(1, 0.86, 0.62, 0.34)
	var none := Color(warm, 0)
	for turn: float in [0.0, PI]:
		var a := Game.factory.time * 0.35 + turn
		var middle := Vector2.from_angle(a)
		for side: float in [-HALF, HALF]:
			var edge := Vector2.from_angle(a + side)
			draw_polygon([MIDDLE, MIDDLE + middle * 1.5, MIDDLE + edge * 1.5], [warm, warm, none])
			draw_polygon([MIDDLE + middle * 1.5, MIDDLE + middle * REACH, MIDDLE + edge * REACH, MIDDLE + edge * 1.5], [warm, none, none, none])
