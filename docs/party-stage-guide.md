# Party Stage

Added 2026-12-08 (place version 29).

## What it is
The batchmates' party corner on the grass lot between the covered basketball court and the east classroom building:
- A stage with a **"WELCOME HOME, BATCHMATES!"** tarp, balloons, a DJ table ("DJ Batchmate") and two speaker stacks. You can walk up the steps on both front corners.
- A lighting truss with 6 colored party lights and a mirror ball.
- A light-up **dance floor** (5 x 6 tiles) that changes patterns: checkerboard, rainbow wave, rings and confetti.
- **Banderitas** (party flags) on strings from two poles to the truss.
- **DJ Batchmate booth** (place v32): walk up to the DJ table and press **E** ("Pick a Song"). A song list opens; tap a song and everyone at the party hears it, starting at the same moment. A sign above the table shows the song and who picked it. Each player can pick once every 8 seconds. When a song ends, the next one starts by itself. The Music: On / Off button still mutes it just for you.
- A **Dances** button shows up on the dance floor and the stage. It opens a side list of 27 real looping dances (Party Dance, Groove, Hip Hop, Floss, Line Dance, Cha Cha, Samba, Shuffle, Break Dance, Robot and more). Pick one, press **Random** for a surprise, or **Stop**. Walking also stops the dance. The list sits on the right so you can watch yourself dance. Older blocky R6 avatars get the 3 classic dances. (Place v32: poses and short gestures were removed, only real dances are left.)

## About the songs
Famous radio hits (OPM or international trending songs) are copyrighted, and Roblox doesn't allow them in games. So the DJ list uses songs that Roblox licenses for every game: tracks by independent artists (many Filipino) uploaded by the verified **DistrokidOfficial** account, plus a few **APMOfficial** party tracks. There are 22 songs: budots, Bisaya, Hiligaynon, Ilokano, Pinoy pop, "Bahay Kubo", two trending funk tracks and party tracks.
To add a song, find free audio by DistrokidOfficial or APMOfficial in the Creator Store and add `{ Name, Tag, Id, Length }` to `ReplicatedStorage.PartySongs`.

## Where things are
- Build script: `ServerStorage.MapTools.PartyStage` (`run()` builds it, `undo()` removes it). It also moved one coconut palm 6 studs back so its leaves don't poke through the tarp; `undo()` puts it back.
- Built model: `Workspace.School.PartyStage`.
- Lights, dance floor colors and the Dance button: `StarterPlayerScripts.PartyStageClient`.
- DJ booth: `ServerScriptService.PartyDJServer` (prompt, sign, song picks, next song) and the song list `ReplicatedStorage.PartySongs`. The DJ panel is in PartyStageClient.
- Music: the "Party" zone in `StarterPlayerScripts.LobbyMusicClient` plays the DJ's song, jumping to the same spot as everyone else.
- Dances are Roblox's own emote animations (all made by the Roblox account, so any game may play them). The list is `DANCES` in PartyStageClient. The ids were found in Studio with `AvatarEditorService:SearchCatalog` (Emote, creator Roblox) and `InsertService:LoadAsset` on each emote to read its Animation id.
