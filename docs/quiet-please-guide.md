# Quiet Please! (library sneaking game)

Added 2026-12-07 (place version 21). Works like Red Light, Green Light.

## How to play
1. Go to the **library** and stand on the green **QUIET PLEASE** mat (front-left corner, next to the door). After a 5-second countdown the round starts and you appear at the door.
2. **Mrs. Dela Cruz, the Librarian** walks around reading. The banner at the top turns **green: "She's reading... SNEAK!"**. Move now!
3. She says **"Hmm...?"** (yellow banner), then turns to look (red banner, **"FREEZE!"**). If she sees you moving, you go back to the door and drop your book.
4. Glowing books on the shelves have a number above them (blue **1** point, gold **3** points). Hold **E** to grab one, then carry it to the **BOOK RETURN** cart by the door.
5. Running close behind her is noisy, so she turns early. Hold **C** (or tap the **Tiptoe** button on phones) to tiptoe.
6. A round lasts 2 minutes. You can join a running round by stepping on the mat. Leaving the library takes you out of the round.
7. The player with the most points wins. You need at least 5 points to win.

## Titles
| Title | How to earn |
|---|---|
| Bookworm | Return 15 points of books (gold books count 3) |
| Library Ninja | Win 3 rounds |

## Where things are
- `ReplicatedStorage.QuietPlease`: `QuietConfig` (all the numbers and words, safe to change) and `QuietEvent` (RemoteEvent).
- `ServerScriptService.QuietPleaseServer`: the Librarian, books, catching, rounds and scores. It reports `BooksReturned` and `QuietWins` to `ServerStorage.LegendsAward`, and adds a "Books" column to the player list.
- `StarterPlayerScripts.QuietPleaseClient`: the banner, countdown, tiptoe and results screen.
- `ServerStorage.MapTools.QuietPleaseBuilder`: built `Workspace.School.Library.QuietPlease` (mat, rules board, return cart, door spot, Librarian start and walking route) and `GameplayMarkers.QuietPlease.JoinZone`. `undo()` removes them.
- The Librarian is created by the server when the game starts, so you won't see her in Edit mode.
- Sounds (`QuietConfig.SOUNDS`): page turn when she starts reading, a sneaky sting for "Hmm...?", a whistle when she catches someone, a jingle when you return a book. All are Roblox licensed sound effects (ProSoundEffects / APM Music) from the Creator Store.
- `ServerStorage.MapTools.LibraryDecor` (already run, place v22): book spine stripes (children of each Book), shelf category plaques, and `Library.Decor` (circulation desk, card catalog, reading lamps, globe, posters, clock, bulletin board, book stacks). `undo()` removes them.
- Chairs at the reading tables were turned to face the table, and bean bag seats now face the coffee table and sit a little higher (original CFrame saved in the `OrigCFrame` attribute).

## Lobby and canteen sound
`StarterPlayerScripts.LobbyMusicClient` plays background sound in two zones and fades it in and out:
- Lobby: "Sunny Side" and "Sunshine Strum" (verified DistrokidOfficial uploads that Roblox licenses for use in experiences).
- Canteen: "Day Off" (APM Music) played softly, plus a dining-room chatter and plates loop (ProSoundEffects, id 9119445848).
The "♪ Music: On/Off" button under My Locker shows in both zones and turns all of it off for you.

## Realistic look (place v24)
- `Lighting.LightingStyle` = Realistic (Roblox's new name for the old "Future" Technology setting; `PrioritizeLightingQuality` is on). Terrain decoration (animated grass) was already on.
- `ServerStorage.MapTools.HallwayUpgrade` (already run) restyled the Hallway of Legends: real ceiling with tile grid and warm light panels (the skylight and beams are kept in `ServerStorage.MapBackup.Hallway`), cream walls, plum wainscot and chair rail, dark wood trims and door frames, granite (terrazzo-look) floor, softer tag-lane colors, locker caps/kick plates/hinges/seams, and the `Hallway.Upgrade` details (clocks, bulletin boards, fire extinguishers, Nabubulok / Di-Nabubulok bins, Bawal Tumakbo and Bawal Mag-ingay signs, class schedule, honor roll, welcome banner, exit signs, Philippine flag, 2 ceiling fans). It also shortened the neighbouring roofs' low edge so they no longer poke into the hallway.
- `undo()` puts everything back exactly as before.
- `StarterPlayerScripts.AmbientMotionClient` spins any Model tagged `SpinFan` on each player's screen.

## Rest of the school (place v25)
`ServerStorage.MapTools.CampusUpgrade` (already run; `undo()` puts everything back):
- Calmer colors everywhere except the hallway and gardens: bright purple trims, baseboards and pillar caps are now dark plum; roofs are terracotta, muted green and slate blue; the court roof is galvanized metal; front fence posts are real brick; canteen benches are wood.
- Ceiling lamps in the classrooms, library and canteen are warm and softer, with a glow under each panel (lobby lights were already tuned and were left alone).
- Both classrooms (`Classroom A/B.Upgrade`): chalkboard writing ("Welcome back, Batch!"), chalk tray with chalk and eraser, Philippine flag, wall clock and Panatang Makabayan above the board, teacher's chair, books, mug, apple, papers and name plate (Ma'am Santos / Sir Reyes), Class Officers bulletin board, open book cabinet, Clean As You Go and Vowels signs, Nabubulok / Di-Nabubulok bins, 2 ceiling fans each. Classroom floors are softer tile colors.
- Outdoors (`FrontYard.OutdoorUpgrade`): 6 park benches under the mango trees (players can sit), outdoor bins, and warmer street lamp light.

## Canteen NPCs (place v23)
`ServerScriptService.CanteenNPCServer` builds `Cafeteria.CanteenNPCs` when the game starts:
- Ate Nena and Manang Lorna stand behind the food counter on a low wooden step, wearing a hairnet and apron. Press **E (Talk)** near them and they say a Taglish line and wave.
- 10 batchmates in white uniform tops sit at the tables (at most 3 per table, random seats each server), and speech bubbles pop up every 4 to 8 seconds.
- NPCs can't be pushed and don't block players (their parts don't collide).
- All 48 canteen seats were turned to face their table (original CFrame saved in the `OrigCFrame` attribute).
Names, lines and the number of seated batchmates are at the top of the script.
