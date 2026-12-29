extends PanelContainer
## The panel on the right. Each tab builds its list once, and leaves behind small
## functions in _live that keep its prices and buttons up to date.

signal closed
signal ui_size_changed

var tab := ""
var _live: Array[Callable] = []
var _armed := false                  ## The dangerous button has been pressed once.

@onready var scroll: FitScroll = %Scroll
@onready var content: VBoxContainer = %Content


func _ready() -> void:
	%Close.pressed.connect(func() -> void: closed.emit())
	Game.licences_changed.connect(rebuild)
	Game.colony_loaded.connect(func() -> void:
		if tab:
			closed.emit())


func open(which: String) -> void:
	tab = which
	_armed = false
	scroll.scroll_vertical = 0
	rebuild()


func rebuild() -> void:
	visible = tab != ""
	_live.clear()
	Ui.clear(content)
	if tab == "":
		return
	%Title.text = {"Coupon": "Turnips", "Planets": "Lands", "Help": "How to play"}.get(tab, tab)
	match tab:
		"Upgrades": _upgrades()
		"Favor": _favor()
		"Planets": _planets()
		"Glory": _glory()
		"Help": _help()
		"Coupon": _coupon()
	refresh()


func refresh() -> void:
	for f in _live:
		f.call()


# --- Pieces ------------------------------------------------------------------

func _add(c: Control) -> Control:
	content.add_child(c)
	return c


func _text(text: String, style := "SoftBig") -> Label:
	return _add(Ui.label(text, style)) as Label


func _buttons(list: Array[Button]) -> void:
	var flow := HFlowContainer.new()
	for b in list:
		flow.add_child(b)
	_add(flow)


## A button that asks once more before it acts.
func _danger(text: String, sure: String, style: String, action: Callable) -> Button:
	var b := Ui.button(text, style, func() -> void:
		if _armed:
			_armed = false
			action.call()
		else:
			_armed = true
			refresh())
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_live.append(func() -> void: b.text = sure if _armed else text)
	return b


## Rows for upgrades and perks, which work the same way.
func _levels(list: Dictionary, keys: Array, levels: Dictionary, price: Callable, can: Callable, buy: Callable) -> void:
	for k: String in keys:
		var title := Ui.label("", "Bold")
		var b := Ui.button("", "GoButton", func() -> void:
			buy.call(k)
			refresh())
		b.custom_minimum_size.x = 92
		_add(Ui.row([Ui.column([title, Ui.label(list[k].about, "Soft")]), b]))
		_live.append(func() -> void:
			title.text = "%s, level %d" % [list[k].name, levels[k]]
			b.text = "Max" if levels[k] >= list[k].max else Data.short_number(price.call(k))
			b.disabled = not can.call(k))


# --- Tabs --------------------------------------------------------------------

func _upgrades() -> void:
	_text("Bought with gold. They work in every land and last until you start a new clan. New benches bring their own upgrades.")
	_levels(Data.UPGRADES, Data.UPGRADES.keys().filter(Game.upgrade_shown), Game.upgrades, Game.upgrade_price, Game.can_buy_upgrade, Game.buy_upgrade)


func _licence_picture(key: String) -> Texture2D:
	if key in ["r", "b", "y", "w"]:
		return Art.shape("*" + key)
	if key.length() == 1:
		return Art.shape(Shapes.whole(key + "u"))
	if key == "pont":
		return Art.pontoon()
	for type in Data.MACHINES.size():
		if Data.MACHINES[type].id == key:
			return Art.machine(type)
	return null


## The lands where a scroll is of use, for the ones that depend on what lies in the ground.
func _found_on(key: String) -> String:
	var found: Array[String] = []
	for p: Dictionary in Data.PLANETS:
		var here := false
		match key:
			"S", "T", "X": here = (p.shapes + p.more).contains(key)
			"D", "O", "E": here = (p.shapes + p.more).contains(Data.EVOLVES_FROM[key])
			"paint": here = p.dyes.contains("r")
			"b", "y": here = p.dyes.contains(key)
			"w": here = p.dyes.length() == 3
		if here:
			found.append(p.name)
	return "Found in %s." % ", ".join(found) if found else ""


func _favor() -> void:
	var total := _text("", "Huge")
	_live.append(func() -> void: total.text = Data.favor_text(Game.favor))
	_text("Earned from orders. Scrolls are yours for good and work in every land that has the runes.")
	for group: Array in [["machine", "Paths and benches"], ["shape", "Runes"], ["colour", "Inks"]]:
		_text(group[1], "Heading")
		for k: String in Data.LICENCES:
			if Data.LICENCES[k].group == group[0]:
				_licence_row(k)
	_text("Trade", "Heading")
	var bribe := Ui.button("10", "GoButton", Game.bribe)
	_add(Ui.row([Ui.column([Ui.label("Flatter the wizard", "Bold"), Ui.label("Turn 10 favor into 1 glory", "Soft")]), bribe]))
	_live.append(func() -> void: bribe.disabled = Game.favor < 10)


func _licence_row(k: String) -> void:
	var info: Dictionary = Data.LICENCES[k]
	var owned := Game.licences.has(k)
	var note := ""
	if owned:
		note = "Yours. "
	elif not Game.licence_unlocked(k):
		note = Game.licence_lock(k) + " "
	note = (note + _found_on(k)).strip_edges()
	var words: Array[Control] = [Ui.label(info.name, "Bold")]
	if note:
		words.append(Ui.label(note, "Soft"))
	var parts: Array[Control] = [Ui.picture(_licence_picture(k), 44), Ui.column(words)]
	if not owned:
		var b := Ui.button(str(info.cost), "GoButton", Game.buy_licence.bind(k))
		_live.append(func() -> void: b.disabled = not Game.can_buy_licence(k))
		parts.append(b)
	var row := Ui.row(parts)
	row.modulate.a = 0.6 if owned else 1.0
	_add(row)


func _planets() -> void:
	_text("Works you leave carry on at %d%% pay. Gold, upgrades and scrolls are shared." % roundi(Game.away_share() * 100))
	for id in Data.PLANETS.size():
		var p: Dictionary = Data.PLANETS[id]
		var ores := HBoxContainer.new()
		ores.add_theme_constant_override("separation", 3)
		for k in p.shapes + p.more:
			ores.add_child(Ui.picture(Art.shape(Shapes.whole(k + "u")), 22))
		for k in p.dyes:
			ores.add_child(Ui.picture(Art.shape("*" + k), 22))
		var state := Ui.label("", "Soft")
		var go := Ui.button("", "GoButton", Game.travel.bind(id))
		_add(Ui.row([Ui.picture(Art.planet(id), 44),
			Ui.column([Ui.label(p.name, "Bold"), Ui.label(p.about + " " + p.rule, "Soft"), ores, state], 2), go]))
		_live.append(func() -> void:
			var here := id == Game.planet_id
			var charted := Game.charted.has(id)
			go.text = "Here" if here else "Travel" if charted else "%d favor" % p.cost
			go.disabled = here or not (charted or Game.can_chart(id))
			state.text = (Game.planet_unlocks(id) + " " + _planet_state(id)).strip_edges())


func _planet_state(id: int) -> String:
	if not Game.charted.has(id):
		var rank: int = Data.PLANETS[id].rank
		if Game.rank() < rank:
			return "Needs %d raises in trust in all. You have %d." % [rank, Game.rank()]
		return "Ready to settle." if Game.has_shape_for(id) else "Needs a scroll for one of its runes."
	if not Game.colonies.has(id):
		return "Settled."
	var c: Colony = Game.colonies[id]
	var text := "All done." if c.orders_filled >= 20 else "Trust %d of 5." % (c.clearance + 1)
	return text if id == Game.planet_id else text + " Earning %s a second." % Data.short_number(Game.away_income(id))


func _glory() -> void:
	var total := _text("", "Huge")
	_live.append(func() -> void: total.text = Data.short_number(Game.glory))
	_text("Glory buys permanent perks. Earn it by finishing all 20 orders in a land, from every order after that, and by starting a new clan.")
	_levels(Data.PERKS, Data.PERKS.keys(), Game.perks, Game.perk_price, Game.can_buy_perk, Game.buy_perk)
	_text("Start a new clan", "Heading")
	var offer := _text("")
	var b := _danger("Start a new clan", "Yes, leave everything", "", Game.new_tour)
	_add(b)
	_live.append(func() -> void:
		var n := Game.glory_for_new_tour()
		b.disabled = n == 0
		offer.text = ("Start over now for %s glory. You lose all works, plots, gold, upgrades and trust. Scrolls, settled lands and perks stay, and the ground is laid out afresh." % Data.short_number(n)
			if n else "Earn %s more gold with this clan to gain glory from starting over." % Data.short_number(Game.GLORY_STEP - Game.tour_credits)))


func _coupon() -> void:
	_text(str(Game.coupons), "Huge")
	var card := PanelContainer.new()
	card.theme_type_variation = "Coupon"
	var words := Ui.column([Ui.label("Turnip", "CouponTitle"), Ui.label(
		("No. %04d. " % Game.coupons if Game.coupons else "") + "One (1) turnip.\nSlightly chewed.", "NoticeText")])
	for l: Label in words.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(words)
	card.modulate.a = 1.0 if Game.coupons else 0.45
	_add(card)
	_text("Turnips do nothing. They cannot be spent, traded or upgraded. The wizard does not even like turnips.")
	var b := _danger("Sacrifice everything for a turnip", "Yes, sacrifice everything", "RedButton", Game.sacrifice)
	b.custom_minimum_size.y = 64
	b.add_theme_font_size_override("font_size", 19)
	_add(b)
	var warning := _text("")
	_live.append(func() -> void: warning.text = ("Last chance. This cannot be undone." if _armed else
		"You lose all works, lands, scrolls, upgrades and perks, and all gold, favor and glory. You keep your turnips."))


# --- Help --------------------------------------------------------------------

const HOW_TO := [
	"You run a rune works for a wizard. Goblins dig runes out of pits, work on them at benches, and carry them to his tower. Every rune that gets there pays gold.",
	"Paths must be loops. A goblin with a rune in hand walks on until it passes a bench that wants the rune, or the tower. Then it scurries on with empty hands, and takes the next thing that a bench has ready. Goblins will not set foot on a path that does not bring them back, so drag every path round to where it began. A path that turns grey is not a loop yet, and a red mark shows where it breaks off.",
	"Paths go past things, not into them. On benches, a pale arrow is where runes go in, a teal arrow is where ink goes in, and a yellow arrow is where the result comes out. A path that touches the tile in front of an arrow is close enough. The same loop can serve several pits and benches and the tower. Put them in order: pits first, then benches, then the tower.",
	"On a loop with benches, a quarter of the goblins leave the pits alone, so that someone always has free hands for the benches. A loop gets one goblin for every two tiles, however long it is, so a long loop carries as much as a short one. If a red mark hops above a bench, nobody comes to fetch from it, or the pieces do not fit. Then add another loop, or buy better boots and bigger crews. If all the goblins on a loop walk round with something nobody wants, let a pet slime sit beside the path.",
	"Filling an order adds a bonus and favor. Three orders are open at once and a delivery counts toward any that match. Some ask for things that are one scroll away. The tower pays less favor for a rune it has already had on order, and stops asking once it would pay none. If you run out of runes to make and cannot afford a scroll, the toll troll sells you the missing favor for gold, at four times the price each time. Every 4 orders in a land raise the wizard's trust, which brings 3 favor and harder orders.",
	"You start with one small plot. Tap a neighbouring plot to see what lies in it and buy it with gold. Each costs far more than the last. Removing things refunds them in full, so tear down and rebuild freely.",
	"Runes are made of four quarters. The cutting bench splits them into left and right, the turning wheel turns them clockwise, and the joining bench puts pieces side by side, so with all three you can build any pattern. The painting scroll goes on sale once you unlock a second land. The third brings the stacking bench, two layers high at first, then three in the fourth land and four in the fifth.",
	"Water takes paths on rafts, ice takes paths but not benches, and loose rock can be cleared with Remove. Lava, chasms and big trees need a way round, or ziplines: one pair to get there, and one pair to get back.",
]
const TOUCH_KEYS := [
	["Tap", "Place the bench you hold. Tap one of the same kind again to turn it"],
	["Press, slide", "Aim a bench, then lift to place it. Lift over a panel to cancel"],
	["Drag", "Lay paths or remove. Hold near an edge and the view follows"],
	["Two fingers", "Move and zoom, whatever you are holding"],
	["Two-finger tap", "Undo"],
	["Move", "Put the tool away: drag to look around, tap a bench to turn, copy or remove it"],
]
const MOUSE_KEYS := [
	["1 to 0", "Pick a bench"], ["E, L, K", "Enchanting circle, zipline, stacking bench"], ["Drag", "Lay paths, or move the view when no tool is held"], ["R", "Turn"],
	["Q", "Copy the bench under the pointer"], ["X, right-drag", "Remove, with a full refund"], ["Ctrl+Z", "Undo"],
	["Wheel, pinch", "Zoom"], ["WASD", "Move the view"], ["H", "Hide or show everything"],
]


func _key_table(keys: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	for k: Array in keys:
		var name_label := Ui.label(k[0], "AccentBold", false)
		name_label.size_flags_horizontal = Control.SIZE_FILL
		name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		grid.add_child(name_label)
		grid.add_child(Ui.label(k[1], "SoftBig"))
	_add(grid)


func _change_size(by: float) -> void:
	Game.ui_size = clampf(snappedf(Game.ui_size + by, 0.1), 0.7, 1.5)
	ui_size_changed.emit()


func _help() -> void:
	for t: String in HOW_TO:
		_text(t)
	_text("Mouse and keyboard", "Heading")
	_key_table(MOUSE_KEYS)
	_text("Touch", "Heading")
	_key_table(TOUCH_KEYS)
	_text("Drag a path straight across another path and a footbridge is made for you. Drag from a pit and it turns to face the path. If you let go right beside where you began, the loop closes itself.")
	_text("Interface size", "Heading")
	_text("It fits itself to the window. Nudge it here if you like.")
	_buttons([Ui.button("Smaller", "", _change_size.bind(-0.1)), Ui.button("Larger", "", _change_size.bind(0.1))])
	_text("Sound", "Heading")
	var mute := Ui.button("", "", func() -> void:
		Game.muted = not Game.muted
		refresh())
	_live.append(func() -> void: mute.text = "Turn sound on" if Game.muted else "Turn sound off")
	_buttons([mute])
	_save_section()
	_text("Runes delivered", "Heading")
	_catalogue()


func _save_section() -> void:
	_text("Save code", "Heading")
	_text("The game saves itself on this computer. Copy the code to keep a spare or move it. Codes from Tribute Factory do not work here, because its belts are not loops.")
	var box := TextEdit.new()
	box.custom_minimum_size.y = 76
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.placeholder_text = "Paste a save code here"
	_add(box)
	_buttons([
		Ui.button("Copy save", "", func() -> void:
			DisplayServer.clipboard_set(Game.save_code())
			Game.say("Save copied.")),
		Ui.button("Load pasted save", "", func() -> void:
			if Game.load_code(box.text):
				Game.save()
				ui_size_changed.emit()
				Game.say("Save loaded.")
			else:
				Game.say("That save code does not work.")),
		_danger("Start over", "Yes, erase everything", "", Game.start_over)])


func _catalogue() -> void:
	var codes := Game.shapes_sold.keys()
	codes.sort_custom(func(a: String, b: String) -> bool: return Shapes.value(a) > Shapes.value(b))
	if codes.is_empty():
		_text("Nothing yet.")
	for c: String in codes.slice(0, 60):
		var price := Ui.label(Data.short_number(Shapes.value(c) * Game.pay_here()) + " each", "CardName", false)
		price.size_flags_horizontal = Control.SIZE_SHRINK_END
		_add(Ui.row([Ui.picture(Art.shape(c), 44),
			Ui.label("%s. %s sent" % [Data.sentence(Shapes.name_of(c)), Data.short_number(Game.shapes_sold[c])], "Soft"), price]))
