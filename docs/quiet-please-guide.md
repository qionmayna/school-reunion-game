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

## Lobby music
`StarterPlayerScripts.LobbyMusicClient` plays "Sunny Side" and "Sunshine Strum" (Roblox Creator Store, verified DistrokidOfficial uploads that Roblox licenses for use in experiences) while you are in the lobby, fading in and out. The "♪ Music: On/Off" button under My Locker turns it off for you.
