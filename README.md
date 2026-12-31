# Outpost Builder

Build a small outpost in Godot 4.6. Place generators, mine materials and add batteries to store more power. The start scene is [scenes/main.tscn](scenes/main.tscn).

[Play in a desktop browser](https://bmowville.github.io/outpostbuilder-godot/) | [Build and gameplay tests](https://github.com/Bmowville/outpostbuilder-godot/actions/workflows/game.yml)

![Two extractors mining the green patch next to the generators and battery in Chrome](docs/gameplay.png)

## First build

Open the browser game and click inside it, or open project.godot in Godot 4.6 and press F5. Press B, then 3. Left click two open spots to place two generators. Each one costs 10 of your 50 materials. Keep at least 20 materials on hand to unlock the second tier.

Press 4 and place an extractor on a green patch. One patch is northwest of the starting point and the other is southeast. Each extractor produces 0.6 units per second. Watch the materials counter climb. A battery raises the amount of power you can store.

## Controls

| Key | Action |
| --- | --- |
| W, A, S, D | Move the camera |
| Q and E | Turn the camera |
| Mouse wheel | Zoom |
| T | Toggle edge scrolling (off at the start) |
| B or Escape | Toggle build mode or leave it |
| 1, 2, 3 | Select floor, wall or generator |
| 4, 5 | Select extractor or battery after unlocking tier 2 |
| R | Rotate the preview |
| Left click | Place a building |
| Right click | Remove a building and recover half its cost, rounded down |

## Check the game

Run these commands in the project folder with the standard Godot 4.6 editor on your path.

```sh
godot --headless --import
godot --headless --script res://tests/gameplay.gd --quit-after 90
```

The test loads the start scene, places buildings, rejects a blocked spot, checks the tier unlock and verifies that the generators, extractor and battery work. Look for the line starting with `PASS`.

The game is a prototype. Closing it ends the session. There is no save file yet.

[MIT license](LICENSE)
