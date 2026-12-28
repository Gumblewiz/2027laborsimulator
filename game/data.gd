class_name Data
## Every number, name and line of text you would want to tweak lives here.
## Nothing in this file changes while the game runs.

# --- The map -----------------------------------------------------------------
const SECTOR := 13                ## Tiles along one side of a land square.
const SECTORS := 9                ## Land squares along one side of a planet.
const SIZE := SECTOR * SECTORS    ## Tiles along one side of a planet.
const MID := 58                   ## The middle tile, under the ship.
const SHIP := MID - 1             ## First tile of the 3 x 3 ship.
const HOME_SECTOR := 40           ## The square you start with.

# Directions are 0 right, 1 down, 2 left, 3 up.
const DX: Array[int] = [1, 0, -1, 0]
const DY: Array[int] = [0, 1, 0, -1]

# --- Shapes ------------------------------------------------------------------
const COLORS := {
	"u": Color("bdb8aa"), "r": Color("ee3f38"), "y": Color("ffd02e"), "b": Color("2c7cf0"),
	"o": Color("ff8b1c"), "p": Color("9d4ce0"), "g": Color("36b04c"), "w": Color("ffffff"),
}
const COLOR_NAMES := {"u": "", "r": "red", "y": "yellow", "b": "blue", "o": "orange", "p": "purple", "g": "green", "w": "white"}
const KIND_NAMES := {
	"C": "circle", "S": "square", "T": "diamond", "X": "four-pointed star",
	"F": "flower", "D": "cog", "O": "octagon", "E": "eight-pointed star",
}
const BASIC_KINDS: Array[String] = ["C", "S", "T", "X"]  ## The ones you dig up, simplest first.
const EVOLVES_TO := {"C": "F", "S": "D", "T": "O", "X": "E"}
const EVOLVES_FROM := {"F": "C", "D": "S", "O": "T", "E": "X"}
const MAX_LAYERS := 4             ## The most there are pictures for. PLANETS says when each level opens.
const MIXES := {
	"ry": "o", "yr": "o", "rb": "p", "br": "p", "yb": "g", "by": "g",
	"ob": "w", "bo": "w", "py": "w", "yp": "w", "gr": "w", "rg": "w",
}
const MIX_RECIPE := {"o": ["r", "y"], "p": ["r", "b"], "g": ["y", "b"], "w": ["o", "b"]}

# --- Machines ----------------------------------------------------------------
# The order matters: save files store a machine as its number in this list.
enum {BELT, EXTRACTOR, CROSSING, SPLITTER, PAINTER, MIXER, CUTTER, VOID, FUSER, EVOLVER, LIFT, ROTATOR, STACKER}

const BELT_SLOTS := 2             ## Shapes that fit on one belt tile.
const LIFT_RANGE := 6

## id: art file prefix. cost: price of the first one. growth: price multiplier for each one you own.
## time: seconds per item. licence: what you must own to build it.
const MACHINES := [
	{"id": "belt", "name": "Belt", "cost": 0, "growth": 1.0, "time": 0.0, "licence": "",
		"about": "Holds two shapes a tile. Side belts merge in turn."},
	{"id": "ext", "name": "Extractor", "cost": 15, "growth": 1.13, "time": 2.5, "licence": "",
		"about": "Digs shapes or dye you hold a licence for."},
	{"id": "cross", "name": "Crossing", "cost": 0, "growth": 1.0, "time": 0.0, "licence": "",
		"about": "Lets two belts pass through each other. Holds one shape at a time, and the lines take turns."},
	{"id": "split", "name": "Splitter", "cost": 60, "growth": 1.12, "time": 0.0, "licence": "split",
		"about": "Shares items between front, left and right."},
	{"id": "paint", "name": "Painter", "cost": 5000, "growth": 1.14, "time": 1.6, "licence": "paint",
		"about": "Shape goes in the long arm, dye in the short one."},
	{"id": "mix", "name": "Mixer", "cost": 9000, "growth": 1.14, "time": 1.6, "licence": "mix",
		"about": "Two different dyes in, a new colour out."},
	{"id": "cut", "name": "Cutter", "cost": 350, "growth": 1.14, "time": 1.6, "licence": "cut",
		"about": "Slices a shape down the middle. The left half comes out of the left side, the right half out of the right."},
	{"id": "void", "name": "Void", "cost": 0, "growth": 1.0, "time": 0.0, "licence": "cut",
		"about": "Swallows whatever you do not want."},
	{"id": "fuse", "name": "Fuser", "cost": 1500, "growth": 1.15, "time": 2.2, "licence": "fuse",
		"about": "Joins the pieces from its two arms side by side. Pieces that overlap do not go in."},
	{"id": "evo", "name": "Evolver", "cost": 30000, "growth": 1.15, "time": 2.5, "licence": "evo",
		"about": "Circle to flower, square to cog, diamond to octagon, four-pointed star to eight-pointed. All but flowers need their own licence."},
	{"id": "lift", "name": "Cable lift", "cost": 150, "growth": 1.08, "time": 0.0, "licence": "lift",
		"about": "Carries shapes over anything to the next lift ahead, up to 6 tiles on. Both must face the same way."},
	{"id": "rot", "name": "Rotator", "cost": 500, "growth": 1.14, "time": 1.6, "licence": "rot",
		"about": "Turns a shape a quarter turn clockwise and sends it out round the corner."},
	{"id": "stack", "name": "Stacker", "cost": 20000, "growth": 1.15, "time": 2.5, "licence": "stack",
		"about": "Puts the shape from the short arm on top of the one from the long arm. Stacks that would be too tall do not go in."},
]

## Machines that cover several tiles, written as [forward, right] steps from the tile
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

## Keys for the machines past the tenth button.
const TOOL_KEYS := {EVOLVER: "E", LIFT: "L", STACKER: "K"}

# --- Ore ---------------------------------------------------------------------
const NODE_SIZE := [1.3, 1.9]     ## Smallest and largest radius of an ore node, in tiles.
const SECOND_NODE_CHANCE := 0.45  ## Every land square has one node. This many have two.

# --- Planets -----------------------------------------------------------------
## cost is favor, rank is how many clearance raises you need. The multipliers after
## that are optional: pay, dig, belt, process, dye, price. "shapes" can be dug beside the ship.
## "more" can only be dug on other squares. "stack" is how many layers the stacker may pile up
## once you have reached this planet. "unlocks" is only the text that says what is new.
const PLANETS := [
	{"name": "Ashfields", "shapes": "CS", "more": "TX", "dyes": "rb", "cost": 0, "rank": 0, "pay": 1.0,
		"about": "Colony 7. Ash, scrap and a river of sludge.", "rule": "No special conditions."},
	{"name": "Cindermaw", "shapes": "CT", "more": "X", "dyes": "ry", "cost": 14, "rank": 3, "pay": 1.15, "dig": 1.25, "unlocks": "the painter licence",
		"about": "Lava rivers and cooling chasms. Nothing floats here.", "rule": "Extractors dig 25% faster. Shapes pay 15% more."},
	{"name": "Glacier Nine", "shapes": "ST", "more": "X", "dyes": "by", "cost": 28, "rank": 6, "pay": 1.4, "belt": 0.85, "stack": 2, "unlocks": "the stacker licence, for shapes two layers high",
		"about": "Crevasses, and frozen lakes that hold belts but not machines.", "rule": "Belts run 15% slower. Shapes pay 40% more."},
	{"name": "The Mire", "shapes": "CT", "more": "X", "dyes": "rby", "cost": 45, "rank": 9, "pay": 1.5, "process": 0.9, "dye": 2.0, "stack": 3, "unlocks": "stacks three layers high",
		"about": "More swamp than land, and the thickets grow back in dreams.", "rule": "Dye digs twice as fast, machines run 10% slower. Shapes pay 50% more."},
	{"name": "Foundry Moon", "shapes": "CST", "more": "X", "dyes": "rby", "cost": 70, "rank": 13, "pay": 2.0, "price": 0.8, "stack": 4, "unlocks": "stacks four layers high",
		"about": "A dead city cut by straight, bottomless trenches.", "rule": "Machines cost 20% less. Shapes pay double."},
]

## What each kind of terrain is called on each planet.
## w liquid, l lava, c chasm, i ice, r loose rock (can be cleared), x tall rock.
const TERRAIN_NAMES := [
	{"w": "sludge", "r": "scrap", "x": "wreckage"},
	{"l": "lava", "c": "a chasm", "r": "cinder", "x": "a basalt spire"},
	{"c": "a crevasse", "i": "ice", "r": "an ice boulder", "x": "a glacier spur"},
	{"w": "swamp", "r": "a thicket", "x": "a dead tree"},
	{"c": "a trench", "r": "rubble", "x": "a ruined block"},
]

## Ground colours. "air" is the drifting ash: colour, x speed, y speed, size.
const LOOKS := [
	{"base": "7b7466", "blotches": ["726b5e", "837b6c", "6d675c", "7f7263"], "rut": "504b42", "liquid": ["3a3a26", "6c742f", "a9b04a"],
		"rubble": "2c2b27", "pit": "5a5449", "out": "1b1b19", "tint": Color(0, 0, 0, 0), "air": ["d5cfbf", 14, 26, 1.0], "ruins": true},
	{"base": "51423d", "blotches": ["463733", "5e4a43", "3b2e2b", "604840"], "rut": "33272400", "liquid": ["1c1210", "f0581a", "ffd25e"],
		"chasm": ["6b544b", "2a1d1a", "0e0807"], "rubble": "1d1513", "pit": "362a27", "out": "140d0b", "tint": Color(0.47, 0.12, 0, 0.1),
		"air": ["ff9a45", 10, -34, 1.0], "embers": true},
	{"base": "a3b0b5", "blotches": ["96a4aa", "b4c0c3", "8b9aa1", "c2cccd"], "rut": "7d8b92", "liquid": ["7e97a3", "bfd9e2", "f2fbff"],
		"chasm": ["d3dde0", "4f6773", "16242c"], "rubble": "53656e", "pit": "7f8d93", "out": "1a2126", "tint": Color(0.08, 0.2, 0.31, 0.12),
		"air": ["ffffff", -46, 60, 1.6], "snow": true},
	{"base": "5a5f45", "blotches": ["50553d", "676b4d", "494e39", "6a6446"], "rut": "3f432f", "liquid": ["2b2f1c", "5f7a26", "b8d64e"],
		"rubble": "1f2616", "pit": "41442f", "out": "14170f", "tint": Color(0.2, 0.31, 0.04, 0.1), "air": ["c8e07a", 7, -9, 1.4], "fungus": true},
	{"base": "645a52", "blotches": ["5a5049", "70635a", "4f4842", "75604f"], "rut": "443d37", "liquid": ["222222", "444444", "888888"],
		"chasm": ["8a7a69", "2b2521", "070606"], "rubble": "26211e", "pit": "453e38", "out": "12100f", "tint": Color(0.24, 0.1, 0.04, 0.08),
		"air": ["c99a6a", 34, 12, 1.0], "ruins": true},
]

# --- Things to buy -----------------------------------------------------------
## Bought with favor. "needs" is another licence you must hold first.
## "planet" is how far you must have got: 1 is the second planet in PLANETS, 2 the third.
const LICENCES := {
	"S": {"name": "Squares", "cost": 2, "group": "shape"},
	"T": {"name": "Diamonds", "cost": 8, "group": "shape"},
	"X": {"name": "Four-pointed stars", "cost": 10, "group": "shape"},
	"evo": {"name": "Evolver and flowers", "cost": 30, "group": "shape", "needs": "fuse"},
	"D": {"name": "Cogs", "cost": 14, "group": "shape", "needs": "evo"},
	"O": {"name": "Octagons", "cost": 16, "group": "shape", "needs": "evo"},
	"E": {"name": "Eight-pointed stars", "cost": 18, "group": "shape", "needs": "evo"},
	"cut": {"name": "Cutter and void", "cost": 4, "group": "machine"},
	"rot": {"name": "Rotator", "cost": 6, "group": "machine", "needs": "cut"},
	"fuse": {"name": "Fuser", "cost": 10, "group": "machine", "needs": "rot"},
	"split": {"name": "Splitter", "cost": 2, "group": "machine"},
	"pont": {"name": "Pontoons, to run belts over rivers", "cost": 3, "group": "machine"},
	"lift": {"name": "Cable lift, to cross anything", "cost": 8, "group": "machine"},
	"stack": {"name": "Stacker", "cost": 30, "group": "machine", "planet": 2},
	"paint": {"name": "Painter and red dye", "cost": 40, "group": "colour", "needs": "fuse", "planet": 1},
	"b": {"name": "Blue dye", "cost": 15, "group": "colour", "needs": "paint"},
	"y": {"name": "Yellow dye", "cost": 20, "group": "colour", "needs": "paint"},
	"mix": {"name": "Mixer, for orange, purple and green", "cost": 30, "group": "colour", "needs": "paint"},
	"w": {"name": "White", "cost": 45, "group": "colour", "needs": "mix"},
}

## Bought with credits, lost when you start a new tour. The ones named after a machine's id
## speed up that machine, and show up once you hold its licence.
const UPGRADES := {
	"ext": {"name": "Deeper drills", "about": "Extractors dig 20% faster", "cost": 150.0, "growth": 2.0, "max": 20},
	"belt": {"name": "Faster belts", "about": "Belts carry 20% more. Still two shapes a tile", "cost": 200.0, "growth": 2.1, "max": 20},
	"cut": {"name": "Longer cutter shifts", "about": "Cutters work 20% faster", "cost": 100.0, "growth": 2.05, "max": 20},
	"rot": {"name": "Longer rotator shifts", "about": "Rotators work 20% faster", "cost": 120.0, "growth": 2.05, "max": 20},
	"fuse": {"name": "Longer fuser shifts", "about": "Fusers work 20% faster", "cost": 200.0, "growth": 2.05, "max": 20},
	"paint": {"name": "Longer painter shifts", "about": "Painters work 20% faster", "cost": 400.0, "growth": 2.05, "max": 20},
	"mix": {"name": "Longer mixer shifts", "about": "Mixers work 20% faster", "cost": 500.0, "growth": 2.05, "max": 20},
	"evo": {"name": "Longer evolver shifts", "about": "Evolvers work 20% faster", "cost": 800.0, "growth": 2.05, "max": 20},
	"stack": {"name": "Longer stacker shifts", "about": "Stackers work 20% faster", "cost": 800.0, "growth": 2.05, "max": 20},
	"val": {"name": "Better grovelling", "about": "Every shape pays 25% more", "cost": 400.0, "growth": 2.3, "max": 999},
	"off": {"name": "Night shift", "about": "Away and off-planet earnings up 10%, limit up 2 hours", "cost": 2000.0, "growth": 6.0, "max": 5},
}

## Bought with glory, kept for good.
const PERKS := {
	"fav": {"name": "Favourite species", "about": "Every shape pays 50% more", "cost": 1.0, "growth": 2.0, "max": 99},
	"cheap": {"name": "Bulk contracts", "about": "Machines cost 15% less", "cost": 1.0, "growth": 2.0, "max": 8},
	"oc": {"name": "Alien batteries", "about": "Everything runs 15% faster", "cost": 2.0, "growth": 2.0, "max": 6},
	"head": {"name": "Welcome basket", "about": "Start each tour with more credits", "cost": 1.0, "growth": 2.0, "max": 8},
}

# --- The overlords -----------------------------------------------------------
const OVERLORDS := ["Overlord Zub", "Vizier Quellith", "Ib and Ob", "Auditor Mnemm"]
const OPEN_ORDERS := 3
const NEW_LOOK_CHANCE := 0.2      ## How often a new order needs a shape or colour licence you do not have.
const NEW_LOOK_LEAVES := 0.4      ## How often such an order is withdrawn when you fill another one.
const STACKED_CHANCE := 0.4       ## How many orders are for stacks, once you can make them.
const HALVES_CHANCE := 0.75       ## Of the orders for cut shapes, how many use halves and not quarters.
const BASIC_COLORS_CHANCE := 0.85 ## How many coloured orders stick to red, yellow and blue.
const REPEAT_PAY := 0.6           ## Favor for a shape they already had, compared to last time.

## Who says it, which shapes it fits (a regular expression on the shape code), and the line.
const QUIPS := [
	[0, "^(Cu){4}$", "Your air is on credit. Circles first, breathing second."],
	[3, "^(Su){4}$", "Form 7-B requires squares. The clerk who asked about form 7-A is now form 7-A."],
	[2, "^(Tu){4}$", "Ib wants diamonds. Ob wants diamonds. Enjoy this rare agreement."],
	[0, "^(Cu){4}$", "More circles. The last batch was round, which is the bare minimum."],
	[2, "^((Cu){4}|(Su){4})$", "Ib asked for grey. Ob asked for grey. The colony sighs in grey."],
	[1, "r", "Paint them red. It hides what happens on the night shift."],
	[0, "b", "Blue. The sky used to be this colour. We have records."],
	[3, "y", "Yellow is the colour of the sun, according to people who are no longer with us."],
	[0, "p", "Morale is low. Purple has been approved as a substitute for sunlight."],
	[1, "o", "Orange, please. The same shade as your uniform. No reason."],
	[2, "g", "Green means permission. You do not have any. Send us some."],
	[1, "w", "White means nobody remembers the other colours. We are nearly there."],
	[3, "--", "Rations are cut. So are shapes. The missing piece is contraband."],
	[2, "^(?!(..)\\1{3})(?!.*--).{8}", "Some for Ib. Some for Ob. If the pieces are unequal, the airlock settles it."],
	[0, ":", "A small shape confined within a larger one. We call it housing."],
	[0, ":.*:", "Three layers or more. Colony 6 said it could not be done. There is no Colony 6."],
	[0, "F", "Flowers are extinct. Manufacture some and tell the children they are real."],
	[1, "D", "Cogs for the high council. Do not look directly at the high council."],
	[3, "[XE]", "These stars are medals. You will not receive one."],
	[3, ".", "The quota has always been this high."],
	[1, ".", "Sleep has been rescheduled. Shapes have not."],
	[2, ".", "The moon requires this. Do not look at the moon."],
	[3, ".", "You are doing well. This has been noted, and corrected."],
	[1, ".", "This shape came to us in a transmission. Copy it exactly."],
]
const REWARD_LINES := [
	"Oxygen restored to 80%.", "The curfew is lifted for nine minutes.", "Your ration is now two spoons.",
	"Smiling is permitted until the next shift.", "The siren you hear is applause.", "One window has been unboarded.",
]


static func licence_short_name(key: String) -> String:
	return LICENCES[key].name.split(",")[0]


static func is_belt(type: int) -> bool:
	return type == BELT or type == CROSSING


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
