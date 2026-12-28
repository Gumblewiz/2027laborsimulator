extends Node2D
## Drawn above the gloom: the machine in your hand, the selection, and money floating up.

const OUTLINE := preload("res://art/ui/tile_outline.png")
const DOT := preload("res://art/ui/dot.png")
const STENCIL := preload("res://fonts/SairaStencilOne-Regular.ttf")
const Ship := preload("res://view/ship.gd")
const LIME := Color("e3b02c")
const RED := Color("e0322b")

var _pops: Array[Dictionary] = []    ## time, text, x
var _sparks: Array[Dictionary] = []  ## at, speed, life, color

@onready var world: World = %World


func _ready() -> void:
	Game.sold.connect(_on_sold)
	Game.order_filled.connect(_on_order_filled)
	Game.colony_loaded.connect(func() -> void:
		_pops.clear()
		_sparks.clear())


func _on_sold(credits: float) -> void:
	var now := Game.factory.time
	if _pops.size() < 7 and (_pops.is_empty() or now - _pops[-1].time > 0.22):
		_pops.append({"time": now, "text": "+" + Data.short_number(credits), "x": randf_range(-0.8, 0.8)})


func _on_order_filled() -> void:
	for i in 40:
		_sparks.append({"at": Vector2(58.5, 58.5), "speed": Vector2(randf_range(-7, 7), -randf() * 13), "life": 1.3,
			"color": Color(["ffcf6b", "f2704f", "e3b02c", "ffe9c4"][i % 4])})


func _process(delta: float) -> void:
	for s in _sparks:
		s.life -= delta
		s.speed.y += 21 * delta
		s.at += s.speed * delta
	_sparks.assign(_sparks.filter(func(s: Dictionary) -> bool: return s.life > 0))
	_pops.assign(_pops.filter(func(p: Dictionary) -> bool: return Game.factory.time - p.time < 1))
	queue_redraw()


func _outline(tile: Vector2i, color: Color) -> void:
	const M := 8.0 / 96
	draw_texture_rect(OUTLINE, Rect2(tile.x - M, tile.y - M, 1 + 2 * M, 1 + 2 * M), false, color)


func _draw() -> void:
	if world.tool != World.NONE and world.zoom > 14:
		for y in range(world.visible_tiles.position.y, world.visible_tiles.end.y + 1):
			for x in range(world.visible_tiles.position.x, world.visible_tiles.end.x + 1):
				draw_rect(Rect2(x - 0.035, y - 0.035, 0.07, 0.07), Color("121312", 0.2))
	if world.selected:
		for c in world.selected.cells:
			_outline(c, LIME)
	var at := world.hover
	if world.tool != World.NONE and world.mode != World.Mode.BUILD and PlanetMap.inside(at.x, at.y) and not PlanetMap.is_ship(at.x, at.y):
		_draw_held(at)
	for p in _pops:
		var age: float = Game.factory.time - p.time
		Ship.write(self, STENCIL, p.text, Vector2(58.5 + p.x, 56.9 - age * 1.3), 0.42, Color(LIME, 1 - age), world.zoom, 0.12)
	for s in _sparks:
		draw_rect(Rect2(s.at, Vector2(0.09, 0.09)), s.color)


func _draw_held(at: Vector2i) -> void:
	if world.tool == World.REMOVE:
		var m := Game.factory.at(at.x, at.y)
		for c in m.cells if m else [at] as Array[Vector2i]:
			_outline(c, RED)
		return
	var dir := Game.builder.rotation
	var fits := not Game.builder.why_not(world.tool, at.x, at.y) and Game.credits >= Game.builder.price_at(world.tool, at.x, at.y)
	var box := Rect2(Machine.bounds(world.tool, at.x, at.y, dir))
	if world.tool == Data.BELT:  # The belt picture points right, so turn it.
		draw_set_transform(box.get_center(), dir * PI / 2)
		draw_texture_rect(Art.machine(Data.BELT), Rect2(-0.5, -0.5, 1, 1), false, Color(1, 1, 1, 0.65))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(Art.machine(world.tool, dir), box, false, Color(1, 1, 1, 0.65))
	for c in Machine.cells_for(world.tool, at.x, at.y, dir):
		_outline(c, LIME if fits else RED)
	if world.mode == World.Mode.AIM:
		_draw_loupe(fits)


## Fingers hide what they point at, so show it above them too.
func _draw_loupe(fits: bool) -> void:
	var finger: Vector2 = world.pointers.values()[0] if world.pointers else Vector2.ZERO
	var at := world.to_tiles(Vector2(finger.x, maxf(110, finger.y - 92)))
	var r := 42 / world.zoom
	draw_texture_rect(DOT, Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, LIME if fits else Color("f2704f"))
	r = 38 / world.zoom
	draw_texture_rect(DOT, Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, Color("232422"))
	var tex := Art.machine(world.tool, Game.builder.rotation)
	var size := tex.get_size() * 52 / world.zoom / maxf(tex.get_width(), tex.get_height())
	draw_set_transform(at, Game.builder.rotation * PI / 2 if world.tool == Data.BELT else 0.0)
	draw_texture_rect(tex, Rect2(-size / 2, size), false)
	draw_set_transform(Vector2.ZERO)
