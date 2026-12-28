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
	%Title.text = {"Coupon": "Coupons", "Help": "How to play"}.get(tab, tab)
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
	_text("Bought with credits. They work on every planet and last until you start a new tour. New machines bring their own upgrades.")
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


## The planets where a licence is of use, for the ones that depend on ore.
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
	return "Found on %s." % ", ".join(found) if found else ""


func _favor() -> void:
	var total := _text("", "Huge")
	_live.append(func() -> void: total.text = Data.favor_text(Game.favor))
	_text("Earned from orders. Licences are permanent and work on every planet that has the ore.")
	for group: Array in [["machine", "Machines"], ["shape", "Shapes"], ["colour", "Colours"]]:
		_text(group[1], "Heading")
		for k: String in Data.LICENCES:
			if Data.LICENCES[k].group == group[0]:
				_licence_row(k)
	_text("Trade", "Heading")
	var bribe := Ui.button("10", "GoButton", Game.bribe)
	_add(Ui.row([Ui.column([Ui.label("Bribe the council", "Bold"), Ui.label("Turn 10 favor into 1 glory", "Soft")]), bribe]))
	_live.append(func() -> void: bribe.disabled = Game.favor < 10)


func _licence_row(k: String) -> void:
	var info: Dictionary = Data.LICENCES[k]
	var owned := Game.licences.has(k)
	var note := ""
	if owned:
		note = "Licensed. "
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
	_text("Colonies you leave keep working at %d%% pay. Credits, upgrades and licences are shared." % roundi(Game.away_share() * 100))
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
			return "Needs %d clearance raises in all. You have %d." % [rank, Game.rank()]
		return "Ready to chart." if Game.has_shape_for(id) else "Needs a licence for one of its shapes."
	if not Game.colonies.has(id):
		return "Charted."
	var c: Colony = Game.colonies[id]
	var text := "Fully compliant." if c.orders_filled >= 20 else "Clearance %d of 5." % (c.clearance + 1)
	return text if id == Game.planet_id else text + " Earning %s a second." % Data.short_number(Game.away_income(id))


func _glory() -> void:
	var total := _text("", "Huge")
	_live.append(func() -> void: total.text = Data.short_number(Game.glory))
	_text("Glory buys permanent perks. Earn it by finishing all 20 orders on a planet, from every order after that, and by starting a new tour.")
	_levels(Data.PERKS, Data.PERKS.keys(), Game.perks, Game.perk_price, Game.can_buy_perk, Game.buy_perk)
	_text("Start a new tour", "Heading")
	var offer := _text("")
	var b := _danger("Start a new tour", "Yes, abandon every colony", "", Game.new_tour)
	_add(b)
	_live.append(func() -> void:
		var n := Game.glory_for_new_tour()
		b.disabled = n == 0
		offer.text = ("Start over now for %s glory. You lose every factory, all land, credits, upgrades and clearance. Licences, charted planets and perks stay, and the land is laid out afresh." % Data.short_number(n)
			if n else "Earn %s more credits on this tour to gain glory from starting over." % Data.short_number(Game.GLORY_STEP - Game.tour_credits)))


func _coupon() -> void:
	_text(str(Game.coupons), "Huge")
	var card := PanelContainer.new()
	card.theme_type_variation = "Coupon"
	var words := Ui.column([Ui.label("Coupon", "CouponTitle"), Ui.label(
		("No. %04d. " % Game.coupons if Game.coupons else "") + "Good for one (1) coupon.\nNot redeemable.", "NoticeText")])
	for l: Label in words.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(words)
	card.modulate.a = 1.0 if Game.coupons else 0.45
	_add(card)
	_text("Coupons do nothing. They cannot be spent, traded or upgraded. The council thanks you for asking.")
	var b := _danger("Sacrifice everything for a coupon", "Yes, sacrifice everything", "RedButton", Game.sacrifice)
	b.custom_minimum_size.y = 64
	b.add_theme_font_size_override("font_size", 19)
	_add(b)
	var warning := _text("")
	_live.append(func() -> void: warning.text = ("Last chance. This cannot be undone." if _armed else
		"You lose every factory, planet, licence, upgrade and perk, and all credits, favor and glory. You keep your coupons."))


# --- Help --------------------------------------------------------------------

const HOW_TO := [
	"Dig shapes, change them, and belt them into the ship. Anything pays; filling an order adds a bonus and favor. Three orders are open at once and a delivery counts toward any that match. Some ask for things that are one licence away. An overlord who gets a shape you have already delivered on order pays less favor each time, and stops asking once it would pay none, so new shapes are worth chasing. If you run out of shapes to make and cannot afford a licence, the council sells you the missing favor for credits, at four times the price each time. Spend favor on licences for new shapes, dyes and machines, and to chart new planets. Every 4 orders on a planet raise your clearance, which brings 3 favor and harder orders.",
	"You start with one small square of land. Tap any neighbouring square to see what ore it holds and buy it with credits. Land is very expensive and each square costs far more than the last, so most of the game is fitting each order into the room you have. Removing machines refunds them in full, so tear lines down and rebuild freely. Overlords only ask for shapes that should fit your land. Shapes are made of four quarters. The cutter splits them into left and right, the rotator turns them clockwise, and the fuser joins pieces side by side, so with all three you can build any pattern. The painter licence goes on sale once you unlock a second planet. The third planet brings the stacker, which puts one shape on top of another, two layers high at first, then three on the fourth planet and four on the fifth. Machines cover several tiles, each with its own outline, and the pointer holds the tile where the first input goes. On machines, pale notches are inputs, teal notches take dye, yellow arrows are outputs. A green lamp means working, a red lamp means the output is blocked, or that the pieces at a fuser overlap, or that a stack would be too tall.",
	"Each belt tile holds two shapes and no more. When a belt is full it backs up and everything feeding it waits, so run several lines into the ship, use all four of its sides, remember that a crossing passes only one shape at a time, and send finished shapes instead of raw ones.",
	"Rivers take belts on pontoons, ice takes belts but not machines, and loose rock can be cleared with Remove. Lava, chasms and tall rock need a way round, or a pair of cable lifts.",
]
const TOUCH_KEYS := [
	["Tap", "Place the held machine. Tap one of the same kind again to turn it"],
	["Press, slide", "Aim a machine, then lift to place it. Lift over a panel to cancel"],
	["Drag", "Lay belts or remove. Hold near an edge and the view follows"],
	["Two fingers", "Move and zoom, whatever you are holding"],
	["Two-finger tap", "Undo"],
	["Move", "Put the tool away: drag to look around, tap a machine to turn, copy or remove it"],
]
const MOUSE_KEYS := [
	["1 to 0", "Pick a machine"], ["E, L, K", "Evolver, cable lift, stacker"], ["Drag", "Lay belts, or move the view when no tool is held"], ["R", "Turn"],
	["Q", "Copy the machine under the pointer"], ["X, right-drag", "Remove, with a full refund"], ["Ctrl+Z", "Undo"],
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
	_text("Drag a belt straight across another belt and a crossing is made for you. Drag from an extractor and it turns to face the belt.")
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
	_text("Shapes delivered", "Heading")
	_catalogue()


func _save_section() -> void:
	_text("Save code", "Heading")
	_text("The game saves itself on this computer. Copy the code to keep a spare or move it. Codes from the web version work here too.")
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
