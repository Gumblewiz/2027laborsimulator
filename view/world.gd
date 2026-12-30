class_name World
extends Node2D
## The camera, and everything you do to the floor with a mouse, finger or keyboard.
## The floor itself is drawn in a small canvas, 24 pixels to a tile, that is then enlarged.
## This script moves the camera of that canvas.

signal tool_changed
signal selection_changed

const NONE := -1                     ## No tool held: drag to look around.
const REMOVE := Builder.REMOVE
const MOUSE := -1
const MIN_ZOOM := 8.0
const MAX_ZOOM := 90.0
const KEY_PAN := 14.0                ## Tiles a second.
const NO_TILE := Vector2i(-1, -1)

enum Mode {IDLE, PAN, AIM, BUILD, PINCH}

static var current: World            ## The one in the running scene, for the panels.

var center := Vector2(58.5, 58.5)    ## The tile in the middle of the screen.
var zoom := 48.0                     ## Pixels per tile.
var tool := NONE
var hover := NO_TILE
var selected: Machine = null
var land := -1                       ## The land square picked for buying.
var touch := false
var mode := Mode.IDLE
var pointers := {}                   ## Where each finger, or the mouse, is held.
var visible_tiles := Rect2i()
var enlarged := true                 ## False when zoomed out so far that tiles have fewer than 24 pixels.
var toolbar_top := 10000.0          ## Where the toolbar starts. Set by the Hud.

var _quick_remove := false           ## The right button removes, whatever is held.
var _aimed := NO_TILE
var _moved := 0.0
var _pinch_moved := 0.0
var _pinch_since := 0
var _pinch := {}

@onready var canvas: SubViewport = %Canvas
@onready var floor_layer: Node2D = %Floor
@onready var markers: Node2D = %Markers
@onready var screen: Sprite2D = %Screen


func _enter_tree() -> void:
	current = self


func _ready() -> void:
	touch = OS.has_feature("mobile")
	Game.colony_loaded.connect(_on_colony_loaded)
	_place_camera()


func _on_colony_loaded() -> void:
	center = Vector2(58.5, 58.5)
	select(null)
	set_tool(tool if tool < 0 or Game.can_build(tool) else NONE)


func _process(delta: float) -> void:
	_follow_edge(delta)
	if not get_viewport().gui_get_focus_owner() is TextEdit:
		var push := Vector2(
			_held(KEY_D, KEY_RIGHT) - _held(KEY_A, KEY_LEFT),
			_held(KEY_S, KEY_DOWN) - _held(KEY_W, KEY_UP))
		center += push * KEY_PAN * minf(delta, 0.1)
	if pointers.is_empty() and get_viewport().gui_get_hovered_control():
		hover = NO_TILE
	if selected and Game.factory.at(selected.x, selected.y) != selected:
		select(Game.factory.at(selected.x, selected.y))
	_place_camera()


func _held(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


# --- Camera ------------------------------------------------------------------

func _place_camera() -> void:
	center = center.clamp(Vector2.ZERO, Vector2.ONE * Data.SIZE)
	var view := get_viewport_rect().size
	var density := get_window().content_scale_factor
	enlarged = zoom * density >= Pixels.TILE * 0.99
	var tile := Pixels.TILE if enlarged else zoom * density  # Canvas pixels per tile.
	var corner := (center - view / 2 / zoom) * tile
	var whole := corner.floor() if enlarged else corner
	canvas.size = Vector2i((view / zoom * tile).ceil()) + Vector2i(2, 2)
	canvas.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST if enlarged \
			else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	floor_layer.transform = Transform2D(0, Vector2.ONE * tile, 0, -whole)
	markers.transform = floor_layer.transform
	screen.scale = Vector2.ONE * zoom / tile
	screen.position = (whole - corner) * zoom / tile
	var from := Vector2i(to_tiles(Vector2.ZERO).floor())
	var to := Vector2i(to_tiles(view).floor()) + Vector2i.ONE
	visible_tiles = Rect2i(from, to - from).intersection(Rect2i(0, 0, Data.SIZE, Data.SIZE))


func to_tiles(at: Vector2) -> Vector2:
	return (at - get_viewport_rect().size / 2) / zoom + center


func tile_at(at: Vector2) -> Vector2i:
	return Vector2i(to_tiles(at).floor())


func zoom_to(value: float, around: Vector2) -> void:
	var before := to_tiles(around)
	zoom = clampf(value, MIN_ZOOM, MAX_ZOOM)
	center += before - to_tiles(around)
	_place_camera()


func zoom_step(factor: float) -> void:
	zoom_to(zoom * factor, get_viewport_rect().size / 2)


func go_home() -> void:
	center = Vector2(58.5, 58.5)


# --- Tools and selection -----------------------------------------------------

func set_tool(t: int) -> void:
	tool = t
	land = -1
	if t != NONE:
		selected = null
	Input.set_default_cursor_shape(Input.CURSOR_ARROW if t == NONE else Input.CURSOR_CROSS)
	tool_changed.emit()
	selection_changed.emit()


func toggle_tool(t: int) -> void:
	set_tool(NONE if tool == t else t)


func select(m: Machine) -> void:
	selected = m
	if m:
		land = -1
	selection_changed.emit()


func select_land(sector: int) -> void:
	land = sector
	selected = null
	selection_changed.emit()


func show_land(sector: int) -> void:
	set_tool(NONE)
	select_land(sector)
	@warning_ignore("integer_division")
	center = Vector2(sector % Data.SECTORS + 0.5, sector / Data.SECTORS + 0.5) * Data.SECTOR


## R turns the selected machine, or the one you are about to place.
func turn() -> void:
	if selected:
		var at := Vector2i(selected.x, selected.y)
		Game.builder.turn_machine(selected)
		select(Game.factory.at(at.x, at.y))
	else:
		Game.builder.rotation = (Game.builder.rotation + 1) % 4
		tool_changed.emit()
	Sound.beep(320, 0.05)


func copy(m: Machine) -> void:
	Game.builder.rotation = m.dir
	set_tool(m.type)


## A click with no tool in hand: pick a machine, or land to buy.
func _pick(tile: Vector2i) -> void:
	var inside := PlanetMap.inside(tile.x, tile.y)
	var m := Game.factory.at(tile.x, tile.y)
	var sector := PlanetMap.sector_of(tile.x, tile.y) if inside and not Game.map.is_mine(tile.x, tile.y) else -1
	var buyable := sector >= 0 and Game.map.for_sale(sector)
	selected = m
	land = sector if not m and buyable and land != sector else -1
	selection_changed.emit()
	if sector >= 0 and not buyable:
		Game.say("Too far. Buy the land next to yours first.")
	elif sector < 0 and not m and inside and Game.map.terrain[PlanetMap.at(tile.x, tile.y)]:
		var reason := Game.builder.why_not(Data.BELT, tile.x, tile.y)
		Game.say(reason if reason else Data.sentence(Game.builder.terrain_name(tile.x, tile.y)) + ". Belts can cross it.")


# --- Mouse and touch ---------------------------------------------------------

## New presses only count if no panel took them.
func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: zoom_to(zoom * exp(0.15 * maxf(event.factor, 0.1)), event.position)
			MOUSE_BUTTON_WHEEL_DOWN: zoom_to(zoom * exp(-0.15 * maxf(event.factor, 0.1)), event.position)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
				if pointers.is_empty():
					_set_touch(false)
					_press(MOUSE, event.position, event.button_index)
	elif event is InputEventScreenTouch and event.pressed:
		_set_touch(true)
		_press(event.index, event.position, MOUSE_BUTTON_LEFT)
	elif event is InputEventMagnifyGesture:
		zoom_to(zoom * event.factor, event.position)
	elif event is InputEventPanGesture:
		zoom_to(zoom * exp(-event.delta.y * 0.05), event.position)
	elif event is InputEventMouseMotion and pointers.is_empty():
		hover = tile_at(event.position)
	elif event is InputEventKey and event.pressed:
		_key(event)


## Once something is held, follow it everywhere, over the panels too.
func _input(event: InputEvent) -> void:
	if pointers.is_empty() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion and pointers.has(MOUSE):
		_drag(MOUSE, event.position)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseButton and not event.pressed and pointers.has(MOUSE):
		if event.button_index <= MOUSE_BUTTON_MIDDLE:
			_release(MOUSE, event.position, false)
	elif event is InputEventScreenTouch and not event.pressed:
		_release(event.index, event.position, event.canceled)


func _set_touch(on: bool) -> void:
	if touch != on:
		touch = on
		tool_changed.emit()


func _press(id: int, at: Vector2, button: int) -> void:
	get_viewport().gui_release_focus()
	pointers[id] = at
	if pointers.size() == 1:
		_moved = 0
	elif pointers.size() == 2:  # A second finger: move and zoom instead of building.
		_pinch_since = 0 if mode == Mode.BUILD else Time.get_ticks_msec()
		_pinch_moved = 0
		Game.builder.cancel_stroke()
		_moved = 99
		hover = NO_TILE
		mode = Mode.PINCH
		var p := pointers.values()
		_pinch = {"distance": p[0].distance_to(p[1]), "zoom": zoom, "middle": (p[0] + p[1]) / 2}
		return
	else:
		_pinch_since = 0
		return
	hover = tile_at(at)
	if button == MOUSE_BUTTON_RIGHT:
		_quick_remove = true
		_begin(hover, false)
	elif button == MOUSE_BUTTON_MIDDLE or tool == NONE:
		mode = Mode.PAN
	elif touch:  # Fingers wait, so that a second one can still turn this into a pinch.
		mode = Mode.AIM
		_aimed = hover
	else:
		_begin(hover, false)


func _active_tool() -> int:
	return REMOVE if _quick_remove else tool


func _begin(tile: Vector2i, tapped: bool) -> void:
	mode = Mode.BUILD
	Game.builder.begin(_active_tool(), tile, tapped, _quick_remove)
	tool_changed.emit()


func _drag(id: int, at: Vector2) -> void:
	if not pointers.has(id):
		return
	var step: Vector2 = at - pointers[id]
	hover = tile_at(at)
	_moved += absf(step.x) + absf(step.y)
	_pinch_moved += absf(step.x) + absf(step.y)
	pointers[id] = at
	match mode:
		Mode.PAN:
			center -= step / zoom
			_place_camera()
		Mode.AIM:
			if _moved > 8 and (tool == Data.BELT or tool == REMOVE):
				_begin(_aimed, false)
				Game.builder.drag_to(_active_tool(), hover)
		Mode.BUILD:
			Game.builder.drag_to(_active_tool(), hover)
		Mode.PINCH:
			if pointers.size() == 2:
				var p := pointers.values()
				var middle: Vector2 = (p[0] + p[1]) / 2
				zoom_to(_pinch.zoom * p[0].distance_to(p[1]) / maxf(20, _pinch.distance), middle)
				center -= (middle - _pinch.middle) / zoom
				_pinch.middle = middle
				_place_camera()


func _release(id: int, at: Vector2, canceled: bool) -> void:
	if not pointers.erase(id):
		return
	if canceled:
		Game.builder.cancel_stroke()
	else:
		match mode:
			Mode.AIM:  # Lifting over a panel cancels.
				if not _panel_at(at):
					_begin(tile_at(at), true)
					Game.builder.close_stroke()
			Mode.BUILD:
				Game.builder.close_stroke()
			Mode.PINCH:
				if _pinch_since and Time.get_ticks_msec() - _pinch_since < 280 and _pinch_moved < 24:
					Game.builder.undo()
			Mode.PAN:
				if _moved < (14 if touch else 6) and tool == NONE:
					_pick(tile_at(at))
	_quick_remove = false
	mode = Mode.IDLE
	if touch:
		hover = NO_TILE
	tool_changed.emit()


## Is a panel under this point?
func _panel_at(at: Vector2) -> bool:
	for c: Control in get_tree().get_nodes_in_group("panels"):
		if c.is_visible_in_tree() and c.get_global_rect().has_point(at):
			return true
	return false


## Follow a finger that holds a belt near the edge of the screen.
func _follow_edge(delta: float) -> void:
	if not touch or mode != Mode.BUILD or pointers.size() != 1:
		return
	var at: Vector2 = pointers.values()[0]
	var view := get_viewport_rect().size
	var bottom := minf(view.y, toolbar_top) - 30
	var push := Vector2(
		-1 if at.x < 44 else 1 if at.x > view.x - 44 else 0,
		-1 if at.y < 112 else 1 if at.y > bottom else 0)
	if push == Vector2.ZERO:
		return
	center += push * 9 * minf(delta, 0.1)
	_place_camera()
	hover = tile_at(at)
	Game.builder.drag_to(_active_tool(), hover)


# --- Keyboard ----------------------------------------------------------------

func _key(event: InputEventKey) -> void:
	if event.is_command_or_control_pressed():
		if event.keycode == KEY_Z:
			Game.builder.undo()
		return
	if event.alt_pressed or event.echo and not event.keycode in [KEY_EQUAL, KEY_PLUS, KEY_MINUS]:
		return
	match event.keycode:
		KEY_R: turn()
		KEY_X: toggle_tool(REMOVE)
		KEY_Q:
			var m := Game.factory.at(hover.x, hover.y)
			if m:
				copy(m)
			else:
				set_tool(NONE)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: zoom_step(1.2)
		KEY_MINUS, KEY_KP_SUBTRACT: zoom_step(1 / 1.2)
	for type: int in Data.TOOL_KEYS:
		if event.keycode == OS.find_keycode_from_string(Data.TOOL_KEYS[type]) and Game.can_build(type):
			toggle_tool(type)
	if event.keycode >= KEY_0 and event.keycode <= KEY_9:
		var tools := Data.TOOLBAR.filter(Game.can_build)
		var i := (event.keycode - KEY_0 + 9) % 10
		if i < tools.size():
			toggle_tool(tools[i])
