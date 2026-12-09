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

## New building on the west lawn (place v51)
A copy of the north-west building now stands at the south end of the west lawn, between the party tables and the front fence (`Campus.SouthWestBuilding`, centre x -118, z 105, turned to face the party). Two palms were moved aside and the mango tree now stands at (-108, 70). Build or undo it with `ServerStorage.MapTools.WestLawnBuilding`.

## Moved to the west lawn and made bigger (place v50)
The whole party area moved to the open grass between the west fence and the cafeteria, in front of the west building. The old lot by the court is empty grass now (the white east building stays next to the east fence).
- **Stage:** 72 studs wide (was 52), x -156 to -84, with its back to the west building, facing the lawn (south). Wider tarp, 4 big speaker stacks plus 4 small ones, 16 party lights and 4 mirror balls.
- **Dance floor:** 16 x 9 tiles (was 12 x 7), x -152 to -88, z -24 to 12.
- **Tables:** 12 round tables with 48 chairs (was 6 and 24), in two groups with an aisle in the middle, south of the dance floor.
- **Trees:** 3 coconut palms and the mango tree that stood there were moved further south on the lawn. `undo()` puts them back.
- The Dance menu area (`DanceCatalog.AREA_MIN/MAX`), the party music zone (LobbyMusicClient "Party"), the DJ panel area (PartyStageClient) and the Dev panel's Party Stage and DJ Booth teleports all point to the new spot.
- All the numbers are at the top of `ServerStorage.MapTools.PartyStage`. Change them and run `run()` again to move or resize it.
> **Place v49:** the Dance menu was rebuilt (search, filters, favorites, speed, Sync Dance). See [dance-system-guide.md](dance-system-guide.md). The notes below are history.

## 73 dances and poses (place v48)
The Dances list now has two tabs:
- **Dances (43):** the 27 dances from before plus Monkey, Zombie, Jumping Jacks, Bodybuilder, Fashionable, Godlike, Idol, Louder, Stadium, Celebrate, Jumping Cheer, Happy, Sneaky, Dizzy, Applaud and Tilt.
- **Poses (30):** Wave, Hello, High Wave, Jumping Wave, Salute, Curtsy, Point, Point Out, Cheer, Laugh, Haha, Greatest, Hero Landing, Power Blast, Shrug, Agree, Disagree, Confused, Beckon, Get Out, Shy, Sad, Cower, Tantrum, Bored, Sleep, Tree, Fishing, Y and T.
All are Roblox's own emote animations (every one Roblox has made, found with AvatarEditorService:SearchCatalog, creator Roblox), so any game may play them. Each one repeats until you press Stop or walk. Random picks from the tab you are on. Lists: `DANCES` and `POSES` in PartyStageClient.

## The bigger stage (place v46)
The white east classroom building was moved 34 studs east, next to the fence (it now runs from about x 111 to 162; the fence is at x 166). The party corner uses the freed space:
- The stage is now about twice as wide (x 55 to 107, was 24 studs wide, now 52). It has wide stairs in the middle plus the two corner steps, two skirt signs ("BATCH REUNION" and "PARTY NIGHT!"), two LED screens beside the tarp ("SAYAW NA!" and "PARTY TIME!") that glow in the party colors, and 4 speaker stacks.
- The truss has 12 party lights, two mirror balls and a "BATCH REUNION PARTY" banner.
- The dance floor is 12 x 7 tiles (was 5 x 6). The "rings" pattern now starts from the middle of the bigger floor.
- Banderitas hang from 3 poles.
- 6 round **party tables** with balloon centerpieces and 4 chairs each (you can sit) are north of the dance floor.
- The party music zone and the Dances button area were made bigger to match. The Dev panel's Party Stage and DJ Booth teleports point to the new spots.
- `undo()` in the build script also moves the building back.

## Who can pick songs (place v36)
Everyone can open the DJ list and hear the music, but **picking** a song is locked. It unlocks in one of two ways:
1. **Earn 5 Legend Titles** (the starting "Batchmate" title doesn't count). Titles come from playing: photobooth, Patintero, Quiet Please!, exploring the campus, the Uniform Gallery and coming back on 3 days. Tap **★ Titles** to see them.
2. **Own the DJ Pass** (a Game Pass). It works right after buying, no rejoin needed.

Locked players see a box in the DJ list with their title count (for example 3/5) and a DJ Pass button.
- Settings are at the top of `ServerScriptService.PartyDJServer`: `DJ_PASS_ID` (0 = no pass yet, the button says "coming soon") and `TITLES_NEEDED`.
- LegendsServer sets the player attribute `TitlesEarned`; PartyDJServer sets `DJUnlocked`. The server also refuses picks from locked players.

### DJ Pass extra: play your own music ID (place v47)
DJ Pass owners see a **"Type a music ID"** box at the top of the DJ list. They type the number of any Roblox audio and press **▶ Play**, and everyone at the party hears it (the sign and the list show its name and who picked it). When it ends, the next song from the list plays.
- The server checks the ID first: it must be an audio asset, Roblox must let this game play it, and it must be 10 minutes or shorter. If not, the player sees a friendly message (for example "Roblox won't let this song play in our game (it may be private)").
- **Why some IDs won't play:** Roblox only lets a game play audio that is public (like the free Music in the Creator Store) or that the game's owner has permission to use. Most songs other people upload are private, so they can't play in any other game. Famous copyrighted songs are not allowed at all.
- Waits: 20 seconds between songs for one player (3 seconds after a failed try).
- Settings at the top of PartyDJServer: `CUSTOM_COOLDOWN`, `CUSTOM_MAX_LENGTH`, `LOAD_TIMEOUT`.
- Testing before the pass exists: Dev panel > DJ BOOTH > force unlock also turns on the music ID box.
- Shared values in `ReplicatedStorage.PartyDJ`: `CustomId` (0 = a list song is playing), `CustomName`, `CustomLength`, and the RemoteFunction `PlayId`. The player attribute `DJPass` shows the box.

### Making the DJ Pass
1. Go to create.roblox.com, open **Creations**, and pick School Reunion: Hallway Legends.
2. Open **Monetization > Passes** and click **Create a Pass**.
3. Add a picture (up to 512x512), the name "DJ Pass" and a description, then create it.
4. Open the new pass, turn on selling, and set the price in Robux. Save.
5. Copy the pass's number (its ID) and put it in `DJ_PASS_ID`.

## About the songs
Famous radio hits (OPM or international trending songs) are copyrighted, and Roblox doesn't allow them in games. So the DJ list uses songs that Roblox licenses for every game: tracks by independent artists (many Filipino) uploaded by the verified **DistrokidOfficial** account, plus a few **APMOfficial** party tracks. There are 22 songs: budots, Bisaya, Hiligaynon, Ilokano, Pinoy pop, "Bahay Kubo", two trending funk tracks and party tracks.
To add a song, find free audio by DistrokidOfficial or APMOfficial in the Creator Store and add `{ Name, Tag, Id, Length }` to `ReplicatedStorage.PartySongs`.

## Where things are
- Build script: `ServerStorage.MapTools.PartyStage` (`run()` builds it, `undo()` removes it). It also moves two coconut palms 6 studs back so their leaves don't poke through the backdrop, and moves the east building next to the fence; `undo()` puts them all back.
- Built model: `Workspace.School.PartyStage`.
- Lights and dance floor colors: `StarterPlayerScripts.PartyStageClient`. The Dance menu: `StarterPlayerScripts.DanceClient` (see dance-system-guide.md).
- DJ booth: `ServerScriptService.PartyDJServer` (prompt, sign, song picks, next song) and the song list `ReplicatedStorage.PartySongs`. The DJ panel is in PartyStageClient.
- Music: the "Party" zone in `StarterPlayerScripts.LobbyMusicClient` plays the DJ's song, jumping to the same spot as everyone else.
- Dances are Roblox's own emote animations (all made by the Roblox account, so any game may play them). The list is now `ReplicatedStorage.Dance.DanceCatalog`. The ids were found in Studio with `AvatarEditorService:SearchCatalog` (Emote, creator Roblox) and `InsertService:LoadAsset` on each emote to read its Animation id.
