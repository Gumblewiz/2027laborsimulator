extends Node2D
## The goblins: those at the benches, those on the paths, and those on the ziplines.
## Drawn row by row from the top, so that whoever stands lower on the screen is in front.

const WALKERS := preload("res://art/goblins/walkers.png")  ## Down: 4 goblins x side, front, back. Across: 4 steps, empty then carrying.
const BRIDGE := preload("res://art/paths/bridge.png")
const GOBLIN := 0.9
const FEET := 0.24                   ## How far below the middle of a path they walk.
const HELD := 0.5                   ## Size of a rune in their hands.
const FORGOTTEN := 6.0               ## Seconds before a bench complains that nobody fetches its runes.

@onready var world: World = get_parent()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var view := world.visible_tiles.grow(3)
	var rows := {}
	var ropes: Array[Machine] = []
	for m in Game.factory.machines:
		if m.lift_to and view.grow(Data.LIFT_RANGE).has_point(Vector2i(m.x, m.y)):
			ropes.append(m)
		if not view.has_point(Vector2i(m.x, m.y)):
			continue
		var row := m.y
		if not m.is_path():
			var box := Rect2(Machine.bounds(m.type, m.x, m.y, m.dir))
			draw_texture_rect(BenchArt.floor_boards(m.type, m.dir), box, false)
			row = int(box.end.y) - 1
		if not rows.has(row):
			rows[row] = [[], []]
		rows[row][1 if m.is_path() else 0].append(m)
	var order := rows.keys()
	order.sort()
	for row: int in order:
		for m: Machine in rows[row][0]:
			_draw_bench(m)
		for m: Machine in rows[row][1]:
			_draw_line(m)
	for m in ropes:
		_draw_rope(m)
	if world.zoom > 14:
		_draw_warnings(view)


# --- Benches -----------------------------------------------------------------

func _draw_bench(m: Machine) -> void:
	if m.type != Data.VOID:
		if m.type == Data.EXTRACTOR:
			BenchArt.rune(self, Game.map.deposits[PlanetMap.at(m.x, m.y)], Vector2(m.x + 0.24, m.y + 0.8), 0.3)
		for i in m.inputs.size():  # What waits to be worked on.
			var p := m.inputs[i]
			for k in m.slots[i].size():
				BenchArt.rune(self, m.slots[i][k], Vector2(p.x + 0.5 - Data.DX[p.dir] * 0.26, p.y + 0.5 - Data.DY[p.dir] * 0.26 - k * 0.12), 0.32)
	var time: float = maxf(0.1, Data.MACHINES[m.type].time)
	BenchArt.draw(self, m, Game.factory.time, m.is_working, m.job if m.is_working else "", clampf(1 - m.countdown / time, 0, 1))
	for r in m.ready:                # What waits to be fetched.
		var p: Machine.Port = r[1]
		BenchArt.rune(self, r[0], Vector2(p.x + 0.5 + Data.DX[p.dir] * 0.3, p.y + 0.5 + Data.DY[p.dir] * 0.3), 0.4 + 0.1 * m.pulse)


# --- Goblins on the move -----------------------------------------------------

func _draw_line(m: Machine) -> void:
	for g in m.queue2:
		_draw_goblin(m, g, g.dir)
	if m.type == Data.CROSSING:
		draw_texture_rect(BRIDGE, Rect2(m.x, m.y, 1, 1), false)
	elif m.type == Data.SPLITTER or m.type == Data.LIFT:
		BenchArt.draw(self, m, 0, false, "", 0)
	for g in m.queue:
		_draw_goblin(m, g, g.dir if m.type == Data.CROSSING else m.dir)


## A goblin comes in from the way it was going, and leaves the way the path goes.
func _draw_goblin(m: Machine, g: Machine.Goblin, out_dir: int) -> void:
	var d := g.dir if g.progress < 0.5 else out_dir
	var k := g.progress - 0.5
	var at := Vector2(m.x + 0.5 + Data.DX[d] * k, m.y + 0.5 + Data.DY[d] * k)
	_goblin(at, d, g, int(g.progress * 8 + g.number) % 4)


func _goblin(at: Vector2, d: int, g: Machine.Goblin, step: int) -> void:
	var look: int = [1, 0, 1, 2][d]
	var from := Rect2((step + (4 if g.code else 0)) * 96, (g.number % 4 * 3 + look) * 96, 96, 96)
	var size := Vector2(-GOBLIN if d == 2 else GOBLIN, GOBLIN)
	draw_texture_rect_region(WALKERS, Rect2(at + Vector2(-GOBLIN / 2, FEET - 0.92 * GOBLIN), size), from)
	if g.code:
		draw_texture_rect(Art.shape(g.code), Rect2(at.x - HELD / 2, at.y + FEET - 0.86 * GOBLIN - HELD / 2 - (0.03 if step % 2 else 0.0), HELD, HELD), false)


func _draw_rope(m: Machine) -> void:
	var from := Vector2(m.x + 0.5, m.y + 0.07)
	var to := Vector2(m.lift_to.x + 0.5, m.lift_to.y + 0.07)
	draw_line(from, to, Color("1b1511"), 0.08)
	draw_line(from, to, Color("d9c9a0"), 0.035)
	for g in m.cable:
		var at := Vector2(m.x + 0.5 + Data.DX[m.dir] * (g.progress + 0.5), m.y + 0.62 + Data.DY[m.dir] * (g.progress + 0.5))
		var size := Vector2(-GOBLIN if m.dir == 2 else GOBLIN, GOBLIN)
		draw_texture_rect_region(WALKERS, Rect2(at + Vector2(-GOBLIN / 2, FEET - 0.92 * GOBLIN), size), Rect2(5 * 96, (g.number % 4 * 3 + [1, 0, 1, 2][m.dir]) * 96, 96, 96))
		if g.code:                   # Both hands are on the rope, so the rune is tied on below.
			BenchArt.rune(self, g.code, at + Vector2(0, 0.2), HELD)


# --- Trouble -----------------------------------------------------------------

func _draw_warnings(view: Rect2i) -> void:
	var bounce := Vector2(0, -0.06 * absf(sin(Time.get_ticks_msec() / 250.0)))
	for m in Game.factory.machines:
		if not view.has_point(Vector2i(m.x, m.y)):
			continue
		if Game.factory.is_loose_end(m) or m.waiting > FORGOTTEN or (m.clash and not m.is_working):
			BenchArt.prop(self, "bang", Vector2(m.x + 0.5, m.y + 0.72) + bounce, 0.7)
