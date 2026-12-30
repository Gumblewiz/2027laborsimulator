extends PanelContainer
## The orders on the left: who is asking, for what, and how to make it.

const CARD := preload("res://ui/order_card.tscn")

var picked: OrderBook.Order
var _shortfall := 0.0

@onready var world: World = World.current
@onready var scroll: FitScroll = %Scroll


func _ready() -> void:
	Game.orders_changed.connect(rebuild)
	Game.colony_loaded.connect(rebuild)
	Game.built.connect(_show_recipe)
	for i in 4:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(14, 8)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		%Pips.add_child(pip)
	%Fold.pressed.connect(func() -> void:
		Game.order_folded = not Game.order_folded
		rebuild())
	%HowTo.pressed.connect(func() -> void:
		%Recipe.visible = not %Recipe.visible
		%HowTo.text = "Hide steps" if %Recipe.visible else "How to make it"
		_show_recipe())
	%Swap.pressed.connect(func() -> void:
		var old := picked
		Game.swap_order(old)
		picked = Game.colony.orders[-1]
		rebuild())
	%Need.pressed.connect(_on_need)
	%Fee.pressed.connect(Game.pay_council)
	rebuild()


func rebuild() -> void:
	var c := Game.colony
	var able := Game.book.ability()
	if not c.orders.has(picked):
		picked = c.orders[0]
		for o in c.orders:
			if Game.book.can_make(able, o.code):
				picked = o
				break
	%Portrait.texture = Art.portrait(picked.overlord)
	%Overlord.text = Data.OVERLORDS[picked.overlord]
	%Quip.text = picked.quip
	Ui.clear(%Cards)
	for o in c.orders:
		var card: OrderCard = CARD.instantiate()
		%Cards.add_child(card)
		card.show_order(o, Game.book.needs(o, able))
		card.button_pressed = o == picked
		card.visible = o == picked or not Game.order_folded
		card.pressed.connect(func() -> void:
			picked = o
			rebuild())
	%Fold.text = "+" if Game.order_folded else "−"
	%Quip.visible = not Game.order_folded
	%Details.visible = not Game.order_folded
	var done := c.orders_filled % 4 if c.orders_filled < 20 else 4
	for i in 4:
		%Pips.get_child(i).color = Palette.accent if i < done else Palette.button
	%Clearance.text = Game.planet().name + (", clearance %d of 5" % (c.clearance + 1) if c.orders_filled < 16
		else ", final inspection" if c.orders_filled < 20 else ", fully compliant")
	_shortfall = Game.book.shortfall()
	_show_recipe()
	refresh()


## Numbers that change all the time.
func refresh() -> void:
	var need := ""
	for card: OrderCard in %Cards.get_children():
		card.refresh()
		if card.order == picked:
			need = card.need
	%Need.visible = need == "land" or Data.LICENCES.has(need)
	if need == "land":
		%Need.text = "Show me the land"
		%Need.disabled = false
	elif %Need.visible:
		%Need.text = "Buy %s for %d favor" % [Data.licence_short_name(need).to_lower(), Data.LICENCES[need].cost]
		%Need.disabled = not Game.can_buy_licence(need)
	%Fee.visible = _shortfall > 0
	if _shortfall:
		%Fee.text = "Pay the council %s credits for %s favor" % [Data.short_number(Game.council_price()), Data.favor_text(_shortfall)]
		%Fee.disabled = Game.credits < Game.council_price()


func _on_need() -> void:
	var need := Game.book.needs(picked)
	if need != "land":
		Game.buy_licence(need)
		return
	var missing := Game.book.missing_ores(picked)
	for s in Data.SECTORS * Data.SECTORS:
		if Game.map.for_sale(s) and Game.map.ores_in(s).any(func(o: String) -> bool: return missing.has(o)):
			world.show_land(s)
			return


func _show_recipe() -> void:
	Ui.clear(%Recipe)
	if not %Recipe.visible or not picked:
		return
	for s in Shapes.steps(picked.code):
		%Recipe.add_child(Ui.row([
			Ui.picture(Art.machine_icon(s.machine), 32), Ui.label(s.text, "Soft"), Ui.picture(Art.shape_icon(s.out), 32)]))
	%Recipe.add_child(Ui.row([Ui.label("One of each covers %d tiles, plus belts. You have %d open tiles." % [
		Shapes.recipe_tiles(picked.code), Game.map.vacant(Game.factory.grid)], "Accent")]))
