extends Node2D
## The tribute hub, its searchlight, and the darkness over land you do not own.

const CREAM := Color("e9e3d2")
const DARK := Color("121312")
const MIDDLE := Vector2(58.5, 58.5)
const FRAMES := 96                   ## In every ship sheet, 12 across, for a loop of LOOP seconds.
const FRAME := 108
const LOOP := 11.31

@onready var world: World = World.current


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_land()
	var i := int(Time.get_ticks_msec() / 1000.0 / LOOP * FRAMES) % FRAMES
	@warning_ignore("integer_division")
	Pixels.put(self, Art.ship(Game.planet_id), 56.25, 56.25, Rect2(i % 12 * FRAME, i / 12 * FRAME, FRAME, FRAME))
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
	const PX := 1 / Pixels.TILE
	var size := Vector2(Data.SECTOR, 0.25) if flat else Vector2(0.25, Data.SECTOR)
	draw_rect(Rect2(from - (Vector2(0, 0.125) if flat else Vector2(0.125, 0)), size), DARK)
	for i in Data.SECTOR:
		if flat:
			Pixels.dab(self, from.x + i, from.y - PX, 12, 2, Palette.accent)
		else:
			Pixels.dab(self, from.x - PX, from.y + i, 2, 12, Palette.accent)


func _draw_sign(sector: int) -> void:
	@warning_ignore("integer_division")
	var at := Vector2(sector % Data.SECTORS + 0.5, sector / Data.SECTORS + 0.5) * Data.SECTOR
	var price := Game.land_price()
	var can := Game.credits >= price
	var picked := sector == world.land
	var t := (3 if picked else 2) / Pixels.TILE
	var box := Rect2(at - Vector2(2.25, 1.25), Vector2(4.5, 2.5))
	var color := CREAM if picked else Palette.accent if can else Color("77756a")
	draw_rect(Rect2(box.position - Vector2(0, t), box.size + Vector2(0, 2 * t)), color)
	draw_rect(Rect2(box.position - Vector2(t, 0), box.size + Vector2(2 * t, 0)), color)
	draw_rect(box, DARK)
	Pixels.write(self, Data.short_number(price), at + Vector2(0, -0.15), Palette.accent if can else Color("b3ad9b"))
	Pixels.write(self, "Buy land", at + Vector2(0, 0.88), CREAM)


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
