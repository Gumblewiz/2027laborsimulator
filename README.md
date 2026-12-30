# Tribute Factory

A factory game: dig shapes, cut, dye, evolve, fuse and stack them, and feed them to the mothership.
It is a Godot 4 project with the same rules, orders and look as the web version.

## Play it

1. Get [Godot](https://godotengine.org/download) 4.7 or newer (the standard version, not .NET).
2. On this page, press the green **Code** button, choose **Download ZIP**, and unpack it.
3. Open Godot, choose **Import**, and pick `project.godot` from the unpacked folder.
4. Press F5 to play.

## Where things are

| Folder | What is in it |
| --- | --- |
| `game/data.gd` | **Start here to change the game.** Prices, speeds, planets, licences, upgrades, dialogue. |
| `game/` | The rules, with no drawing in them. `factory.gd` moves shapes, `shapes.gd` cuts, turns, fuses and stacks them, `planet_map.gd` makes the land, `order_book.gd` writes orders, `builder.gd` places and undoes, `game.gd` holds money, time and saves. |
| `view/` | Draws the floor. `world.gd` is the camera, mouse, touch and keyboard. |
| `ui/` | Menus and panels. Fonts, sizes and buttons are in `theme.tres`. Each planet brings its own colours, from `FACTIONS` in `data.gd`. |
| `art/` | Every picture, as pixel art. The numbers 0 to 4 are the planets, because each one has its own machines, belts, rocks and ship. |
| `main.tscn` | The scene that puts it together. |

`Game` and `Sound` are autoloads, so any script can use them.

## Good to know

- Shapes are text: `CrCrSbSb` is a red circle on the right and a blue square on the left. The top of
  `shapes.gd` explains the code.
- A new machine needs an entry in `MACHINES` in `data.gd` (at the end, because saves store its number),
  a footprint if it covers several tiles, a case in `Factory._start_work`, and a picture on every sheet
  in `art/machines/`: one column per machine, one row per direction, in cells of 72 pixels on `<planet>.png`
  and 32 on `icons_<planet>.png`. An entry in `UPGRADES` with the same id gives it a speed upgrade.
- The floor is drawn at 24 pixels a tile and then enlarged (`view/world.gd` and `view/enlarge.gdshader`).
- What a planet unlocks is in `data.gd`: `"planet"` on a licence.
- The game saves to `user://save.json`. In the editor, Project > Open User Data Folder shows it.
- Save codes work both ways between this and the web version (Help > Save code). Saves from before the two
  matched do not load: the game keeps a copy beside `save.json` and starts fresh.
- The font is Jersey 15, under the Open Font License in `fonts/`.
