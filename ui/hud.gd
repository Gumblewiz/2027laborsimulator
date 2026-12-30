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


func _enter_tree() -> void:
	# Before the panels, which take these colours when they fill themselves.
	Game.colony_loaded.connect(_pick_colours)
	_pick_colours()


func _ready() -> void:
	Game.said.connect(func(m: String) -> void:
		_hint = m
		_hint_left = HINT_TIME
		_show_tip())
	Game.announced.connect(notice)
	Game.colony_loaded.connect(apply_switches)
	Game.colony_loaded.connect(dress)
	dress()
	world.tool_changed.connect(_show_tip)
	world.selection_changed.connect(_show_selection)
	_tabs.assign(%Tabs.get_children())
	_add_badge(%MenuSwitch)
	for tab in _tabs:
		_add_badge(tab)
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
	var tall := get_viewport().get_visible_rect().size.y
	world.zoom = 24.0 if _width() < 620 or tall < 500 else 36.0 if _width() < 900 or tall < 760 else 48.0
	world.center.x -= 1.0 if _width() < 620 else 1.5 if _width() < 900 else 2.5
	_show_selection()
	refresh()


## Put on the colours of whoever holds this planet.
func dress() -> void:
	for tab: Button in find_children("*", "Button", true, false):
		if tab.has_node("Badge"):
			tab.get_node("Badge").modulate = Palette.accent
	%Divider.color = Palette.button
	for c: CanvasItem in root.find_children("*", "Control", true, false):
		c.queue_redraw()


func _pick_colours() -> void:
	Palette.dress(preload("res://ui/theme.tres"), Game.planet_id)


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
	%Tip.get_node("Text").text = ""  # Fit the tip to the new width too.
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
	%Rate.text = Data.short_number(Game.income) + " credits/s"
	_favor_tab.text = "Favor " + Data.favor_text(Game.favor)
	var badges := {
		"Upgrades": Data.UPGRADES.keys().any(Game.can_buy_upgrade),
		"Favor": Data.LICENCES.keys().any(Game.can_buy_licence),
		"Planets": range(Data.PLANETS.size()).any(Game.can_chart),
		"Glory": Data.PERKS.keys().any(Game.can_buy_perk),
	}
	for tab in _tabs:
		tab.get_node("Badge").visible = badges.get(String(tab.name), false)
	%MenuSwitch.get_node("Badge").visible = badges.values().has(true) and not _menu_open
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


## A small dot on a tab that has something you can buy.
func _add_badge(tab: Button) -> void:
	var badge := Ui.picture(Art.DOT, 12)
	badge.name = "Badge"
	badge.modulate = Palette.accent
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -10
	badge.offset_right = 3
	badge.offset_top = -3
	badge.offset_bottom = 10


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
	var belt := f.belt_speed * Data.BELT_SLOTS
	match type:
		Data.BELT: return " Carries %s a second." % _rate(belt)
		Data.CROSSING: return " Passes %s a second in all, half of what a belt carries." % _rate(f.belt_speed)
		Data.EXTRACTOR:
			var dig: float = f.dig_speed / Data.MACHINES[type].time
			return " Digs %s a second, so %d fill a belt." % [_rate(dig), ceili(belt / dig - 0.01)]
	if Data.MACHINES[type].time == 0.0:
		return ""
	return " Makes %s a second." % _rate(f.machine_speeds[type] / Data.MACHINES[type].time)


## What to do next, in one line.
func _advice() -> String:
	var tool := world.tool
	var names: Dictionary = Data.TERRAIN_NAMES[Game.planet_id]
	if tool == World.REMOVE:
		return "%s or drag over anything to remove machines for a full refund. Tap %s to clear it for %s credits." % [
			"Tap" if world.touch else "Click", names.r, Data.short_number(Game.builder.clearing_price())]
	if tool != World.NONE:
		var text: String = Data.MACHINES[tool].about + _speed_text(tool)
		if tool == Data.BELT:
			if names.has("w") and Game.licences.has("pont"):
				text += " Over %s: %d credits a tile." % [names.w, Game.builder.pontoon_price()]
			if Game.can_build(Data.LIFT):
				text += " Drag straight across a gap and lifts are placed for you."
			return text + " Drag to lay a line."
		if tool == Data.CROSSING or tool == Data.VOID:
			return text
		return text + (" Tap one again to turn it." if world.touch else " R turns it.")
	var c := Game.colony
	if Game.book.shortfall():
		return "You have used up every shape you can make. " + ("Keep selling shapes until you can afford the council fee."
			if Game.credits < Game.council_price() else "Pay the council fee to afford your next licence.")
	if Game.planet_id == 0 and c.orders_filled == 0:
		if Game.factory.count(Data.EXTRACTOR) < 4:
			return "Place more extractors on the grey circles, then drag a belt from each one to the line."
		return "Every shape that reaches the ship pays. Filling an order also earns favor."
	if Game.map.owned.size() == 1 and not Game.licences.is_empty() and Game.credits >= Game.land_price():
		return "You have saved enough for more land. Pick Move and tap a square marked Buy land."
	if Game.licences.is_empty():
		return "Some overlords want things you cannot make yet. Pick one of their orders to see which licence it needs."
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
		var about: String = Data.MACHINES[m.type].about + _speed_text(m.type)
		if m.clash:
			about = "Jammed: %s. Remove it and place it again to clear it." % ("these two pieces overlap" if m.type == Data.FUSER else "that would make more than four layers")
		_fit_text(text, "%s. %s" % [Data.MACHINES[m.type].name, about], 420)
		row.add_child(Ui.button("Turn", "", world.turn))
		row.add_child(Ui.button("Copy", "", world.copy.bind(m)))
		row.add_child(Ui.button("Remove", "", func() -> void:
			Game.builder.open_stroke()
			Game.builder.remove(m.x, m.y)
			Game.builder.close_stroke()
			world.select(null)))
	else:
		var ores := Game.map.ores_in(world.land)
		_fit_text(text, "Land for sale. " + ("It holds %s." % " and ".join(ores.map(Shapes.ore_name)) if ores else "No ore here, only room to build."), 420)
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
