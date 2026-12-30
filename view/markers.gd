extends Node2D
## Drawn above the gloom: the machine in your hand, the selection, and money floating up.

const RED := Color("e0322b")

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
	if world.tool != World.NONE:
		const PX := 1 / Pixels.TILE
		for y in range(world.visible_tiles.position.y, world.visible_tiles.end.y + 1):
			for x in range(world.visible_tiles.position.x, world.visible_tiles.end.x + 1):
				draw_rect(Rect2(x - PX, y - PX, 2 * PX, 2 * PX), Color("121312", 0.4))
	if world.selected:
		for c in world.selected.cells:
			Pixels.frame(self, c, Palette.accent)
	var at := world.hover
	if world.tool != World.NONE and world.mode != World.Mode.BUILD and PlanetMap.inside(at.x, at.y) and not PlanetMap.is_ship(at.x, at.y):
		_draw_held(at)
	for p in _pops:
		var age: float = Game.factory.time - p.time
		var alpha := 1.0 if age < 0.6 else 0.5
		Pixels.write(self, p.text, Vector2(58.5 + p.x, 56.9 - age * 1.3), Color(Palette.accent, alpha), Color("121312", alpha))
	for s in _sparks:
		Pixels.dab(self, s.at.x, s.at.y, 2, 2, s.color)


func _draw_held(at: Vector2i) -> void:
	if world.tool == World.REMOVE:
		var m := Game.factory.at(at.x, at.y)
		for c in m.cells if m else [at] as Array[Vector2i]:
			Pixels.frame(self, c, RED)
		return
	var dir := Game.builder.rotation
	var fits := not Game.builder.why_not(world.tool, at.x, at.y) and Game.credits >= Game.builder.price_at(world.tool, at.x, at.y)
	var box := Machine.bounds(world.tool, at.x, at.y, dir)
	Pixels.put(self, Art.machines(Game.planet_id), box.position.x, box.position.y, Art.machine_part(world.tool, dir), Color(1, 1, 1, 0.65))
	for c in Machine.cells_for(world.tool, at.x, at.y, dir):
		Pixels.frame(self, c, Palette.accent if fits else RED)
	if world.mode == World.Mode.AIM:
		_draw_loupe(fits)


## Fingers hide what they point at, so show it above them too.
func _draw_loupe(fits: bool) -> void:
	var finger: Vector2 = world.pointers.values()[0] if world.pointers else Vector2.ZERO
	var at := world.to_tiles(Vector2(finger.x, maxf(110, finger.y - 92)))
	draw_circle(at, 42 / world.zoom, Palette.accent if fits else Color("f2704f"))
	draw_circle(at, 38 / world.zoom, Palette.panel)
	var tex := Art.machine_icon(world.tool, Game.builder.rotation)
	var size := Vector2.ONE * 52 / world.zoom
	draw_texture_rect(tex, Rect2(at - size / 2, size), false)
