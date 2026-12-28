class_name Art
## Finds the picture for things. Shape pictures are put together here the first time
## they are needed, from the pieces in res://art/shapes.

const CELL := 96
const _KINDS := "CSTFDXOE"
const _COLORS := "urybopgw"

static var _shapes := {}
static var _files := {}              ## Keeps loaded pictures alive: a drawing does not hold on to them.
static var _pieces: Image
static var _seams: Image
static var _dyes: Image


static func _file(path: String) -> Texture2D:
	if not _files.has(path):
		_files[path] = load("res://art/" + path)
	return _files[path]


static func _sheet(name: String) -> Image:
	var img: Image = load("res://art/shapes/%s.png" % name).get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	return img


static func shape(code: String) -> Texture2D:
	if _shapes.has(code):
		return _shapes[code]
	if not _pieces:
		_pieces = _sheet("pieces")
		_seams = _sheet("seams")
		_dyes = _sheet("dyes")
	var img: Image
	if Shapes.is_dye(code):
		img = _dyes.get_region(Rect2i(_COLORS.find(code[1]) * CELL, 0, CELL, CELL))
	else:
		img = Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
		var layers := Shapes.layers(code)
		for i in layers.size():
			_draw_layer(img, layers[i], i)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_shapes[code] = tex
	return tex


static func _draw_layer(img: Image, layer: String, depth: int) -> void:
	const H := CELL / 2
	const CORNERS: Array[Vector2i] = [Vector2i(H, 0), Vector2i(H, H), Vector2i(0, H), Vector2i(0, 0)]
	var q := Shapes.quarters(layer)
	for i in 4:
		if q[i] != "--":
			var from := Vector2i(_COLORS.find(q[i][1]), _KINDS.find(q[i][0]) * 4 + depth) * CELL
			img.blend_rect(_pieces, Rect2i(from + CORNERS[i], Vector2i(H, H)), CORNERS[i])
	# A dark line where two different quarters meet: right, down, left, up.
	for i in 4:
		var a := q[i]
		var b := q[(i + 1) % 4]
		if a != b:
			var kind := (b if a == "--" else a)[0]
			img.blend_rect(_seams, Rect2i(Vector2i(i, _KINDS.find(kind) * 4 + depth) * CELL, Vector2i(CELL, CELL)), Vector2i.ZERO)


static func machine(type: int, dir := 0) -> Texture2D:
	if type == Data.BELT:
		return _file("machines/belt_icon.png")
	if type == Data.CROSSING or type == Data.VOID:
		dir = 0
	return _file("machines/%s_%d.png" % [Data.MACHINES[type].id, dir])


static func planet(id: int) -> Texture2D:
	return _file("planets/%d.png" % id)


static func rock(kind: String, planet_id: int, x: int, y: int) -> Texture2D:
	return _file("terrain/%s_%d_%d.png" % ["loose" if kind == "r" else "tall", planet_id, (x * 7 + y * 13) % 3])


static func portrait(overlord: int) -> Texture2D:
	return _file("portraits/%d.svg" % overlord)


static func pontoon() -> Texture2D:
	return _file("terrain/pontoon.png")
