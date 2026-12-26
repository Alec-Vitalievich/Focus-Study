# Benkyo Buddy artwork

Everything is drawn by the Python scripts in `Tools/buddy`, with pencil lines, crayon strokes and watercolor washes made of many small marks. They need numpy, Pillow and pycairo. Nothing here comes from an image generator.

| Script | Draws |
| --- | --- |
| `parts.py` | `Artwork/Buddy`: every layer of a buddy, 600 × 720. Hair, skin, eyes and clothes are grey, and the app colors them in |
| `things.py` | `Artwork/Things`: furniture, desk things, treats, tab pictures, and the cats and other things in rooms. A `-tint` picture is the part that can be recolored |
| `furniture.py` | `Artwork/Things`: the larger furniture, rugs, things for the wall and the matcha tea set |
| `floors.py` | `Artwork/Scenes`: the floors for My Room, which lie over the front of the room picture |
| `scenes.py` | `Artwork/Scenes`: the rooms, what is outside My Room's window, and the town |
| `town.py` | The town map. Its streets must match `TownMap.town` in `App/World.swift` |
| `icons.py` | The app icon, and the set in `BuddyIcons` that follows the buddy |

Run a script in its folder to draw everything, or add the start of a name to draw only that, such as `python3 things.py tatamiBed`. `brush.py` and `canvas.py` hold the pencils and brushes.

A buddy's canvas is 400 wide and 480 tall. A table's edge meets it at 438 and shoes stand at 474. The rooms are 3 wide and 2 tall. `App/Avatar.swift` colors in and keeps the pictures, and `App/Room.swift` puts them together.

iOS can only show icons that come with an app, so `Look.icon` picks the closest of 480: 20 hairstyles, 8 hair colors and 3 skin tones.

`Bell.wav` rings when a session ends. The recordings in `Artwork/Music` are listed in its `CREDITS.md`.
