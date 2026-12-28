# Tribute Factory

A factory game: dig shapes, cut, dye, evolve, fuse and stack them, and feed them to the mothership.
It is a Godot 4 project, converted from the web version.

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
| `ui/` | Menus and panels. Colours, fonts and buttons are in `theme.tres`. |
| `art/` | Every picture, as PNG or SVG. Replace a file to change how something looks. |
| `main.tscn` | The scene that puts it together. |

`Game` and `Sound` are autoloads, so any script can use them.

## Good to know

- Shapes are text: `CrCrSbSb` is a red circle on the right and a blue square on the left. The top of
  `shapes.gd` explains the code.
- A new machine needs an entry in `MACHINES` in `data.gd` (at the end, because saves store its number),
  a footprint if it covers several tiles, a case in `Factory._start_work`, and pictures named
  `art/machines/<id>_0.png` to `_3.png`, one for each direction. An entry in `UPGRADES` with the same
  id gives it a speed upgrade.
- What a planet unlocks is in `data.gd`: `"planet"` on a licence, and `"stack"` on a planet.
- The game saves to `user://save.json`. In the editor, Project > Open User Data Folder shows it.
- Save codes from the web version load under Help > Save code.
- The fonts are Saira and Saira Stencil One, under the Open Font License in `fonts/`.
