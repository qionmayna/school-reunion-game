# Game scripts (backup)

This folder is a backup copy of every script in the Roblox Studio place
"School Reunion: Hallway Legends". The folder names match where each
script lives in Studio's Explorer.

| File | Where it lives in Studio | What it does |
|---|---|---|
| `ServerStorage/MapBuilder.lua` | ServerStorage > MapBuilder (ModuleScript) | Our own building toolbox: walls, roofs, windows, signs, trees, furniture. The whole school map is built with it. |
| `ServerStorage/MapTools/Step1Polish.lua` | ServerStorage > MapTools > Step1Polish (ModuleScript) | One-time Step 1 upgrade, already run: Guardian statue, Filipino uniforms, seats, tag waiting area, campus directory, and the invisible GameplayMarkers. Never runs during play. |

## How to restore a script

1. In Studio, find the script in the Explorer (or create a new one with the same name and type).
2. Open it, select all the text, and delete it.
3. Open the matching `.lua` file here on GitHub, click the copy button, and paste it into Studio.

The map itself (all the parts) is saved by Roblox, not here. Older saves of the map are in the
Roblox Creator Dashboard: open your game, then the place, then Version History.
