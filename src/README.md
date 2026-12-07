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
| `ReplicatedStorage/UniformGallery/OutfitCatalog.lua` | ReplicatedStorage > UniformGallery > OutfitCatalog (ModuleScript) | The list of wearable uniforms. Put uploaded clothing image ids here (`ShirtTemplate` / `PantsTemplate`). 0 = not uploaded yet. |
| `ServerScriptService/UniformGalleryServer.server.lua` | ServerScriptService > UniformGalleryServer (Script) | Checks each request, dresses only the player who asked, Restore My Outfit, cooldown, keeps the uniform after respawning. |
| `StarterPlayer/StarterPlayerScripts/UniformGalleryClient.client.lua` | StarterPlayer > StarterPlayerScripts > UniformGalleryClient (LocalScript) | The preview window with Wear Uniform / Restore My Outfit / Cancel, for mouse, touch and controller. |

| `ReplicatedStorage/HallwayTag/TagConfig.lua` | ReplicatedStorage > HallwayTag > TagConfig (ModuleScript) | All the numbers for Hall Monitor tag: round time, speeds, points, players needed. |
| `ServerScriptService/HallwayTagServer.server.lua` | ServerScriptService > HallwayTagServer (Script) | The tag referee: waiting area, countdown, picks the Hall Monitor, tagging, high-five rescue, bell, winners, points. |
| `StarterPlayer/StarterPlayerScripts/HallwayTagClient.client.lua` | StarterPlayer > StarterPlayerScripts > HallwayTagClient (LocalScript) | The tag screens: status bar with time, your role badge, big messages. |

ReplicatedStorage > HallwayTag also holds a RemoteEvent named `TagMessage`.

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
