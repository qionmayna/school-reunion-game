# Dev Panel

Added 2026-12-08 (place version 37).

A testing panel that only the game's owner can open. Press the **🛠 Dev** button on the left side of the screen (under the Music button).

## Who can open it
- Qionmayna's account (user id 10798182966), listed in `DEV_USER_IDS` in `ServerScriptService.DevPanelServer`.
- The owner of the group that owns the game (group 15520147, rank 255).
- Anyone testing in Roblox Studio.

Other players never see the button, and the server checks every button press again, so they can't use it.

## What's inside
- **INFO:** where you are, how many titles you have, whether the DJ booth is unlocked, number of players and the place version.
- **TELEPORT:** Lobby, Photobooth, Hallway, Canteen, Library, Classrooms, Gardens, Court / Patintero, Party Stage, DJ Booth, School Entrance, School 2nd Floor.
- **MOVE:** walk speed 16 / 32 / 64 and **Fly** (Space = up, Shift = down). Respawning turns Fly off.
- **TITLES:** *Give all titles* or *Reset titles*. Reset clears your titles AND the progress behind them, so you must tap it twice. Both change your real saved progress.
- **DJ BOOTH:** *Unlock* / *Lock* forces the song-picking lock just for you, for this visit. *Normal* goes back to the real rules. *Next song* skips the party song.
- **PLAYER:** Heal, Respawn.

## Files
- `ServerScriptService.DevPanelServer`: who's a dev, and the server buttons (`ReplicatedStorage.DevPanel.Request`).
- `StarterPlayerScripts.DevPanelClient`: the screen, teleports, speed and fly.
- Hooks: `ServerStorage.LegendsDev` (in LegendsServer) for titles, `ServerStorage.PartyDJDev` (in PartyDJServer) for skipping songs, and the player attribute `DJOverride`.

To add a teleport spot, add a line to `TELEPORTS` in DevPanelClient.
