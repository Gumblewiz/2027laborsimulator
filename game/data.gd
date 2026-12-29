class_name Data
## Every number, name and line of text you would want to tweak lives here.
## Nothing in this file changes while the game runs.

# --- The map -----------------------------------------------------------------
const SECTOR := 13                ## Tiles along one side of a land square.
const SECTORS := 9                ## Land squares along one side of a planet.
const SIZE := SECTOR * SECTORS    ## Tiles along one side of a planet.
const MID := 58                   ## The middle tile, under the tower.
const SHIP := MID - 1             ## First tile of the 3 x 3 tower.
const HOME_SECTOR := 40           ## The square you start with.

# Directions are 0 right, 1 down, 2 left, 3 up.
const DX: Array[int] = [1, 0, -1, 0]
const DY: Array[int] = [0, 1, 0, -1]

# --- Runes -------------------------------------------------------------------
const COLORS := {
	"u": Color("bdb8aa"), "r": Color("ee3f38"), "y": Color("ffd02e"), "b": Color("2c7cf0"),
	"o": Color("ff8b1c"), "p": Color("9d4ce0"), "g": Color("36b04c"), "w": Color("ffffff"),
}
const COLOR_NAMES := {"u": "", "r": "red", "y": "yellow", "b": "blue", "o": "orange", "p": "purple", "g": "green", "w": "white"}
const KIND_NAMES := {
	"C": "moon rune", "S": "stone rune", "T": "fang rune", "X": "star rune",
	"F": "bloom rune", "D": "gear rune", "O": "shield rune", "E": "storm rune",
}
const BASIC_KINDS: Array[String] = ["C", "S", "T", "X"]  ## The ones you dig up, simplest first.
const EVOLVES_TO := {"C": "F", "S": "D", "T": "O", "X": "E"}
const EVOLVES_FROM := {"F": "C", "D": "S", "O": "T", "E": "X"}
const MAX_LAYERS := 4             ## The most there are pictures for. PLANETS (the lands) says when each level opens.
const MIXES := {
	"ry": "o", "yr": "o", "rb": "p", "br": "p", "yb": "g", "by": "g",
	"ob": "w", "bo": "w", "py": "w", "yp": "w", "gr": "w", "rg": "w",
}
const MIX_RECIPE := {"o": ["r", "y"], "p": ["r", "b"], "g": ["y", "b"], "w": ["o", "b"]}

# --- Paths and benches --------------------------------------------------------
# The order matters: save files store a bench as its number in this list.
enum {BELT, EXTRACTOR, CROSSING, SPLITTER, PAINTER, MIXER, CUTTER, VOID, FUSER, EVOLVER, LIFT, ROTATOR, STACKER}

const BELT_SLOTS := 2             ## Goblins that fit on one path tile.
const LIFT_RANGE := 6
const CREW := 0.5                 ## Goblins for each path tile, before upgrades.
const PIT_SHARE := 0.75           ## On a loop with benches, pits only fill the hands of this share of the goblins.
const SCURRY := 1.6               ## How much faster a goblin goes with empty hands.

## id: art file prefix. cost: price of the first one. growth: price multiplier for each one you own.
## time: seconds per rune. short: a name that fits its button. licence: the scroll you must own to build it.
const MACHINES := [
	{"id": "belt", "name": "Path", "cost": 0, "growth": 1.0, "time": 0.0, "licence": "",
		"about": "Goblins carry runes along it, but only if it loops back to where it starts. They take from and give to any bench it passes, and the tower."},
	{"id": "ext", "name": "Rune pit", "cost": 15, "growth": 1.13, "time": 2.5, "licence": "",
		"about": "A goblin digs up the runes or ink below. Lead a path past the arrow."},
	{"id": "cross", "name": "Footbridge", "cost": 0, "growth": 1.0, "time": 0.0, "licence": "",
		"about": "Lets two paths pass over each other."},
	{"id": "split", "name": "Signpost", "cost": 60, "growth": 1.12, "time": 0.0, "licence": "split",
		"about": "Sends goblins ahead, left and right in turn. Every way must lead back here, or they will not take it."},
	{"id": "paint", "name": "Painting bench", "short": "Painter", "cost": 5000, "growth": 1.14, "time": 1.6, "licence": "paint",
		"about": "Runes go in the long arm, ink in the short one."},
	{"id": "mix", "name": "Cauldron", "cost": 9000, "growth": 1.14, "time": 1.6, "licence": "mix",
		"about": "Two different inks in, a new colour out."},
	{"id": "cut", "name": "Cutting bench", "short": "Cutter", "cost": 350, "growth": 1.14, "time": 1.6, "licence": "cut",
		"about": "Saws a rune down the middle. The left half comes out on the left side, the right half on the right."},
	{"id": "void", "name": "Pet slime", "cost": 0, "growth": 1.0, "time": 0.0, "licence": "cut",
		"about": "Eats whatever a goblin carries past it."},
	{"id": "fuse", "name": "Joining bench", "short": "Joiner", "cost": 1500, "growth": 1.15, "time": 2.2, "licence": "fuse",
		"about": "Hammers the pieces from its two arms together, side by side. Pieces that overlap do not go in."},
	{"id": "evo", "name": "Enchanting circle", "short": "Enchanter", "cost": 30000, "growth": 1.15, "time": 2.5, "licence": "evo",
		"about": "Moon to bloom, stone to gear, fang to shield, star to storm. All but bloom runes need their own scroll."},
	{"id": "lift", "name": "Zipline", "cost": 150, "growth": 1.08, "time": 0.0, "licence": "lift",
		"about": "Goblins slide over anything to the next zipline ahead, up to 6 tiles on. Both must face the same way, and they need a second pair to get back."},
	{"id": "rot", "name": "Turning wheel", "short": "Wheel", "cost": 500, "growth": 1.14, "time": 1.6, "licence": "rot",
		"about": "Turns a rune a quarter turn clockwise and puts it out round the corner."},
	{"id": "stack", "name": "Stacking bench", "short": "Stacker", "cost": 20000, "growth": 1.15, "time": 2.5, "licence": "stack",
		"about": "Puts the rune from the short arm on top of the one from the long arm. Stacks that would be too tall do not go in."},
]

## Benches that cover several tiles, written as [forward, right] steps from the tile
## where the first input goes. A third number on an output is an extra turn.
const FOOTPRINTS := {
	CUTTER: {"cells": [[0, 0], [0, 1]], "in": [[0, 0]], "out": [[0, 0], [0, 1]]},
	ROTATOR: {"cells": [[0, 0], [1, 0], [1, 1]], "in": [[0, 0]], "out": [[1, 1, 1]]},
	FUSER: {"cells": [[0, -1], [0, 0], [0, 1], [1, 0]], "in": [[0, -1], [0, 1]], "out": [[1, 0]]},
	PAINTER: {"cells": [[0, 0], [1, 0], [2, 0], [0, 1]], "in": [[0, 0], [0, 1]], "out": [[2, 0]]},
	MIXER: {"cells": [[0, 0], [1, 0], [0, 1], [1, 1]], "in": [[0, 0], [0, 1]], "out": [[1, 0]]},
	EVOLVER: {"cells": [[0, 0], [1, 0], [1, 1], [2, 1]], "in": [[0, 0]], "out": [[2, 1]]},
	STACKER: {"cells": [[0, 0], [1, 0], [2, 0], [0, -1]], "in": [[0, 0], [0, -1]], "out": [[2, 0]]},
}

## The order of the buttons in the toolbar.
const TOOLBAR := [BELT, EXTRACTOR, CROSSING, SPLITTER, CUTTER, VOID, ROTATOR, FUSER, PAINTER, MIXER, EVOLVER, LIFT, STACKER]

## Keys for the benches past the tenth button.
const TOOL_KEYS := {EVOLVER: "E", LIFT: "L", STACKER: "K"}

# --- Ore ---------------------------------------------------------------------
const NODE_SIZE := [1.3, 1.9]     ## Smallest and largest radius of an ore node, in tiles.
const SECOND_NODE_CHANCE := 0.45  ## Every plot has one node. This many have two.

# --- Lands --------------------------------------------------------------------
## cost is favor, rank is how many raises in trust you need. The multipliers after
## that are optional: pay, dig, belt, process, dye, price. "shapes" can be dug beside the tower.
## "more" can only be dug on other plots. "stack" is how many layers the stacking bench may pile up
## once you have reached this land. "unlocks" is only the text that says what is new.
const PLANETS := [
	{"name": "Mossy Hollow", "shapes": "CS", "more": "TX", "dyes": "rb", "cost": 0, "rank": 0, "pay": 1.0,
		"about": "Home. Damp, green, and only a little cursed.", "rule": "No special conditions."},
	{"name": "Cinder Caves", "shapes": "CT", "more": "X", "dyes": "ry", "cost": 14, "rank": 3, "pay": 1.15, "dig": 1.25, "unlocks": "the painting scroll",
		"about": "Lava rivers and bottomless cracks. Wear shoes.", "rule": "Pits dig 25% faster. Runes pay 15% more."},
	{"name": "Frostfang Peak", "shapes": "ST", "more": "X", "dyes": "by", "cost": 28, "rank": 6, "pay": 1.4, "belt": 0.85, "stack": 2, "unlocks": "the stacking scroll, for runes two layers high",
		"about": "Crevasses, and frozen lakes that hold goblins but not benches.", "rule": "Goblins walk 15% slower. Runes pay 40% more."},
	{"name": "The Murkmire", "shapes": "CT", "more": "X", "dyes": "rby", "cost": 45, "rank": 9, "pay": 1.5, "process": 0.9, "dye": 2.0, "stack": 3, "unlocks": "stacks three layers high",
		"about": "More swamp than land. Something in it hums.", "rule": "Ink digs twice as fast, benches run 10% slower. Runes pay 50% more."},
	{"name": "The Fallen Keep", "shapes": "CST", "more": "X", "dyes": "rby", "cost": 70, "rank": 13, "pay": 2.0, "price": 0.8, "stack": 4, "unlocks": "stacks four layers high",
		"about": "The last wizard lived here. Nobody says what happened.", "rule": "Benches cost 20% less. Runes pay double."},
]

## What each kind of terrain is called in each land.
## w liquid, l lava, c chasm, i ice, r loose rock (can be cleared), x tall rock.
const TERRAIN_NAMES := [
	{"w": "the bog", "r": "boulders", "x": "an old oak"},
	{"l": "lava", "c": "a chasm", "r": "cinders", "x": "a basalt spire"},
	{"c": "a crevasse", "i": "ice", "r": "an ice boulder", "x": "a glacier spur"},
	{"w": "swamp", "r": "a thicket", "x": "a dead tree"},
	{"c": "a pit", "r": "rubble", "x": "a broken tower"},
]

## Ground colours. "air" is what drifts by: colour, x speed, y speed, size.
const LOOKS := [
	{"base": "5f7a3e", "blotches": ["567038", "6d8a47", "4d6533", "75854a"], "rut": "6b5636", "liquid": ["26402f", "2f6b5c", "7fd0a8"],
		"rubble": "33421f", "pit": "6a5535", "out": "141a10", "tint": Color(0, 0, 0, 0), "air": ["f3f2a8", 9, -7, 1.2], "meadow": true, "ruins": true},
	{"base": "51423d", "blotches": ["463733", "5e4a43", "3b2e2b", "604840"], "rut": "33272400", "liquid": ["1c1210", "f0581a", "ffd25e"],
		"chasm": ["6b544b", "2a1d1a", "0e0807"], "rubble": "1d1513", "pit": "362a27", "out": "140d0b", "tint": Color(0.47, 0.12, 0, 0.1),
		"air": ["ff9a45", 10, -34, 1.0], "embers": true},
	{"base": "a3b0b5", "blotches": ["96a4aa", "b4c0c3", "8b9aa1", "c2cccd"], "rut": "7d8b92", "liquid": ["7e97a3", "bfd9e2", "f2fbff"],
		"chasm": ["d3dde0", "4f6773", "16242c"], "rubble": "53656e", "pit": "7f8d93", "out": "1a2126", "tint": Color(0.08, 0.2, 0.31, 0.12),
		"air": ["ffffff", -46, 60, 1.6], "snow": true},
	{"base": "4c5a45", "blotches": ["43513d", "58684b", "3d4a39", "5a5a46"], "rut": "3f432f", "liquid": ["22281f", "4a5f2c", "a6c84e"],
		"rubble": "1f2616", "pit": "41442f", "out": "10150f", "tint": Color(0.1, 0.25, 0.2, 0.12), "air": ["9ff0c0", 7, -9, 1.6], "fungus": true},
	{"base": "5d5666", "blotches": ["534c5c", "686072", "484252", "6b5f6b"], "rut": "423c4b", "liquid": ["222222", "444444", "888888"],
		"chasm": ["857b94", "28222f", "070609"], "rubble": "26212b", "pit": "403a47", "out": "100e13", "tint": Color(0.2, 0.08, 0.3, 0.1),
		"air": ["c9a0ee", 14, -8, 1.2], "ruins": true},
]

# --- Things to buy -----------------------------------------------------------
## Scrolls, bought with favor. "needs" is another scroll you must hold first.
## "planet" is how far you must have got: 1 is the second land in PLANETS, 2 the third.
const LICENCES := {
	"S": {"name": "Stone runes", "cost": 2, "group": "shape"},
	"T": {"name": "Fang runes", "cost": 8, "group": "shape"},
	"X": {"name": "Star runes", "cost": 10, "group": "shape"},
	"evo": {"name": "Enchanting circle and bloom runes", "cost": 30, "group": "shape", "needs": "fuse"},
	"D": {"name": "Gear runes", "cost": 14, "group": "shape", "needs": "evo"},
	"O": {"name": "Shield runes", "cost": 16, "group": "shape", "needs": "evo"},
	"E": {"name": "Storm runes", "cost": 18, "group": "shape", "needs": "evo"},
	"cut": {"name": "Cutting bench and pet slime", "cost": 4, "group": "machine"},
	"rot": {"name": "Turning wheel", "cost": 6, "group": "machine", "needs": "cut"},
	"fuse": {"name": "Joining bench", "cost": 10, "group": "machine", "needs": "rot"},
	"split": {"name": "Signpost", "cost": 2, "group": "machine"},
	"pont": {"name": "Rafts, to lead paths over water", "cost": 3, "group": "machine"},
	"lift": {"name": "Zipline, to cross anything", "cost": 8, "group": "machine"},
	"stack": {"name": "Stacking bench", "cost": 30, "group": "machine", "planet": 2},
	"paint": {"name": "Painting bench and red ink", "cost": 40, "group": "colour", "needs": "fuse", "planet": 1},
	"b": {"name": "Blue ink", "cost": 15, "group": "colour", "needs": "paint"},
	"y": {"name": "Yellow ink", "cost": 20, "group": "colour", "needs": "paint"},
	"mix": {"name": "Cauldron, for orange, purple and green", "cost": 30, "group": "colour", "needs": "paint"},
	"w": {"name": "White ink", "cost": 45, "group": "colour", "needs": "mix"},
}

## Bought with gold, lost when you start a new clan. The ones named after a bench's id
## speed up that bench, and show up once you hold its scroll.
const UPGRADES := {
	"ext": {"name": "Sharper pickaxes", "about": "Pits dig 20% faster", "cost": 150.0, "growth": 2.0, "max": 20},
	"belt": {"name": "Better boots", "about": "Goblins walk 20% faster", "cost": 200.0, "growth": 2.1, "max": 20},
	"crew": {"name": "Bigger crews", "about": "One more goblin for every ten path tiles", "cost": 250.0, "growth": 2.2, "max": 10},
	"cut": {"name": "Longer sawing shifts", "about": "Cutting benches work 20% faster", "cost": 100.0, "growth": 2.05, "max": 20},
	"rot": {"name": "Longer turning shifts", "about": "Turning wheels work 20% faster", "cost": 120.0, "growth": 2.05, "max": 20},
	"fuse": {"name": "Longer joining shifts", "about": "Joining benches work 20% faster", "cost": 200.0, "growth": 2.05, "max": 20},
	"paint": {"name": "Longer painting shifts", "about": "Painting benches work 20% faster", "cost": 400.0, "growth": 2.05, "max": 20},
	"mix": {"name": "Longer brewing shifts", "about": "Cauldrons work 20% faster", "cost": 500.0, "growth": 2.05, "max": 20},
	"evo": {"name": "Longer chanting shifts", "about": "Enchanting circles work 20% faster", "cost": 800.0, "growth": 2.05, "max": 20},
	"stack": {"name": "Longer stacking shifts", "about": "Stacking benches work 20% faster", "cost": 800.0, "growth": 2.05, "max": 20},
	"val": {"name": "Better grovelling", "about": "Every rune pays 25% more", "cost": 400.0, "growth": 2.3, "max": 999},
	"off": {"name": "Night shift", "about": "Earnings while you are away or elsewhere up 10%, limit up 2 hours", "cost": 2000.0, "growth": 6.0, "max": 5},
}

## Bought with glory, kept for good.
const PERKS := {
	"fav": {"name": "Favourite minions", "about": "Every rune pays 50% more", "cost": 1.0, "growth": 2.0, "max": 99},
	"cheap": {"name": "Stolen timber", "about": "Benches cost 15% less", "cost": 1.0, "growth": 2.0, "max": 8},
	"oc": {"name": "Beetle stew", "about": "Everyone works and walks 15% faster", "cost": 2.0, "growth": 2.0, "max": 6},
	"head": {"name": "Buried treasure", "about": "Start each clan with more gold", "cost": 1.0, "growth": 2.0, "max": 8},
}

# --- The wizard and his household ---------------------------------------------
const OVERLORDS := ["Wizard Mordwick", "Mordwick's hat", "Mordwick's raven", "Mordwick's mirror"]
const OPEN_ORDERS := 3
const NEW_LOOK_CHANCE := 0.2      ## How often a new order needs a rune or colour scroll you do not have.
const NEW_LOOK_LEAVES := 0.4      ## How often such an order is withdrawn when you fill another one.
const STACKED_CHANCE := 0.4       ## How many orders are for stacks, once you can make them.
const HALVES_CHANCE := 0.75       ## Of the orders for cut runes, how many use halves and not quarters.
const BASIC_COLORS_CHANCE := 0.85 ## How many coloured orders stick to red, yellow and blue.
const REPEAT_PAY := 0.6           ## Favor for a rune they already had, compared to last time.

## Who says it, which runes it fits (a regular expression on the rune's code), and the line.
const QUIPS := [
	[0, "^(Cu){4}$", "Moon runes, minions. I would dig them up myself, but I am magnificent."],
	[3, "^(Su){4}$", "Stone runes. Plain, heavy and dull. They remind me of you."],
	[2, "^(Tu){4}$", "Kraa. Fangs. Kraa. Pointy fangs."],
	[0, "^(Cu){4}$", "More moon runes. The last ones rolled away and I refuse to chase them."],
	[2, "^((Cu){4}|(Su){4})$", "Kraa. Grey ones. No, greyer. Kraa."],
	[1, "r", "Red. It hides the scorch marks, and there will be scorch marks."],
	[0, "b", "Blue, to match my robe. My other robe. The one you shrank."],
	[3, "y", "Yellow, like your eyes when the torch goes out."],
	[0, "p", "Purple is the colour of power. Do not touch the purple."],
	[1, "o", "Orange. The pumpkin incident is not to be mentioned."],
	[2, "g", "Kraa. Green. Like goblin. Not goblin. Kraa."],
	[1, "w", "White, spotless, no thumbprints. I can count thumbs."],
	[3, "--", "It looks half finished. So does the tower. So do you."],
	[2, "^(?!(..)\\1{3})(?!.*--).{8}", "Two runes stuck together. Kraa. He says it is art."],
	[0, ":", "A small rune upon a larger one. Like me, upon you."],
	[0, ":.*:", "Taller! The last wizard said it could not be done. He is a newt now."],
	[0, "F", "Bloom runes, for my mother. Do not ask what they do to weeds."],
	[1, "D", "Gear runes. The clock in the hall has started eating people."],
	[3, "[XE]", "Something that sparkles. For once, not the explosion."],
	[3, ".", "Who is the fairest of them all? Not whoever made the last batch."],
	[1, ".", "I sat on his head all night. He dreams of runes. Bring runes."],
	[2, ".", "Kraa. Faster. He is looking out of the window. Kraa."],
	[3, ".", "I see all your naps. All of them."],
	[1, ".", "He has forgotten what this one does. We will find out together."],
	[0, ".", "Hop to it! The stars will not align themselves. I checked."],
]
const REWARD_LINES := [
	"You may eat the good mushrooms tonight.", "Nobody will be a frog this week.", "He almost remembered your name.",
	"Naps are allowed until the candle burns down.", "He clapped. Something in the cellar clapped back.", "You may keep one (1) shiny button.",
]


static func licence_short_name(key: String) -> String:
	return LICENCES[key].name.split(",")[0]


## Paths and footbridges, which can go where benches cannot.
static func is_belt(type: int) -> bool:
	return type == BELT or type == CROSSING


## Everything goblins walk on.
static func is_path(type: int) -> bool:
	return type == BELT or type == CROSSING or type == SPLITTER or type == LIFT


## 1234567 becomes 1.23M.
static func short_number(n: float) -> String:
	if n < 1000.0:
		return "%.1f" % n if n < 10.0 and fmod(n, 1.0) != 0.0 else str(int(floorf(n)))
	const UNITS := ["K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No"]
	var i := -1
	while n >= 999.5 and i < UNITS.size() - 1:
		n /= 1000.0
		i += 1
	var text := "%.2f" % n if n < 10.0 else "%.1f" % n if n < 100.0 else str(roundi(n))
	return text + UNITS[i]


## Favor is counted in tenths.
static func favor_text(v: float) -> String:
	if v >= 1000.0:
		return short_number(v)
	var t := snappedf(v, 0.1)
	return str(int(t)) if is_equal_approx(t, roundf(t)) else "%.1f" % t


static func tenth(v: float) -> float:
	return floorf(v * 10.0 + 0.5) / 10.0


static func sentence(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)
