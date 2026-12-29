# Goblin Rune Factory

Goblins dig, cut, ink and join runes, and run them to a wizard's tower. This is an experiment made from
Tribute Factory, which is on the `main` branch. The two games have separate saves.

## Play it

1. Get [Godot](https://godotengine.org/download) 4.7 or newer (the standard version, not .NET).
2. On this branch's page, press the green **Code** button, choose **Download ZIP**, and unpack it into a folder of its own.
3. Open Godot, choose **Import**, and pick `project.godot` from the unpacked folder. It is listed as "Goblin Rune Factory".
4. Press F5 to play.

## How the paths work

- Goblins only walk paths that loop back to where they start. `Factory._find_loops` finds the loops, and
  `Factory._muster` keeps the right number of goblins on each.
- On every tile a goblin looks around once (`Factory._trade`). With a rune in hand it gives it to a bench or the
  tower beside it. With empty hands it takes whatever a bench has ready.
- `CREW` in `data.gd` is how many goblins there are for each path tile, and `SCURRY` how much faster they go with empty hands.

## Where things are

| Folder | What is in it |
| --- | --- |
| `game/data.gd` | **Start here to change the game.** Prices, speeds, lands, scrolls, upgrades, dialogue. |
| `game/` | The rules, with no drawing in them. `factory.gd` moves goblins and runs benches, `shapes.gd` cuts, turns, joins and stacks runes, `planet_map.gd` makes the land, `order_book.gd` writes orders, `builder.gd` places and undoes, `game.gd` holds money, time and saves. |
| `view/` | Draws the floor. `world.gd` is the camera, mouse, touch and keyboard. `bench_art.gd` draws the goblins at work, `machines.gd` those on the paths. |
| `ui/` | Menus and panels. Colours, fonts and buttons are in `theme.tres`. |
| `art/` | Every picture, as PNG or SVG. Replace a file to change how something looks. |
| `tools/` | The scripts that drew the pictures. The game does not need them. |
| `main.tscn` | The scene that puts it together. |

`Game` and `Sound` are autoloads, so any script can use them.

## Good to know

- The code still uses some names from Tribute Factory: a shape is a rune, a belt is a path, a machine is a bench, a planet is a land, a licence is a scroll and a credit is gold.
- Runes are text: `CrCrSbSb` is a red moon rune on the right and a blue stone rune on the left. The top of
  `shapes.gd` explains the code.
- A new machine needs an entry in `MACHINES` in `data.gd` (at the end, because saves store its number),
  a footprint if it covers several tiles, a case in `Factory._start_work`, floor boards in
  `tools/make_art.js`, a case in `BenchArt.draw`, and menu pictures from `tools/make_icons.gd`. An entry in `UPGRADES` with the same
  id gives it a speed upgrade.
- What a land unlocks is in `data.gd`: `"planet"` on a licence, and `"stack"` on a planet.
- The game saves to `user://save.json`. In the editor, Project > Open User Data Folder shows it.
- Save codes from Tribute Factory do not load here, because its factories have no loops.
- The fonts are MedievalSharp and Alegreya Sans, under the Open Font License in `fonts/`.
