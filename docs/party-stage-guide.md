# Party Stage

Added 2026-12-08 (place version 29).

## What it is
The batchmates' party corner on the grass lot between the covered basketball court and the east classroom building:
- A stage with a **"WELCOME HOME, BATCHMATES!"** tarp, balloons, a DJ table ("DJ Batchmate") and two speaker stacks. You can walk up the steps on both front corners.
- A lighting truss with 6 colored party lights and a mirror ball.
- A light-up **dance floor** (5 x 6 tiles) that changes patterns: checkerboard, rainbow wave, rings and confetti.
- **Banderitas** (party flags) on strings from two poles to the truss.
- **Party music** plays when you're there. The Music: On / Off button turns it off.
- A **Dances** button shows up on the dance floor and the stage. It opens a list of 48 dances and moves (Floss, Line Dance, Cha Cha, Samba, Shuffle, Break Dance, Robot and more). Pick one, press **Random** for a surprise, or **Stop**. Walking also stops the dance. (Place v31.) Older blocky R6 avatars get the 3 classic dances.

## Where things are
- Build script: `ServerStorage.MapTools.PartyStage` (`run()` builds it, `undo()` removes it). It also moved one coconut palm 6 studs back so its leaves don't poke through the tarp; `undo()` puts it back.
- Built model: `Workspace.School.PartyStage`.
- Lights, dance floor colors and the Dance button: `StarterPlayerScripts.PartyStageClient`.
- Music: the "Party" zone in `StarterPlayerScripts.LobbyMusicClient` (APM Music tracks "The Vibe Is Right Tonight" and "Beyond Your Limit", Roblox-licensed).
- Dances are Roblox's own emote animations (all made by the Roblox account, so any game may play them). The list is `DANCES` in PartyStageClient. The ids were found in Studio with `AvatarEditorService:SearchCatalog` (Emote, creator Roblox) and `InsertService:LoadAsset` on each emote to read its Animation id.
