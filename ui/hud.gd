extends CanvasLayer
## Everything on top of the floor. Lays the panels out and keeps the numbers fresh.

const REFRESH := 0.15
const NOTICE_TIME := 6.0
const HINT_TIME := 2.6

var _since := 0.0
var _notice_left := 0.0
var _hint := ""
var _hint_left := 0.0
var _menu_open := false
var _tabs: Array[Button] = []        ## They move to their own row on narrow windows.

@onready var world: World = World.current
@onready var root: Control = %Root
@onready var _favor_tab: Button = %Tabs/Favor
@onready var drawer: PanelContainer = %Drawer
@onready var orders: PanelContainer = %OrderPanel


func _ready() -> void:
	Game.said.connect(func(m: String) -> void:
		_hint = m
		_hint_left = HINT_TIME
		_show_tip())
	Game.announced.connect(notice)
	Game.colony_loaded.connect(apply_switches)
	world.tool_changed.connect(_show_tip)
	world.selection_changed.connect(_show_selection)
	_tabs.assign(%Tabs.get_children())
	for tab in _tabs:
		var badge := Ui.picture(preload("res://art/ui/dot.png"), 13)
		badge.name = "Badge"
		badge.modulate = Color("e3b02c")
		tab.add_child(badge)
		badge.anchor_left = 1
		badge.anchor_right = 1
		badge.offset_left = -10
		badge.offset_right = 3
		badge.offset_top = -3
		badge.offset_bottom = 10
		tab.pressed.connect(func() -> void: open_tab("" if drawer.tab == tab.name else String(tab.name)))
	drawer.closed.connect(func() -> void: open_tab(""))
	drawer.ui_size_changed.connect(fit)
	%OrdersSwitch.pressed.connect(func() -> void:
		Game.orders_hidden = not Game.orders_hidden
		apply_switches())
	%ToolsSwitch.pressed.connect(func() -> void:
		Game.tools_hidden = not Game.tools_hidden
		if Game.tools_hidden:
			world.set_tool(World.NONE)
		apply_switches())
	%MenuSwitch.pressed.connect(func() -> void:
		_menu_open = not _menu_open
		if not _menu_open:
			open_tab("")
		fit())
	%ZoomIn.pressed.connect(world.zoom_step.bind(1.3))
	%ZoomOut.pressed.connect(world.zoom_step.bind(1 / 1.3))
	%GoHome.pressed.connect(world.go_home)
	%Toast.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			%Toast.hide())
	get_viewport().size_changed.connect(fit)
	fit()
	world.zoom = 25.0 if _width() < 620 else 27.0 if _width() < 900 else 32.0
	world.center.x -= 1.0 if _width() < 620 else 2.0 if _width() < 900 else 3.0
	_show_selection()
	refresh()


func _width() -> float:
	return get_viewport().get_visible_rect().size.x


# --- Layout ------------------------------------------------------------------

## Fit the interface to the window: a little smaller on small ones, times your own setting.
func fit() -> void:
	var window := get_window()
	var density := maxf(1, DisplayServer.screen_get_scale(window.current_screen))
	var area := Vector2(window.size) / density
	var before := window.content_scale_factor
	var wanted := clampf(minf(area.x / 490, area.y / 640), 0.68, 1) * Game.ui_size * density
	if not is_equal_approx(before, wanted):
		window.content_scale_factor = wanted  # Comes back here through size_changed.
		world.zoom *= before / wanted  # The floor keeps its size.
		return
	var narrow := _width() < 1040
	%Brand.visible = not narrow
	%MenuSwitch.visible = narrow
	var home: Container = %NarrowTabs if narrow else %Tabs
	for t in _tabs:
		if t.get_parent() != home:
			t.reparent(home, false)
	%NarrowTabs.visible = narrow and _menu_open
	apply_switches()


func apply_switches() -> void:
	orders.visible = not Game.orders_hidden
	%Toolbar.visible = not Game.tools_hidden
	%OrdersSwitch.set_pressed_no_signal(not Game.orders_hidden)
	%ToolsSwitch.set_pressed_no_signal(not Game.tools_hidden)
	%MenuSwitch.set_pressed_no_signal(_menu_open)
	_show_tip()


func _process(delta: float) -> void:
	_place_panels()
	_since += delta
	if _since > REFRESH:
		_since = 0
		refresh()
	if _notice_left > 0:
		_notice_left -= delta
		if _notice_left <= 0:
			%Toast.hide()
	if _hint_left > 0:
		_hint_left -= delta
		if _hint_left <= 0:
			_show_tip()


func _place_panels() -> void:
	var view := root.size
	var top: float = %TopBar.size.y + 12
	var small := view.x <= 620
	orders.position = Vector2(6 if small else 12, top)
	var toolbar: float = %Toolbar.position.y + %Dock.position.y if %Toolbar.visible else view.y
	orders.scroll.max_height = view.y * 0.5 if small else minf(view.y - 236, toolbar - top - 40)
	orders.size = Vector2(view.x - 12 if small else 318.0, 0)
	var wide := minf(370, view.x - 24)
	drawer.position = Vector2(view.x - wide - 12, top)
	drawer.scroll.max_height = view.y - top - 90 if small else minf(view.y - 280, toolbar - top - 92)
	drawer.size = Vector2(wide, 0)
	%Toast.size = Vector2(wide, 0)
	%Toast.position = Vector2((view.x - wide) / 2 if small else view.x - wide - 12, top)
	%ViewButtons.visible = world.touch and not Game.tools_hidden
	world.toolbar_top = toolbar


# --- Numbers and hints -------------------------------------------------------

func refresh() -> void:
	%Credits.text = Data.short_number(Game.credits)
	%Rate.text = Data.short_number(Game.income) + " gold/s"
	_favor_tab.text = "Favor " + Data.favor_text(Game.favor)
	var badges := {
		"Upgrades": Data.UPGRADES.keys().any(Game.can_buy_upgrade),
		"Favor": Data.LICENCES.keys().any(Game.can_buy_licence),
		"Planets": range(Data.PLANETS.size()).any(Game.can_chart),
		"Glory": Data.PERKS.keys().any(Game.can_buy_perk),
	}
	for tab in _tabs:
		tab.get_node("Badge").visible = badges.get(String(tab.name), false)
	%Toolbar.refresh()
	orders.refresh()
	drawer.refresh()
	var buy: Button = %Selection.get_node_or_null("Row/Buy")
	if buy:
		buy.disabled = Game.credits < Game.land_price()
	_show_tip()


func notice(title: String, text: String) -> void:
	%Toast.get_node("Column/Title").text = title
	%Toast.get_node("Column/Text").text = text
	%Toast.show()
	_notice_left = NOTICE_TIME


func open_tab(tab: String) -> void:
	drawer.open(tab)
	for b in _tabs:
		b.set_pressed_no_signal(b.name == tab)


## Put text in a label that is as wide as the text, but no wider than the limit.
func _fit_text(l: Label, text: String, limit: float) -> void:
	var font := l.get_theme_font("font")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	limit = minf(limit, root.size.x - 60)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width > limit else TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = limit if width > limit else 0.0
	l.text = text


func _show_tip() -> void:
	var text := _hint if _hint_left > 0 else "" if Game.tools_hidden else _advice()
	var l: Label = %Tip.get_node("Text")
	%Tip.visible = text != ""
	if l.text != text:
		_fit_text(l, text, 590)


static func _rate(n: float) -> String:
	return "%.1f" % n if n < 10 and not is_equal_approx(snappedf(n, 0.1), roundf(n)) else str(roundi(n))


func _speed_text(type: int) -> String:
	var f := Game.factory
	if type == Data.BELT:
		return " One goblin for every %s tiles." % _rate(1 / f.crew) if f.crew < 1 else " %s goblins for every 10 tiles." % _rate(f.crew * 10)
	if type == Data.EXTRACTOR:
		return " Digs %s a second." % _rate(f.dig_speed / Data.MACHINES[type].time)
	if Data.MACHINES[type].time == 0.0:
		return ""
	var text := " Up to %d layers for now." % f.max_layers if type == Data.STACKER else ""
	return text + " Makes %s a second." % _rate(f.machine_speeds[type] / Data.MACHINES[type].time)


## How the loop under a path tile is doing.
func _loop_text(m: Machine) -> String:
	var l := m.loop if m.loop else m.loop2
	if not l:
		return "No goblins. This path does not lead back to where it starts, and they will not go where they cannot come back from. Join its ends into a loop."
	var busy := 0
	for t: Array in l.tiles:
		busy += t[0].line(t[1]).filter(func(g: Machine.Goblin) -> bool: return g.code != "").size()
	return "A loop of %d tiles with %d goblins, %d of them carrying something." % [l.tiles.size(), l.walking, busy]


## What to do next, in one line.
func _advice() -> String:
	var tool := world.tool
	var names: Dictionary = Data.TERRAIN_NAMES[Game.planet_id]
	if tool == World.REMOVE:
		return "%s or drag over anything to remove it for a full refund. Tap %s to clear it for %s gold." % [
			"Tap" if world.touch else "Click", names.r, Data.short_number(Game.builder.clearing_price())]
	if tool != World.NONE:
		if tool == Data.BELT:
			var text := "Drag a loop past the benches and the tower, and end it where you began. Goblins only walk paths that bring them back." + _speed_text(tool)
			if names.has("w") and Game.licences.has("pont"):
				text += " Over %s: %d gold a tile." % [names.w, Game.builder.pontoon_price()]
			return text
		var about: String = Data.MACHINES[tool].about + _speed_text(tool)
		if tool == Data.CROSSING or tool == Data.VOID:
			return about
		return about + (" Tap one again to turn it." if world.touch else " R turns it.")
	var c := Game.colony
	if Game.factory.loops.is_empty() and Game.factory.count(Data.BELT) > 0:
		return "None of your paths make a loop, so the goblins are all having a nap. Drag a path that ends where it began."
	if Game.book.shortfall():
		return "You have used up every rune you can make. " + ("Keep selling runes until you can afford the toll troll."
			if Game.credits < Game.council_price() else "Pay the toll troll to afford your next scroll.")
	if Game.planet_id == 0 and c.orders_filled == 0:
		if Game.factory.count(Data.EXTRACTOR) < 3:
			return "Place more rune pits on the grey runes beside the path, with their arrows pointing at it."
		return "Every rune that reaches the tower pays. Filling an order also earns favor."
	if Game.map.owned.size() == 1 and not Game.licences.is_empty() and Game.credits >= Game.land_price():
		return "You have saved enough for more land. Pick Move and tap a square marked Buy plot."
	if Game.licences.is_empty():
		return "Some orders are for things you cannot make yet. Pick one to see which scroll it needs."
	return ""


func _show_selection() -> void:
	Ui.clear(%Selection.get_node("Row"))
	var row: HBoxContainer = %Selection.get_node("Row")
	var m := world.selected
	%Selection.visible = m != null or world.land >= 0
	if not %Selection.visible:
		return
	var text := Ui.label("", "SoftBig")
	text.add_theme_color_override("font_color", Color("e9e3d2"))
	row.add_child(text)
	if m:
		_fit_text(text, "%s. %s" % [Data.MACHINES[m.type].name, _loop_text(m) if m.is_path() else Data.MACHINES[m.type].about + _speed_text(m.type)], 420)
		row.add_child(Ui.button("Turn", "", world.turn))
		row.add_child(Ui.button("Copy", "", world.copy.bind(m)))
		row.add_child(Ui.button("Remove", "", func() -> void:
			Game.builder.open_stroke()
			Game.builder.remove(m.x, m.y)
			Game.builder.close_stroke()
			world.select(null)))
	else:
		var ores := Game.map.ores_in(world.land)
		_fit_text(text, "Plot for sale. " + ("It holds %s." % " and ".join(ores.map(Shapes.ore_name)) if ores else "No runes here, only room to build."), 420)
		var buy := Ui.button("Buy for " + Data.short_number(Game.land_price()), "GoButton", func() -> void:
			if Game.buy_land(world.land):
				world.select_land(-1))
		buy.name = "Buy"
		buy.disabled = Game.credits < Game.land_price()
		row.add_child(buy)


# --- Keyboard ----------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or event.is_command_or_control_pressed():
		return
	if event.keycode == KEY_H:
		var hide_all := not (Game.orders_hidden and Game.tools_hidden)
		Game.orders_hidden = hide_all
		Game.tools_hidden = hide_all
		if hide_all:
			world.set_tool(World.NONE)
			open_tab("")
		apply_switches()
	elif event.keycode == KEY_ESCAPE:
		if drawer.tab:
			open_tab("")
		else:
			world.set_tool(World.NONE)
			world.select(null)
