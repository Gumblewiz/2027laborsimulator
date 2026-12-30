extends Node2D
## Drawn above the gloom: the machine in your hand, the selection, and money floating up.

const RED := Color("e0322b")
const OUTLINE := preload("res://art/ui/tile_outline.png")
const STENCIL := preload("res://fonts/SairaStencilOne-Regular.ttf")

var _pops: Array[Dictionary] = []    ## time, text, x
var _sparks: Array[Dictionary] = []  ## at, speed, life, color

@onready var world: World = World.current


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


func _draw() -> void:
	if world.tool != World.NONE and world.zoom > 14:
		for y in range(world.visible_tiles.position.y, world.visible_tiles.end.y + 1):
			for x in range(world.visible_tiles.position.x, world.visible_tiles.end.x + 1):
				Art.draw_dot(self, x, y, 0.045, Color("121312", 0.35))
	if world.selected:
		for c in world.selected.cells:
			_outline(c, Palette.accent)
	var at := world.hover
	if world.tool != World.NONE and world.mode != World.Mode.BUILD and PlanetMap.inside(at.x, at.y) and not PlanetMap.is_ship(at.x, at.y):
		_draw_held(at)
	for p in _pops:
		var age: float = Game.factory.time - p.time
		Art.write(self, STENCIL, p.text, Vector2(58.5 + p.x, 56.9 - age * 1.3), 0.46, Color(Palette.accent, minf(1, 2 - 2 * age)), world.zoom, 0.1)
	for s in _sparks:
		Art.draw_dot(self, s.at.x, s.at.y, 0.06, Color(s.color, minf(1, s.life * 2)))


func _outline(tile: Vector2i, color: Color) -> void:
	draw_texture_rect(OUTLINE, Rect2(tile, Vector2.ONE), false, color)


func _draw_held(at: Vector2i) -> void:
	if world.tool == World.REMOVE:
		var m := Game.factory.at(at.x, at.y)
		for c in m.cells if m else [at] as Array[Vector2i]:
			_outline(c, RED)
		return
	var dir := Game.builder.rotation
	var fits := not Game.builder.why_not(world.tool, at.x, at.y) and Game.credits >= Game.builder.price_at(world.tool, at.x, at.y)
	Art.draw_machine(self, world.tool, at.x, at.y, dir, 1, Color(1, 1, 1, 0.7))
	for c in Machine.cells_for(world.tool, at.x, at.y, dir):
		_outline(c, Palette.accent if fits else RED)
	if world.mode == World.Mode.AIM:
		_draw_loupe(fits)


## Fingers hide what they point at, so show it above them too.
func _draw_loupe(fits: bool) -> void:
	var finger: Vector2 = world.pointers.values()[0] if world.pointers else Vector2.ZERO
	var at := world.to_tiles(Vector2(finger.x, maxf(110, finger.y - 92)))
	Art.draw_dot(self, at.x, at.y, 42 / world.zoom, Palette.accent if fits else Color("f2704f"))
	Art.draw_dot(self, at.x, at.y, 39 / world.zoom, Palette.panel)
	var tex := Art.machine_icon(world.tool, Game.builder.rotation)
	var size := Vector2.ONE * 52 / world.zoom
	draw_texture_rect(tex, Rect2(at - size / 2, size), false)
