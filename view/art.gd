class_name Art
## Finds the picture for things. Every planet has its own set of machines, belts and rocks.
## Shape pictures are put together here the first time they are needed, from the pieces in
## res://art/shapes, and then turned into pixel art.

const ON_BELT := 14                  ## Sizes of a shape on the floor, in pixels.
const ON_GROUND := 16
const ON_MACHINE := 10
const _IN_MENU := 24

const _CELL := 96
const _KINDS := "CSTFDX"
const _COLORS := "urybopgw"
const _MACHINE := 72                 ## A cell in a machine sheet: three tiles.
const _ICON := 32
const _ROCK := 34

static var _whole := {}              ## Shapes by code, before they become pixels.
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

## A shape on the floor, this many pixels wide.
static func shape(code: String, pixels: int) -> Texture2D:
	var key := "%s/%d" % [code, pixels]
	if not _shapes.has(key):
		var img := _pixelate(_full_shape(code), pixels)
		img.generate_mipmaps()
		_shapes[key] = ImageTexture.create_from_image(img)
	return _shapes[key]


static func _full_shape(code: String) -> Image:
	if _whole.has(code):
		return _whole[code]
	var img: Image
	if Shapes.is_dye(code):
		img = _sheet("shapes/dyes.png").get_region(Rect2i(_COLORS.find(code[1]) * _CELL, 0, _CELL, _CELL))
	else:
		img = Image.create_empty(_CELL, _CELL, false, Image.FORMAT_RGBA8)
		var layers := Shapes.layers(code)
		for i in layers.size():
			_draw_layer(img, layers[i], i)
	_whole[code] = img
	return img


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


## Shrink a picture without blurring it: every new pixel takes one real colour from
## the block it stands for, and dark outlines win.
static func _pixelate(from: Image, n: int) -> Image:
	var big := from.get_data()
	var small := PackedByteArray()
	small.resize(n * n * 4)
	for y in n:
		@warning_ignore("integer_division")
		var y0 := y * _CELL / n
		@warning_ignore("integer_division")
		var y1 := maxi(y0 + 1, (y + 1) * _CELL / n)
		for x in n:
			@warning_ignore("integer_division")
			var x0 := x * _CELL / n
			@warning_ignore("integer_division")
			var x1 := maxi(x0 + 1, (x + 1) * _CELL / n)
			var solid := 0
			var dark := 0
			var alpha := 0
			var r := 0.0
			var g := 0.0
			var b := 0.0
			for j in range(y0, y1):
				for p in range((j * _CELL + x0) * 4, (j * _CELL + x1) * 4, 4):
					alpha += big[p + 3]
					if big[p + 3] > 127:
						solid += 1
						r += big[p]
						g += big[p + 1]
						b += big[p + 2]
						if big[p] + big[p + 1] + big[p + 2] < 110:
							dark += 1
			var count := (y1 - y0) * (x1 - x0)
			if alpha < 70 * count:
				continue
			r /= maxi(1, solid)
			g /= maxi(1, solid)
			b /= maxi(1, solid)
			var outline := dark > solid * 0.42
			var best := INF
			var pick := -1
			for j in range(y0, y1):
				for p in range((j * _CELL + x0) * 4, (j * _CELL + x1) * 4, 4):
					if big[p + 3] <= (127 if solid else 40):
						continue
					var light := big[p] + big[p + 1] + big[p + 2]
					var off := (float(light) if light < 110 else 1e8) if solid and outline \
							else absf(big[p] - r) + absf(big[p + 1] - g) + absf(big[p + 2] - b)
					if off < best:
						best = off
						pick = p
			if pick < 0:
				continue
			var to := (y * n + x) * 4
			small[to] = big[pick]
			small[to + 1] = big[pick + 1]
			small[to + 2] = big[pick + 2]
			@warning_ignore("integer_division")
			small[to + 3] = 255 if solid > count * 0.35 else mini(150, alpha / count)
	return Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, small)


# --- The floor ---------------------------------------------------------------

## The sheet that holds the machines of a planet, and where to find one on it.
static func machines(planet_id: int) -> Texture2D:
	return _file("machines/%d.png" % planet_id)


static func machine_part(type: int, dir: int) -> Rect2:
	return Rect2(Vector2(dir, type) * _MACHINE, Vector2(Machine.bounds(type, 0, 0, dir).size) * Pixels.TILE)


## Belts: 8 frames across, 4 directions x 3 bends down. The edges are repeated round every tile.
static func belts(planet_id: int) -> Texture2D:
	return _file("machines/belts_%d.png" % planet_id)


static func belt_part(dir: int, bend: int, frame: int) -> Rect2:
	return Rect2(Vector2(frame, dir * 3 + [0, 1, 0, 2][bend]) * 32 + Vector2(4, 4), Vector2(24, 24))


static func rocks(planet_id: int) -> Texture2D:
	return _file("terrain/rocks_%d.png" % planet_id)


static func rock_part(kind: String, x: int, y: int) -> Rect2:
	return Rect2(((3 if kind == "x" else 0) + (x * 7 + y * 13) % 3) * _ROCK, 0, _ROCK, _ROCK)


static func pontoon() -> Texture2D:
	return _file("terrain/pontoon.png")


static func ship(planet_id: int) -> Texture2D:
	return _file("ship/%d.png" % planet_id)


# --- The menus ---------------------------------------------------------------

## Enlarged with hard edges, so that menus can show it at any size.
static func _icon(key: String, make: Callable) -> Texture2D:
	if not _icons.has(key):
		var img: Image = make.call()
		img.resize(img.get_width() * 5, img.get_height() * 5, Image.INTERPOLATE_NEAREST)
		img.generate_mipmaps()
		_icons[key] = ImageTexture.create_from_image(img)
	return _icons[key]


static func _file_icon(path: String) -> Texture2D:
	return _icon(path, func() -> Image: return _sheet(path).duplicate())


static func shape_icon(code: String) -> Texture2D:
	return _icon("shape " + code, func() -> Image: return _pixelate(_full_shape(code), _IN_MENU))


## In the style of the planet you are on.
static func machine_icon(type: int, dir := 0) -> Texture2D:
	var path := "machines/icons_%d.png" % Game.planet_id
	return _icon("%s %d %d" % [path, type, dir], func() -> Image:
		return _sheet(path).get_region(Rect2i(Vector2i(dir, type) * _ICON, Vector2i(_ICON, _ICON))))


static func planet_icon(id: int) -> Texture2D:
	return _file_icon("planets/%d.png" % id)


static func portrait(overlord: int) -> Texture2D:
	return _file_icon("portraits/%d.png" % overlord)


## move, remove, turn, undo or pontoon.
static func tool_icon(id: String) -> Texture2D:
	return _file_icon("icons/%s.png" % id)
