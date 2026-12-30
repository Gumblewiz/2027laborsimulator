class_name Art
## Finds the picture for things. Every planet has its own set of machines, belts and rocks.
## Shape pictures are put together here the first time they are needed, from the pieces in
## res://art/shapes.

const TILE := 96.0                   ## Pixels per tile in every picture of the floor.
const PAD := 16.0                    ## Room round each machine and belt, for shadows and smooth edges.
const DOT := preload("res://art/ui/dot.png")

const _CELL := 96
const _KINDS := "CSTFDX"
const _COLORS := "urybopgw"
const _MACHINE := 320                ## A cell in a machine sheet: three tiles and the room round them.
const _ROCK := 134
const _SHIP := 288

static var _shapes := {}
static var _icons := {}
static var _files := {}              ## Keeps loaded pictures alive: a drawing does not hold on to them.
static var _sheets := {}


static func _file(path: String) -> Texture2D:
	if not _files.has(path):
		_files[path] = load("res://art/" + path)
	return _files[path]


static func _sheet(path: String) -> Image:
	if not _sheets.has(path):
		var img: Image = _file(path).get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		_sheets[path] = img
	return _sheets[path]


# --- Shapes ------------------------------------------------------------------

static func shape(code: String) -> Texture2D:
	if _shapes.has(code):
		return _shapes[code]
	var img: Image
	if Shapes.is_dye(code):
		img = _sheet("shapes/dyes.png").get_region(Rect2i(_COLORS.find(code[1]) * _CELL, 0, _CELL, _CELL))
	else:
		img = Image.create_empty(_CELL, _CELL, false, Image.FORMAT_RGBA8)
		var layers := Shapes.layers(code)
		for i in layers.size():
			_draw_layer(img, layers[i], i)
	img.generate_mipmaps()
	_shapes[code] = ImageTexture.create_from_image(img)
	return _shapes[code]


static func _draw_layer(img: Image, layer: String, depth: int) -> void:
	const H := _CELL / 2
	const CORNERS: Array[Vector2i] = [Vector2i(H, 0), Vector2i(H, H), Vector2i(0, H), Vector2i(0, 0)]
	var q := Shapes.quarters(layer)
	for i in 4:
		if q[i] != "--":
			var from := Vector2i(_COLORS.find(q[i][1]), _KINDS.find(q[i][0]) * 4 + depth) * _CELL
			img.blend_rect(_sheet("shapes/pieces.png"), Rect2i(from + CORNERS[i], Vector2i(H, H)), CORNERS[i])
	# A dark line where two different quarters meet: right, down, left, up.
	for i in 4:
		var a := q[i]
		var b := q[(i + 1) % 4]
		if a != b:
			var kind := (b if a == "--" else a)[0]
			img.blend_rect(_sheet("shapes/seams.png"), Rect2i(Vector2i(i, _KINDS.find(kind) * 4 + depth) * _CELL, Vector2i(_CELL, _CELL)), Vector2i.ZERO)


# --- The floor ---------------------------------------------------------------

## Draw a machine with its corner on this tile. swell makes it a little bigger, from its middle.
static func draw_machine(on: CanvasItem, type: int, x: int, y: int, dir: int, swell := 1.0, color := Color.WHITE) -> void:
	var box := Rect2(Machine.bounds(type, x, y, dir)).grow(PAD / TILE)
	var from := Vector2(type % 2 * 4 + dir, floori(type / 2.0)) * _MACHINE
	var size := box.size * swell
	on.draw_texture_rect_region(_file("machines/%d.webp" % Game.planet_id), Rect2(box.get_center() - size / 2, size),
		Rect2(from, box.size * TILE), color)


## Belts: 16 frames across, 4 directions x 3 bends down.
static func draw_belt(on: CanvasItem, x: int, y: int, dir: int, bend: int, frame: int) -> void:
	const CELL := TILE + 2 * PAD
	var from := Vector2(frame, dir * 3 + [0, 1, 0, 2][bend]) * CELL
	on.draw_texture_rect_region(_file("machines/belts_%d.webp" % Game.planet_id), Rect2(x, y, 1.01, 1.01),
		Rect2(from + Vector2(PAD, PAD), Vector2(TILE, TILE)))


static func draw_rock(on: CanvasItem, kind: String, x: int, y: int) -> void:
	var from := ((3 if kind == "x" else 0) + (x * 7 + y * 13) % 3) * _ROCK
	on.draw_texture_rect_region(_file("terrain/rocks_%d.png" % Game.planet_id), Rect2(x - 0.2, y - 0.45, 1.4, 1.4),
		Rect2(from, 0, _ROCK, _ROCK))


static func pontoon() -> Texture2D:
	return _file("terrain/pontoon.png")


## The ship, by its frame. Frames lie 12 across.
static func draw_ship(on: CanvasItem, box: Rect2, frame: int, color := Color.WHITE) -> void:
	on.draw_texture_rect_region(_file("ship/%d.webp" % Game.planet_id), box,
		Rect2(Vector2(frame % 12, floori(frame / 12.0)) * _SHIP, Vector2(_SHIP, _SHIP)), color)


static func draw_dot(on: CanvasItem, x: float, y: float, r: float, color: Color) -> void:
	on.draw_texture_rect(DOT, Rect2(x - r, y - r, r * 2, r * 2), false, color)


## Centred text on the floor, sharp at any zoom. size is in tiles.
static func write(on: CanvasItem, font: Font, text: String, at: Vector2, size: float, color: Color, zoom: float, outline := 0.0) -> void:
	var px := maxi(1, roundi(size * zoom))
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	on.draw_set_transform(at, 0, Vector2.ONE / zoom)
	if outline:
		on.draw_string_outline(font, Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(outline * zoom), Color(Color("121312"), color.a))
	on.draw_string(font, Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	on.draw_set_transform(Vector2.ZERO)


# --- The menus ---------------------------------------------------------------

## In the style of the planet you are on.
static func machine_icon(type: int, dir := 0) -> Texture2D:
	var key := "%d %d %d" % [Game.planet_id, type, dir]
	if not _icons.has(key):
		var part := AtlasTexture.new()
		part.atlas = _file("machines/icons_%d.png" % Game.planet_id)
		part.region = Rect2(dir * _CELL, type * _CELL, _CELL, _CELL)
		_icons[key] = part
	return _icons[key]


static func planet_icon(id: int) -> Texture2D:
	return _file("planets/%d.png" % id)


static func portrait(overlord: int) -> Texture2D:
	return _file("portraits/%d.svg" % overlord)


## move, remove, turn, undo or pontoon.
static func tool_icon(id: String) -> Texture2D:
	return _file("icons/%s.png" % id)
