extends Node
## The running game: money, scrolls, lands, time and saving. Available everywhere as Game.

signal said(message: String)                       ## A short hint at the bottom of the screen.
signal announced(title: String, text: String)      ## A yellow notice.
signal colony_loaded                               ## A planet was opened: everything on screen is stale.
signal ground_changed                              ## Terrain or land changed.
signal orders_changed
signal licences_changed
signal built                                       ## A build, remove or undo has finished.
signal sold(credits: float)
signal order_filled

const SAVE_PATH := "user://save.json"
const TICK := 1.0 / 30
const SAVE_EVERY := 10.0
const START_CREDITS := 40.0
const GLORY_STEP := 4e5
const OLD_SHIFTS := ["cut", "rot", "fuse", "paint", "mix", "evo"]  ## What Longer shifts sped up in older saves.

var credits := START_CREDITS
var tour_credits := 0.0              ## Earned since the last new tour.
var total_credits := 0.0
var favor := 0.0
var glory := 0.0
var coupons := 0
var tour := 0
var council_fees := 0                ## How often the toll troll has sold you favor.
var licences := {}                   ## Set of keys from Data.LICENCES, plus "r" for red dye.
var charted: Array = [0]
var upgrades := {}
var perks := {}
var shapes_sold := {}
var orders_done := {}                ## How often each shape has been delivered on order.
var planet_id := 0
var colonies := {}                   ## Planet number to Colony.

# Settings.
var muted := false
var order_folded := false
var orders_hidden := false
var tools_hidden := false
var ui_size := 1.0

# The planet you are looking at.
var colony: Colony
var map: PlanetMap
var factory: Factory
var builder := Builder.new()
var book := OrderBook.new()
var rates := {}
var income := 0.0                    ## Credits a second, for display.
var saving_on := true                ## Tests switch this off.

var _arrivals := {}
var _meter := 0.0
var _carry := 0.0
var _since_save := 0.0
var _since_income := 0.0
var _last_tick := 0.0
var _opened_at := 0.0


func _ready() -> void:
	_reset()
	if not (FileAccess.file_exists(SAVE_PATH) and load_text(FileAccess.get_file_as_string(SAVE_PATH))):
		if FileAccess.file_exists(SAVE_PATH):  # Never overwrite a save we could not read.
			DirAccess.rename_absolute(SAVE_PATH, "user://save-unreadable-%d.json" % int(Time.get_unix_time_from_system()))
		_open_planet()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		save()


func planet() -> Dictionary:
	return Data.PLANETS[planet_id]


func say(message: String) -> void:
	said.emit(message)


# --- Time --------------------------------------------------------------------

func _process(_delta: float) -> void:
	var now := Time.get_unix_time_from_system()
	var elapsed := maxf(0, now - _last_tick)
	_last_tick = now
	if elapsed > 90:  # The computer slept.
		_earn_while_away(elapsed)
		return
	advance(elapsed)
	_since_save += elapsed
	if _since_save > SAVE_EVERY:
		save()


## Run the game for some seconds.
func advance(seconds: float) -> void:
	_carry += seconds
	while _carry >= TICK:
		factory.step(TICK)
		_carry -= TICK
	_measure(seconds)
	_since_income += seconds
	if _since_income > 0.15:
		_since_income = 0
		income = planet_income() + other_income()


## Keep a running average of what reaches the ship, and pay for the other planets.
func _measure(seconds: float) -> void:
	_meter += seconds
	if _meter < 1:
		return
	# Just after arriving the belts are still empty, so trust the old numbers for a while.
	if Time.get_ticks_msec() / 1000.0 - _opened_at > 30 or rates.is_empty():
		var k := 1 - exp(-_meter / 12)
		for c: String in _arrivals:
			if not rates.has(c):
				rates[c] = 0.0
		for c: String in rates.keys():
			rates[c] = rates[c] * (1 - k) + _arrivals.get(c, 0) / _meter * k
			if rates[c] < 0.004:
				rates.erase(c)
	_earn(other_income() * _meter)
	_arrivals = {}
	_meter = 0


func _earn_while_away(seconds: float) -> void:
	var share := away_share()
	var others := other_income()
	var time := minf(seconds, (4 + 2 * upgrades.off) * 3600)
	var before := credits
	for c: String in rates.duplicate():
		var n := floorf(rates[c] * time * share)
		if n > 0:
			_sell(c, n)
	_earn(others * time)
	_arrivals = {}
	if credits - before >= 1:
		var span := "%.1f hours" % (seconds / 3600) if seconds >= 3600 else "%d min" % maxi(1, roundi(seconds / 60))
		announced.emit("While you were away", "Your goblins earned %s gold over %s." % [Data.short_number(credits - before), span])


# --- Speeds and pay ----------------------------------------------------------

func _overclock() -> float:
	return pow(1.15, perks.oc)


func pay_everywhere() -> float:
	return pow(1.25, upgrades.val) * pow(1.5, perks.fav)


func pay_here() -> float:
	return pay_everywhere() * planet().pay


func away_share() -> float:
	return minf(1, 0.5 + 0.1 * upgrades.off)


func planet_income() -> float:
	var sum := 0.0
	for c: String in rates:
		sum += rates[c] * Shapes.value(c)
	return sum * pay_here()


## What a planet you are not on earns in a second.
func away_income(id: int) -> float:
	var sum := 0.0
	for c: String in colonies[id].rates:
		sum += colonies[id].rates[c] * Shapes.value(c)
	return sum * pay_everywhere() * Data.PLANETS[id].pay * away_share()


func other_income() -> float:
	var sum := 0.0
	for id: int in colonies:
		if id != planet_id:
			sum += away_income(id)
	return sum


## Push the current upgrades and planet rules to the factory floor.
func _tune() -> void:
	var p := planet()
	factory.walk_speed = 2 * p.get("belt", 1.0) * (1 + 0.2 * upgrades.belt) * _overclock()
	factory.crew = Data.CREW + 0.1 * upgrades.crew
	factory.dig_speed = p.get("dig", 1.0) * (1 + 0.2 * upgrades.ext) * _overclock()
	for type in Data.MACHINES.size():
		factory.machine_speeds[type] = p.get("process", 1.0) * (1 + 0.2 * upgrades.get(Data.MACHINES[type].id, 0)) * _overclock()
	factory.max_layers = layers_unlocked()
	factory.dye_speed = p.get("dye", 1.0)
	factory.licences = licences


# --- Selling and orders ------------------------------------------------------

func _earn(amount: float) -> void:
	credits += amount
	tour_credits += amount
	total_credits += amount


func _sell(code: String, n := 1.0) -> void:
	var pay := Shapes.value(code) * pay_here() * n
	_earn(pay)
	shapes_sold[code] = shapes_sold.get(code, 0) + n
	_arrivals[code] = _arrivals.get(code, 0) + n
	sold.emit(pay)
	for o in colony.orders:
		if o.code == code:
			o.delivered += n
			if o.delivered >= o.amount:
				complete(o)
			return


func complete(o: OrderBook.Order) -> void:
	var c := colony
	var reward := o.amount * Shapes.value(o.code) * pay_here()
	_earn(reward)
	var paid := book.pays(o)
	var repeat := book.times(o.code)
	favor = Data.tenth(favor + paid)
	orders_done[o.code] = repeat + 1
	c.orders_filled += 1
	# Untouched orders for shapes they have had by now are withdrawn.
	c.orders.assign(c.orders.filter(func(x: OrderBook.Order) -> bool:
		return x != o and (x.delivered > 0 or book.times(x.code) == 0)))
	var text := "%s pays %s gold and %s favor." % [Data.OVERLORDS[o.overlord],
		Data.short_number(reward), Data.favor_text(paid) if paid else "no"]
	if repeat and book.pays(o):
		text += " Less than before, because the tower has had this rune already."
	var extra := ""
	@warning_ignore("integer_division")
	var level := mini(4, c.orders_filled / 4)
	if level > c.clearance:
		c.clearance = level
		favor += 3
		extra = " You are now trusted with level %d orders, with 3 extra favor." % (level + 1)
	if c.orders_filled == 20:
		glory += 3
		extra = " The wizard has all he wants from %s. You gain 3 glory." % planet().name
	elif c.orders_filled > 20:
		glory += 1
	if not extra and not repeat:
		extra = " " + Data.REWARD_LINES[c.orders_filled % Data.REWARD_LINES.size()]
	text += extra
	book.rotate_new_looks()
	book.fill(o.code)
	if not book.pays(o):
		text += " They will not ask for this rune again."
	if book.shortfall():
		text += " You have nothing left to make. The toll troll can sell you favor, for a fee."
	announced.emit("The wizard is pleased", text)
	Sound.tune([392, 523, 659, 784], 0.09, 0.12)
	order_filled.emit()
	orders_changed.emit()
	save()


func swap_order(o: OrderBook.Order) -> void:
	colony.orders.erase(o)
	book.fill(o.code)
	orders_changed.emit()
	save()


func council_price() -> float:
	return 1000 * pow(4, council_fees)


## If you run out of shapes to make, the toll troll sells the missing favor, dearer every time.
func pay_council() -> void:
	var n := book.shortfall()
	var cost := council_price()
	if not n or credits < cost:
		return
	credits -= cost
	council_fees += 1
	favor = Data.tenth(favor + n)
	Sound.beep(150, 0.3)
	announced.emit("Toll paid", "The troll takes %s gold and puts in a good word. You gain %s favor. The next time will cost %s gold." % [
		Data.short_number(cost), Data.favor_text(n), Data.short_number(council_price())])
	orders_changed.emit()
	save()


# --- Buying ------------------------------------------------------------------

func can_build(type: int) -> bool:
	var key: String = Data.MACHINES[type].licence
	return key == "" or licences.has(key)


func has_ore_licence(key: String) -> bool:
	return key == "C" or licences.has(key)


func licence_unlocked(key: String) -> bool:
	return licence_lock(key) == ""


## What must come before this licence, as text. "" if it is for sale.
func licence_lock(key: String) -> String:
	var info: Dictionary = Data.LICENCES[key]
	var far: int = info.get("planet", 0)
	if farthest_planet() < far:
		return "Unlock a new land first." if far == 1 else "Unlock %s first." % Data.PLANETS[far].name
	if info.has("needs") and not licences.has(info.needs):
		return "Needs the %s scroll first." % Data.licence_short_name(info.needs).to_lower().split(" and")[0]
	return ""


## The highest number among the planets you have charted.
func farthest_planet() -> int:
	return charted.max()


## How many layers the planets you have reached let you stack.
func layers_unlocked() -> int:
	var n := 1
	for id in farthest_planet() + 1:
		n = maxi(n, Data.PLANETS[id].get("stack", 1))
	return n


func stack_limit(with: Dictionary = licences) -> int:
	return layers_unlocked() if with.has("stack") else 1


func can_buy_licence(key: String) -> bool:
	return not licences.has(key) and favor >= Data.LICENCES[key].cost and licence_unlocked(key)


func buy_licence(key: String) -> bool:
	if not can_buy_licence(key):
		return false
	favor = Data.tenth(favor - Data.LICENCES[key].cost)
	licences[key] = true
	if key == "paint":
		licences["r"] = true
	Sound.beep(560, 0.14)
	_refresh_orders()
	licences_changed.emit()
	save()
	return true


func land_price() -> float:
	return ceilf(1000 * pow(5, map.owned.size() - 1) * pow(15, planet_id))


func buy_land(sector: int) -> bool:
	var cost := land_price()
	if not map.for_sale(sector) or credits < cost:
		return false
	credits -= cost
	map.owned[sector] = true
	map.changed()
	colony.owned = map.owned.keys()
	Sound.tune([180, 270], 0.12, 0.25)
	ground_changed.emit()
	_refresh_orders()
	save()
	return true


func upgrade_price(key: String) -> float:
	return ceilf(Data.UPGRADES[key].cost * pow(Data.UPGRADES[key].growth, upgrades[key]))


## Upgrades for a machine wait until you can build it.
func upgrade_shown(key: String) -> bool:
	for type in Data.MACHINES.size():
		if Data.MACHINES[type].id == key:
			return can_build(type)
	return true


func can_buy_upgrade(key: String) -> bool:
	return upgrade_shown(key) and upgrades[key] < Data.UPGRADES[key].max and credits >= upgrade_price(key)


func buy_upgrade(key: String) -> void:
	if can_buy_upgrade(key):
		credits -= upgrade_price(key)
		upgrades[key] += 1
		_tune()
		Sound.beep(520, 0.1)
		save()


func perk_price(key: String) -> float:
	return ceilf(Data.PERKS[key].cost * pow(Data.PERKS[key].growth, perks[key]))


func can_buy_perk(key: String) -> bool:
	return perks[key] < Data.PERKS[key].max and glory >= perk_price(key)


func buy_perk(key: String) -> void:
	if can_buy_perk(key):
		glory -= perk_price(key)
		perks[key] += 1
		_tune()
		Sound.beep(620, 0.12)
		save()


func bribe() -> void:
	if favor >= 10:
		favor = Data.tenth(favor - 10)
		glory += 1
		Sound.beep(620, 0.12)
		orders_changed.emit()
		save()


func _refresh_orders() -> void:
	if not book.is_full():
		book.fill()
	orders_changed.emit()


# --- Planets -----------------------------------------------------------------

## Clearance raises on all planets together.
func rank() -> int:
	var n := 0
	for c: Colony in colonies.values():
		n += c.clearance
	return n


func has_shape_for(id: int) -> bool:
	for k in Data.PLANETS[id].shapes:
		if has_ore_licence(k):
			return true
	return false


func can_chart(id: int) -> bool:
	var p: Dictionary = Data.PLANETS[id]
	return not charted.has(id) and favor >= p.cost and rank() >= p.rank and has_shape_for(id)


## Go to a planet, charting it first if you can pay.
func travel(id: int) -> void:
	if id == planet_id:
		return
	var news := ""
	if not charted.has(id):
		if not can_chart(id):
			return
		news = planet_unlocks(id)
		favor = Data.tenth(favor - Data.PLANETS[id].cost)
		charted.append(id)
	_stow()
	var is_new := not colonies.has(id)
	planet_id = id
	_open_planet()
	save()
	announced.emit(planet().name, " ".join([planet().about, planet().rule, news]).strip_edges() if is_new else "You are back. The goblins kept working. Mostly.")


## What charting this planet opens up, as text. "" if you have been this far.
func planet_unlocks(id: int) -> String:
	var news := range(farthest_planet() + 1, id + 1).map(func(i: int) -> String: return Data.PLANETS[i].unlocks)
	return "Unlocks %s." % " and ".join(news) if news else ""


## Write the floor back into the colony, for saving or leaving.
func _stow() -> void:
	colony.machines = factory.machines.map(func(m: Machine) -> Array: return [m.type, m.x, m.y, m.dir])
	colony.rates = rates


func _open_planet() -> void:
	if factory:
		factory.dispose()
	builder.forget_undo()
	if not colonies.has(planet_id):
		var c := Colony.new()
		for k in planet().shapes:
			if has_ore_licence(k):
				c.base = k
				break
		colonies[planet_id] = c
	colony = colonies[planet_id]
	map = PlanetMap.new()
	map.generate(planet_id, tour, colony.base, colony.owned, colony.cleared, colony.old_land)
	factory = Factory.new(map)
	factory.delivered.connect(_sell)
	for m: Array in colony.machines:
		_restore(m[0], m[1], m[2], posmod(m[3], 4))
	rates = colony.rates.duplicate()
	_arrivals = {}
	_meter = 0
	_carry = 0
	_opened_at = Time.get_ticks_msec() / 1000.0
	_last_tick = Time.get_unix_time_from_system()
	_tune()
	book.drop_impossible()
	if not book.is_full():
		book.fill()
	colony_loaded.emit()


## Put a saved machine back, unless the save is damaged and it cannot stand there.
func _restore(type: int, x: int, y: int, dir: int) -> void:
	if type < 0 or type >= Data.MACHINES.size():
		return
	for c in Machine.cells_for(type, x, y, dir):
		if not PlanetMap.inside(c.x, c.y) or PlanetMap.is_ship(c.x, c.y) or factory.at(c.x, c.y):
			return
	if type == Data.EXTRACTOR and map.deposits[PlanetMap.at(x, y)] == "":
		return
	factory.add(type, x, y, dir)


# --- Starting over -----------------------------------------------------------

func glory_for_new_tour() -> int:
	return int(sqrt(tour_credits / GLORY_STEP))


func new_tour() -> void:
	var n := glory_for_new_tour()
	if not n:
		return
	glory += n
	tour += 1
	tour_credits = 0
	orders_done = {}
	council_fees = 0
	colonies = {}
	planet_id = 0
	credits = START_CREDITS + (400 * pow(6, perks.head - 1) if perks.head else 0.0)
	for k: String in upgrades:
		upgrades[k] = 0
	_open_planet()
	save()
	announced.emit("A new clan", "You gained %s glory. Spend it on perks, then build it all again, better." % Data.short_number(n))


func sacrifice() -> void:
	var n := coupons + 1
	_reset()
	coupons = n
	tour = n
	_open_planet()
	save()
	announced.emit("One turnip", "You gave up everything. You now have %d %s It is a turnip." % [n, "turnip." if n == 1 else "turnips."])
	Sound.tune([392, 330, 262, 196], 0.17, 0.22)


func start_over() -> void:
	_reset()
	_open_planet()
	save()


## Back to the first day. Settings stay as they are.
func _reset() -> void:
	credits = START_CREDITS
	tour_credits = 0
	total_credits = 0
	favor = 0
	glory = 0
	coupons = 0
	tour = 0
	council_fees = 0
	licences = {}
	charted = [0]
	shapes_sold = {}
	orders_done = {}
	planet_id = 0
	colonies = {}
	for k: String in Data.UPGRADES:
		upgrades[k] = 0
	for k: String in Data.PERKS:
		perks[k] = 0


# --- Saving ------------------------------------------------------------------
# The keys are the ones Tribute Factory used. "gob" marks our own: its factories have no loops, so they would stand still here.

func pack() -> Dictionary:
	_stow()
	var pl := {}
	for id: int in colonies:
		pl[str(id)] = colonies[id].pack()
	var lic := {}
	for k: String in licences:
		lic[k] = 1
	return {
		"gob": 1, "v": 2, "era": 1, "q4": 1, "terr": 1, "k8": 1, "t": Time.get_unix_time_from_system() * 1000,
		"cr": credits, "run": tour_credits, "tot": total_credits, "fav": favor, "gl": glory, "cp": coupons,
		"lic": lic, "ch": charted, "cur": planet_id, "tour": tour, "pl": pl, "up": upgrades, "pk": perks,
		"codex": shapes_sold, "done": orders_done, "fees": council_fees,
		"mute": muted, "slim": order_folded, "ui": ui_size, "ho": orders_hidden, "ht": tools_hidden,
	}


func save_code() -> String:
	return Marshalls.utf8_to_base64(JSON.stringify(pack(), "", true, true))


func save() -> void:
	_since_save = 0
	if not saving_on or not factory:
		return
	# Write beside the old save and swap, so a crash cannot leave half a file.
	var f := FileAccess.open(SAVE_PATH + ".new", FileAccess.WRITE)
	if not f:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(pack(), "", true, true))
	f.close()
	DirAccess.rename_absolute(SAVE_PATH + ".new", SAVE_PATH)


## Load a save code made by this game.
func load_code(code: String) -> bool:
	code = code.strip_edges()
	if code == "" or code.length() % 4 or RegEx.create_from_string("[^A-Za-z0-9+/=]").search(code):
		return false
	return load_text(Marshalls.base64_to_utf8(code))


func load_text(text: String) -> bool:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return false
	var s: Dictionary = json.data
	if not s.get("gob") or s.get("v") != 2.0 or not s.get("q4") or not s.get("terr") or not s.get("pl") is Dictionary:
		return false
	_reset()
	credits = s.get("cr", START_CREDITS)
	tour_credits = s.get("run", 0)
	total_credits = s.get("tot", 0)
	favor = s.get("fav", 0)
	glory = s.get("gl", 0)
	coupons = int(s.get("cp", 0))
	tour = int(s.get("tour", 0))
	council_fees = int(s.get("fees", 0))
	for k: String in s.get("lic", {}):
		if s.lic[k]:
			licences[k] = true
	if licences.has("paint"):
		licences["r"] = true
	# Before there were eight kinds, the X licence turned diamonds into four-pointed stars.
	if licences.has("X") and not s.get("k8"):
		licences["O"] = true
	charted = s.get("ch", [0]).map(func(v: float) -> int: return int(v))
	# One upgrade used to speed up every machine. Its level goes to each of them.
	var shared: int = s.get("up", {}).get("proc", 0)
	for k: String in upgrades:
		upgrades[k] = mini(int(s.get("up", {}).get(k, shared if k in OLD_SHIFTS else 0)), Data.UPGRADES[k].max)
	for k: String in perks:
		perks[k] = mini(int(s.get("pk", {}).get(k, 0)), Data.PERKS[k].max)
	shapes_sold = s.get("codex", {})
	for k: String in s.get("done", {}):
		orders_done[k] = int(s.done[k])
	muted = bool(s.get("mute", false))
	order_folded = bool(s.get("slim", false))
	orders_hidden = bool(s.get("ho", false))
	tools_hidden = bool(s.get("ht", false))
	ui_size = clampf(s.get("ui", 1), 0.7, 1.5)
	planet_id = clampi(int(s.get("cur", 0)), 0, Data.PLANETS.size() - 1)
	for id: String in s.pl:
		colonies[int(id)] = Colony.unpack(s.pl[id], stack_limit())
	_open_planet()
	var gone: float = Time.get_unix_time_from_system() - s.get("t", 0) / 1000.0
	if s.get("t") and gone > 30:
		_earn_while_away.call_deferred(gone)
	return true
