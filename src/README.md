# Game scripts (backup)

This folder is a backup copy of every script in the Roblox Studio place
"School Reunion: Hallway Legends". The folder names match where each
script lives in Studio's Explorer.

| File | Where it lives in Studio | What it does |
|---|---|---|
| `ServerStorage/MapBuilder.lua` | ServerStorage > MapBuilder (ModuleScript) | Our own building toolbox: walls, roofs, windows, signs, trees, furniture. The whole school map is built with it. |
| `ServerStorage/MapTools/Step1Polish.lua` | ServerStorage > MapTools > Step1Polish (ModuleScript) | One-time Step 1 upgrade, already run: Guardian statue, Filipino uniforms, seats, tag waiting area, campus directory, and the invisible GameplayMarkers. Never runs during play. |
| `ServerStorage/MapTools/LobbyRedesign.lua` | ServerStorage > MapTools > LobbyRedesign (ModuleScript) | The new lobby from the reference picture. `build()` makes a review copy 250 studs to the side, `swap()` puts it in place (the old lobby is kept in ServerStorage > OldLobby_Backup), `restore()` undoes the swap. Never runs during play. |
| `ServerStorage/MapTools/UniformGalleryBuilder.lua` | ServerStorage > MapTools > UniformGalleryBuilder (ModuleScript) | Builds the Uniform Gallery on the lobby's left wall: 4 bays, 8 display characters, one "Preview & Wear" prompt each. Old display kept in ServerStorage > Backups. Never runs during play. |
| `ServerStorage/MapTools/RealisticMaterials.lua` | ServerStorage > MapTools > RealisticMaterials (ModuleScript) | One-time map tool, already run: real-looking materials (plaster, wood trim, metal, glass, tiles, shingles) and the fix for surfaces that blinked when you walked past. `restore()` undoes it. Never runs during play. |
| `ReplicatedStorage/Patintero/PatinteroConfig.lua` | ReplicatedStorage > Patintero > PatinteroConfig (ModuleScript) | All the numbers for Patintero Dash: players, half length, tag distance, points, the field and guard lines. The folder also holds the `PatMessage` RemoteEvent. |
| `ServerScriptService/PatinteroServer.server.lua` | ServerScriptService > PatinteroServer (Script) | The Patintero Dash referee on the covered court: join pad, Blue vs Gold teams, two halves, guards locked to their lines, tags, trips home, scoreboard, "Dash Points", Studio practice bots. |
| `StarterPlayer/StarterPlayerScripts/PatinteroClient.client.lua` | StarterPlayer > StarterPlayerScripts > PatinteroClient (LocalScript) | Patintero Dash screens (status bar, team and job badge, big messages) and keeps a guard on their line. |
| `ServerStorage/MapTools/PatinteroField.lua` | ServerStorage > MapTools > PatinteroField (ModuleScript) | One-time map tool, already run: painted the Patintero field, join pad and scoreboard on the court, plus the GameplayMarkers > Patintero join box. `remove()` takes it away. |
| `ServerStorage/MapTools/CampusTrees.lua` | ServerStorage > MapTools > CampusTrees (ModuleScript) | One-time map tool, already run: our own part-built tropical trees (rain tree in a round concrete planter, mango, coconut palm), santan, ferns, ti plants, groundcover and fallen leaves. `buildCourtyard()` made Workspace > School > Gardens and moved the old courtyard trees to ServerStorage > Backups > OriginalTrees; `replaceCampus()` then swapped every other old tree and bush on campus for lighter versions (ShadeTree to mango, PalmTree to coconut palm, Bush to santan), turning or shrinking each one so it doesn't poke into buildings. `restoreCourtyard()` puts all the old ones back. Never runs during play. |
| `ReplicatedStorage/UniformGallery/OutfitCatalog.lua` | ReplicatedStorage > UniformGallery > OutfitCatalog (ModuleScript) | The list of wearable uniforms. Put uploaded clothing image ids here (`ShirtTemplate` / `PantsTemplate`). 0 = not uploaded yet. |
| `ServerScriptService/UniformGalleryServer.server.lua` | ServerScriptService > UniformGalleryServer (Script) | Checks each request, dresses only the player who asked, Restore My Outfit, cooldown, keeps the uniform after respawning. |
| `StarterPlayer/StarterPlayerScripts/UniformGalleryClient.client.lua` | StarterPlayer > StarterPlayerScripts > UniformGalleryClient (LocalScript) | The preview window with Wear Uniform / Restore My Outfit / Cancel, for mouse, touch and controller. |

| `ReplicatedStorage/HallwayTag/TagConfig.lua` | ReplicatedStorage > HallwayTag > TagConfig (ModuleScript) | All the numbers for Locker Hide & Seek: players needed (5-10), countdown, hide time, search time, Guard tries, points. |
| `ServerScriptService/HallwayTagServer.server.lua` | ServerScriptService > HallwayTagServer (Script) | The hide-and-seek referee: waiting area, 5-second countdown, picks a random Guard, locker doors and Hide/Open prompts, one try per student, EXIT escape, winners, points. |
| `StarterPlayer/StarterPlayerScripts/HallwayTagClient.client.lua` | StarterPlayer > StarterPlayerScripts > HallwayTagClient (LocalScript) | The game screens: status bar with time, role badge, big messages, Guard blindfold, "Sneak out" button and the peek view from inside a locker. |

ReplicatedStorage > HallwayTag also holds two RemoteEvents: `TagMessage` (big messages) and `TagAction` (the "Sneak out" button).
The green EXIT pad is Workspace > School > Hallway > TagLane > ExitPad, and its invisible box is GameplayMarkers > HallwayTag > TagExitZone.
The older Hall Monitor freeze-tag scripts are kept (turned off) in ServerStorage > Backups > HallMonitorTag_v1, and in this repo's history.

ReplicatedStorage > UniformGallery also holds two empty helpers the scripts need: a RemoteFunction
named `RequestOutfit` and a RemoteEvent named `OutfitNotice`.

The clothing pictures to upload are in `../clothing-templates/` (one `_Shirt.png` and one `_Pants.png` per outfit).

### Swapping in the new lobby

In Studio open View > Command Bar, paste one line, press Enter:

```lua
require(game.ServerStorage.MapTools.LobbyRedesign:Clone()).swap()     -- new lobby in
require(game.ServerStorage.MapTools.LobbyRedesign:Clone()).restore()  -- old lobby back
```

## How to restore a script

1. In Studio, find the script in the Explorer (or create a new one with the same name and type).
2. Open it, select all the text, and delete it.
3. Open the matching `.lua` file here on GitHub, click the copy button, and paste it into Studio.

The map itself (all the parts) is saved by Roblox, not here. Older saves of the map are in the
Roblox Creator Dashboard: open your game, then the place, then Version History.
