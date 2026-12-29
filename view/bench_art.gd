class_name BenchArt
## Draws one workbench with the goblins working at it. Used by the floor, and by
## tools/make_icons.gd for the pictures in the menus.
##
## Everything stands upright, whichever way the bench faces, so only the floor boards have four pictures.

const PROPS := preload("res://art/benches/props.png")      ## Cells of 2 x 2 tiles, standing on y = 1.8.
const WORKERS := preload("res://art/goblins/workers.png")
const ARMS := preload("res://art/goblins/arms.png")        ## The shoulder is at 0.5, 0.7.
const DOT := preload("res://art/ui/dot.png")
const NAMES := ["table", "vise", "wheel", "anvil", "cauldron", "pots", "crate", "stool", "sign", "zip", "slime", "runes", "wizard", "bang"]
const SIZE := 0.8                                          ## How big the workers are.

## The rows in the pictures of workers and arms.
enum {MINER, SAWYER, TURNER, PAINTER, BREWER, SMITH, SHAMAN, STACKER}


static func floor_boards(type: int, dir: int) -> Texture2D:
	return Art.file("benches/%s_%d.png" % [Data.MACHINES[type].id, dir])


## Draw a piece of furniture with its feet at a point.
static func prop(on: CanvasItem, name: String, feet: Vector2, size := 1.0, squash := Vector2.ONE, color := Color.WHITE) -> void:
	var s := squash * size
	on.draw_texture_rect_region(PROPS, Rect2(feet - Vector2(1, 1.8) * s, s * 2), Rect2(NAMES.find(name) * 192, 0, 192, 192), color)


static func rune(on: CanvasItem, code: String, at: Vector2, size: float, turned := 0.0, alpha := 1.0) -> void:
	if code == "":
		return
	on.draw_set_transform(at, turned)
	on.draw_texture_rect(Art.shape(code), Rect2(-size / 2, -size / 2, size, size), false, Color(1, 1, 1, alpha))
	on.draw_set_transform(Vector2.ZERO)


static func worker(on: CanvasItem, who: int, feet: Vector2) -> void:
	on.draw_texture_rect_region(WORKERS, Rect2(feet - Vector2(0.5, 0.92) * SIZE, Vector2.ONE * SIZE), Rect2(who * 96, 0, 96, 96))


## An arm with its tool. angle 0 points up, and grows clockwise.
static func arm(on: CanvasItem, who: int, feet: Vector2, angle: float, shift := Vector2.ZERO) -> void:
	on.draw_set_transform(feet + Vector2(0.14, -0.3) * SIZE + shift, angle, Vector2.ONE * SIZE)
	on.draw_texture_rect_region(ARMS, Rect2(-0.5, -0.7, 1, 1.2), Rect2(who * 96, 0, 96, 115))
	on.draw_set_transform(Vector2.ZERO)


static func dot(on: CanvasItem, at: Vector2, w: float, h: float, color: Color) -> void:
	on.draw_texture_rect(DOT, Rect2(at - Vector2(w, h), Vector2(w, h) * 2), false, color)


## A quick blow and a slow lift, from 0 to 1 and back.
static func _blow(time: float) -> float:
	var t := fposmod(time, 1.0)
	return t / 0.75 if t < 0.75 else 1.0 - (t - 0.75) / 0.25


static func _ink_color(code: String, other: Color) -> Color:
	for i in range(1, code.length()):
		if Data.COLORS.has(code[i]) and code[i] != "u":
			return Data.COLORS[code[i]]
	return other


## The people and the furniture. job is what is being made, done runs from 0 to 1.
static func draw(on: CanvasItem, m: Machine, time: float, busy: bool, job: String, done: float) -> void:
	var f := Vector2(Data.DX[m.dir], Data.DY[m.dir])
	var r := Vector2(-f.y, f.x)
	var o := Vector2(m.x + 0.5, m.y + 0.5)
	time += (m.x * 7 + m.y * 13) % 10 / 10.0
	var t := time if busy else 0.0
	var hop := Vector2(0, -0.03 * absf(sin(t * 7)))
	match m.type:
		Data.EXTRACTOR:
			var feet := o + Vector2(-0.08, 0.29)
			var blow := _blow(t * 1.6) if busy else 0.4
			worker(on, MINER, feet + hop)
			arm(on, MINER, feet + hop, lerpf(2.0, -0.1, blow))
			if busy and blow < 0.35:
				for i in 4:
					dot(on, feet + Vector2(0.3 + i * 0.07, -0.02 - fmod(i * 0.37, 0.2) - (0.35 - blow) * 0.4), 0.035, 0.03, Color("d8b98a"))
		Data.CUTTER:
			var at := o + r * 0.5
			worker(on, SAWYER, at + Vector2(-0.05, 0.12))
			prop(on, "table", at + Vector2(0, 0.46), 0.62)
			var gap := done * 0.05 if busy else 0.0
			var halves := Shapes.cut(job) if job else ["", ""] as Array[String]
			rune(on, halves[0], at + Vector2(-gap, 0.1), 0.42)
			rune(on, halves[1], at + Vector2(gap, 0.1), 0.42)
			arm(on, SAWYER, at + Vector2(-0.05, 0.12), 1.15, Vector2(sin(t * 11) * 0.07 - 0.1, 0.02 + done * 0.05))
		Data.ROTATOR:
			var hub := o + f * 0.95 + r * 0.35 + Vector2(0, 0.34)
			var feet := o + f * 0.05 + Vector2(0, 0.32)
			if hub.y < feet.y:
				prop(on, "wheel", hub, 0.7)
				rune(on, job, hub + Vector2(0, -0.34), 0.42, t * 2.5 if busy else 0.0)
			worker(on, TURNER, feet + hop)
			arm(on, TURNER, feet + hop, (hub - feet).angle() + PI / 2 + sin(t * 8) * 0.35)
			if hub.y >= feet.y:
				prop(on, "wheel", hub, 0.7)
				rune(on, job, hub + Vector2(0, -0.34), 0.42, t * 2.5 if busy else 0.0)
		Data.FUSER:
			var at := o + f * 0.2 + Vector2(0, 0.36)
			var spots := [o - r * 0.86 + Vector2(0, 0.34), o + r * 0.86 + Vector2(0, 0.34)]
			spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
			for i in 2:
				var feet: Vector2 = spots[i]
				if i == 1 or f.x == 0:
					if i == (1 if f.x else 0):
						prop(on, "anvil", at, 0.66)
						rune(on, job, at + Vector2(0, -0.44), 0.42)
				worker(on, SMITH, feet)
				var blow := _blow(t * 1.5 + i * 0.5) if busy else 0.75
				arm(on, SMITH, feet, lerpf(1.7, -0.3, blow))
				if busy and blow < 0.2:
					for k in 5:
						var a := k * 1.26 + time
						dot(on, at + Vector2(cos(a) * 0.3, -0.45 + sin(a) * 0.2), 0.03, 0.03, Color("ffd84a"))
		Data.PAINTER:
			var at := o + f
			var pots := o + r + Vector2(0, 0.42)
			if pots.y < at.y:
				prop(on, "pots", pots, 0.8)
			worker(on, PAINTER, at + Vector2(-0.05, 0.12))
			prop(on, "table", at + Vector2(0, 0.46), 0.62)
			rune(on, job, at + Vector2(0, 0.1), 0.42)
			arm(on, PAINTER, at + Vector2(-0.05, 0.12), 2.2 + sin(t * 6) * 0.3, Vector2(-0.12, -0.08))
			if pots.y >= at.y:
				prop(on, "pots", pots, 0.8)
		Data.MIXER:
			var at := o + (f + r) * 0.5
			var stir := sin(t * 3.2)
			prop(on, "stool", at + Vector2(0, 0.1), 0.8)
			worker(on, BREWER, at + Vector2(-0.05, -0.12))
			prop(on, "cauldron", at + Vector2(0, 0.78), 0.9)
			var brew := _ink_color(job, Color("5f7a55"))
			dot(on, at + Vector2(0, 0.17), 0.47, 0.135, brew.darkened(0.25))
			dot(on, at + Vector2(0, 0.18), 0.38, 0.1, brew)
			for i in 4 if busy else 0:
				var a := fmod(time * 0.9 + i * 0.27, 1.0)
				dot(on, at + Vector2(-0.3 + i * 0.2, 0.16 - a * 0.35), 0.06 * (1 - a), 0.06 * (1 - a), brew.lightened(0.35))
			arm(on, BREWER, at + Vector2(-0.05 + stir * 0.12, -0.16), 0.15 + stir * 0.3)
		Data.EVOLVER:
			var at := o + f + r * 0.5
			var glow := 0.65 + 0.35 * sin(time * 4) if busy else 0.4
			prop(on, "runes", at + Vector2(0, 0.6), 0.75, Vector2.ONE, Color(1, 1, 1, glow))
			var feet := o - f * 0.02 + Vector2(0, 0.34)
			rune(on, job, at + Vector2(0, -0.1 - absf(sin(t * 2)) * 0.1), 0.46, sin(t * 3) * 0.2)
			for i in 6 if busy else 0:
				var a := time * 2 + i * TAU / 6
				dot(on, at + Vector2(cos(a) * 0.42, sin(a) * 0.3 - 0.05), 0.035, 0.035, Color("d3ffb0"))
			worker(on, SHAMAN, feet + hop * 2)
			arm(on, SHAMAN, feet + hop * 2, 0.35 + sin(t * 4) * 0.25)
		Data.STACKER:
			var at := o + f
			var layers := Shapes.layers(job) if job else PackedStringArray()
			var lift := (1 - minf(1, done * 1.3)) * 0.42 if busy else 0.0
			prop(on, "stool", at + Vector2(0, 0.16), 0.8)
			worker(on, STACKER, at + Vector2(0, -0.1))
			prop(on, "table", at + Vector2(0, 0.46), 0.62)
			if layers.size() > 1:
				rune(on, ":".join(layers.slice(0, -1)), at + Vector2(0, 0.1), 0.46)
				if lift < 0.03:
					rune(on, job, at + Vector2(0, 0.1), 0.46)
				else:
					rune(on, layers[-1], at + Vector2(0, 0.06 - lift), 0.36)
			arm(on, STACKER, at + Vector2(0, -0.1), 2.4 - lift * 4)
			worker(on, TURNER, o - r + Vector2(0, 0.34) + hop)
			arm(on, TURNER, o - r + Vector2(0, 0.34) + hop, 2.6)
		Data.VOID:
			var squash := sin(time * 2.2) * 0.04 + m.pulse * 0.25 * sin(m.pulse * 12)
			prop(on, "slime", o + Vector2(0, 0.38), 0.85, Vector2(1 + squash, 1 - squash))
		Data.SPLITTER:
			prop(on, "sign", o + Vector2(-0.3, -0.08), 0.6)
		Data.LIFT:
			prop(on, "zip", o + Vector2(0, 0.4), 0.8)
