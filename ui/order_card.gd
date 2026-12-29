class_name OrderCard
extends Button
## One open order in the list.

var order: OrderBook.Order
var need := ""                       ## What it is waiting for: "", "land" or a licence key.
var ores := ""


func show_order(o: OrderBook.Order, needs: String) -> void:
	order = o
	need = needs
	ores = " and ".join(Game.book.missing_ores(o).map(Shapes.ore_name)) if need == "land" else ""
	%Title.text = Data.sentence(Shapes.name_of(o.code))
	tooltip_text = %Title.text
	%Picture.texture = Art.shape(o.code)
	%Picture.modulate.a = 0.5 if need else 1.0
	%Note.theme_type_variation = "CardNoteFar" if need else "CardNote"
	refresh()


func refresh() -> void:
	%Bar.value = order.delivered / order.amount
	var pays := Game.book.pays(order)
	var text := ""
	if need == "land":
		text = "Needs a plot with %s. " % ores
	elif Data.LICENCES.has(need):
		text = "Needs the scroll: %s. " % Data.licence_short_name(need).to_lower()
	%Note.text = text + "%s of %s. Pays %s favor" % [
		Data.short_number(order.delivered), Data.short_number(order.amount), Data.favor_text(pays) if pays else "no"]


func _process(_delta: float) -> void:
	custom_minimum_size.y = %Margin.get_combined_minimum_size().y
