# Tribute Factory

A factory game: dig shapes, cut, dye, evolve and fuse them, and feed them to the mothership.
It is a Godot 4 project, converted from the web version.

## Play it

Download the game from the [latest release](https://github.com/Gumblewiz/2027laborsimulator/releases/latest):
`TributeFactory-Windows.zip` or `TributeFactory-Linux.zip`. Unpack it and run the game inside.
You don't need Godot.

## Open it in Godot

1. Get [Godot](https://godotengine.org/download) 4.7 or newer (the standard version, not .NET).
2. On this page, press the green **Code** button, choose **Download ZIP**, and unpack it.
3. Open Godot, choose **Import**, and pick `project.godot` from the unpacked folder.
4. Press F5 to play.

## Where things are

| Folder | What is in it |
| --- | --- |
| `game/data.gd` | **Start here to change the game.** Prices, speeds, planets, licences, upgrades, dialogue. |
| `game/` | The rules, with no drawing in them. `factory.gd` moves shapes, `shapes.gd` cuts, turns and fuses them, `planet_map.gd` makes the land, `order_book.gd` writes orders, `builder.gd` places and undoes, `game.gd` holds money, time and saves. |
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
  `art/machines/<id>_0.png` to `_3.png`, one for each direction.
- The game saves to `user://save.json`. In the editor, Project > Open User Data Folder shows it.
- Save codes from the web version load under Help > Save code.
- To make new downloads: Project > Export, pick Windows or Linux, then Export Project. The first time,
  Godot asks to download its export templates. Zip the result and add it to a new release on GitHub.
- The fonts are Saira and Saira Stencil One, under the Open Font License in `fonts/`.
