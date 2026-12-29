# Land of Shrooms

A 3D rogue-lite shooter about small mushrooms with big weapons, made with Godot. Go from room to room, defeat everyone before the time runs out, and collect weapons, friends and strange items along the way. Find the red room, beat the boss and go one level deeper. If you fall, you start over, and every run is different.

![The main menu, with the five playable mushrooms](docs/main-menu.jpg)

## What is in it

- **3 levels:** a dark forest, a glowing cave grove and the Emberwood with its rivers of lava, each with its own enemies, bosses and music
- **5 characters**, each with an ability of their own
- **124 weapons**, from a Bat Box to a Mine Cart Cannon
- **81 passive items** that change how you fight, and how you look
- **28 companions** who follow you and help
- **42 kinds of enemies and 11 bosses**
- A painted look: all creatures, weapons, items, trees and rocks were modelled in Blender
- Shops, secret rooms, a fortune teller, a lucky wheel and an altar that wants something from you

| Forest | Cave Grove |
| --- | --- |
| ![A fight in the forest with the Crystal Crossbow](docs/forest-fight.jpg) | ![A fight in the cave with the Prism Pistol](docs/cave-fight.jpg) |

![King Grimcap, the last boss, in the Emberwood](docs/emberwood-boss.jpg)

![Ten of the companions](docs/companions.jpg)

## How to run it

There is no ready-made download yet, so you need the free Godot editor.

1. Get [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. Download this repository with **Code > Download ZIP** and unpack it, or clone it:
   ```
   git clone https://github.com/XtremeKiwi/Land-of-Shrooms.git
   ```
3. In Godot, choose **Import** and pick the `project.godot` file. The first time takes a moment.
4. Press **F5** to play.

The game has been played on Windows. Other systems have not been tried.

## Controls

| Key | What it does |
| --- | --- |
| W A S D | Walk |
| Mouse | Look around |
| Space | Jump, also off a wall, rock or tree while in the air |
| Shift | Dodge while walking, hold to sprint |
| Left click | Attack, hold to keep attacking |
| Right click | Special attack |
| V | Ability of your character |
| Mouse wheel | Swap melee and ranged weapon |
| E | Pick up, open, buy, talk |
| F | Drop the weapon in your hand |
| Tab | Stats, weapons and items |
| M | Big map |
| Alt (hold) | Look at yourself from all sides |
| P | Dance |
| K | God mode: defeat the whole room |
| Escape | Pause |

The **Wiki** in the main menu explains every weapon, item, companion and enemy. The **Dev Map** has all of them in one place to try out.

## Where to find things

| Folder | Contents |
| --- | --- |
| `scenes/` | The levels, creatures, weapons, items and menus |
| `scripts/` | The code, mostly small components that can be reused |
| `resources/` | Models, music, sounds, loot lists, level themes and settings |
| `addons/auto_reload/` | A small editor plugin that helps while working on the game |

To add a weapon, passive item or companion to the game, make its scene and add it to a list in `resources/loot/`. It then shows up in the game, the wiki and the Dev Map by itself.

## License

Copyright 2026 Kiwi Mai. Land of Shrooms is available under the [PolyForm Noncommercial License 1.0.0](LICENSE.md). In short: you may play it, learn from it, change it and share it, as long as it is not commercial and you pass the license and the copyright notice along. The license text is what counts, not this summary.

The music is by **Eric Matyas**, [www.soundimage.org](https://soundimage.org). It has its own license, the Soundimage International Public License, and the license of the game does not apply to it. The songs and the changes made to them are listed in [`resources/music/CREDITS.md`](resources/music/CREDITS.md).

The fonts Grandstander and Kavoon belong to their own authors and have their own licenses, which are in `resources/ui/fonts/`.
