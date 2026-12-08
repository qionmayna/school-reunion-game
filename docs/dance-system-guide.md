# Dance System

Rebuilt 8 December 2026 (place version 49). It replaces the old Dances list in PartyStageClient.

## Why there were only 27 dances before
The old list was a fixed list typed into `PartyStageClient`. In place v32 the poses were taken out, which left 27. Nothing was failing to load. Place v48 added 16 dances and 30 poses to that list. Now every dance lives in one catalog file, and the menu counts come from that file.

## What players get
- **💃 Dance** button at the party corner (dance floor and stage). On a computer, **G** opens it; on a controller, **Y** opens it and **B** closes it.
- The menu sits on the right side so you can still see your avatar. On phones it sits at the top right, above the jump button, and the Run/Slide buttons hide while it is open.
- **Search** box, **🎲 Random** (picks from the list you are looking at), and **filters**: All, ★ Favorites, 🕘 Recent, ✨ New, Party, Hip-Hop, Pop, Shuffle, Classic, Chill, Funny, 👯 Together, 🙋 Poses, 🔗 Sync.
- **☆ star** on each row adds a favorite (up to 40). Favorites and the last 12 dances you used are saved between visits.
- **Now dancing bar** in the menu: the dance name, a **speed control** (0.5x to 1.5x in steps of 0.25) and a big red **■ Stop**. The dance you are doing is highlighted in gold.
- A small **Now dancing** pill above the Dance button, with its own ■ stop button.
- Walking, jumping, falling, sitting, dying, respawning or leaving the party corner stops the dance. Your normal walk and jump animations come back right away.
- One dance at a time: the old one fades out while the new one fades in (0.25 seconds).
- Other players see your dance, because it plays on your own avatar.

## Sync Dance (optional)
Open **🔗 Sync** to see batchmates within 40 studs who are dancing. Tap **Join** to do the same dance at the same speed and the same beat. Nobody is ever pulled in: only the person who taps Join joins.
- If the leader changes the dance or the speed, you follow.
- **Leave** ends the sync, and you keep dancing on your own. Moving or pressing Stop also ends it.
- If the leader stops or leaves the game, the sync ends and you see a message.
- Joining someone who is following another player joins the leader instead.
- While synced, the speed follows the leader.

## The collection (all checked 8 Dec 2026)
| | Count |
|---|---|
| Dances for normal (R15) avatars | 43 |
| Poses and gestures (R15) | 30 |
| Dances for older blocky (R6) avatars | 3 |
| **Total animations** | **76** (no repeats) |

All 76 are Roblox's own emote animations (creator Roblox), so any game may play them. They cover every Roblox-made emote that the Avatar Shop search found (66 emotes), plus Roblox's built-in dances and gestures. Each one loaded in Studio with no errors, and no animation ID is used twice.

**Dances by category**
- **Party (9):** Party Dance, Block Partier, Around Town, Fast Hands, Rock On, Celebrate, Jumping Cheer, Stadium, Louder
- **Hip-Hop (6):** Hip Hop, Break Dance, Top Rock, Robot, Swish, Fancy Feet
- **Pop (7):** Groove, Floss, Side to Side, Idol, Fashionable, Air Dance, Keeping Time
- **Shuffle (3):** Shuffle, Line Dance, Jumping Jacks
- **Classic (4):** Cha Cha, Samba, Twirl, Swan Dance
- **Chill (5):** Flowing Breeze, Quiet Waves, Dolphin Dance, Tilt, Sneaky
- **Funny (9):** Baby Dance, Dorky Dance, Monkey, Zombie, Bodybuilder, Godlike, Dizzy, Happy, Applaud

**👯 Together** marks dances that look good when a group does them in sync: Party Dance, Block Partier, Hip Hop, Groove, Floss, Side to Side, Shuffle, Line Dance, Jumping Jacks, Cha Cha, Samba. Sync Dance works with every dance, not just these.

**✨ New** shows what was added in the newest place version (v48), using the dates saved in the catalog.

### Why not 60 dances yet
Roblox has made only these emotes. Dances made by other creators (the ones you buy in the Avatar Shop) can't be played in our game unless the player owns them. Some games show them anyway, but Roblox does not promise that this works, so they were not added. To pass 60 dances, about **17 more** are needed, from one of these:
1. **Make your own** in Studio: Avatar tab > Animation Editor, animate an R15 dummy, then Publish to Roblox. Animations you upload yourself always work in your own game.
2. **Buy an animation pack** whose license allows use in your game, and upload the animations to your own account (or the group that owns the game).
3. Ask a friend who animates to make some and share them with your account.

## Files
| File | What it does |
|---|---|
| `ReplicatedStorage.Dance.DanceCatalog` (ModuleScript) | The one list of every dance: Id, name, animation ID, category, rig (R15/R6), loop, normal speed, Partner (Together), date added, place version, verified, verified date, source. It also holds the speed range and the party area. |
| `ServerScriptService.DanceServer` (Script) | Checks every request: the dance must be in the catalog and verified, match your avatar type, be in the party area, at an allowed speed, and you can't send more than 10 requests every 4 seconds. Tracks who dances what, runs Sync Dance, saves favorites and recent (DataStore `HallwayLegends_Dance_v1`). |
| `ReplicatedStorage.Dance.DanceRemote` (RemoteEvent) | Made by DanceServer when the game starts. |
| `StarterPlayerScripts.DanceClient` (LocalScript) | The menu, the playback and the Sync list. |

Player attributes (set by the server): `DanceId` (catalog Id, empty = not dancing), `DanceStart`, `DanceSpeed`, `DanceSync` (the leader's UserId, 0 = none).

## How to add a dance
1. Get an animation you are allowed to use (see above) and copy its ID.
2. Open `ReplicatedStorage.Dance.DanceCatalog` and add one line in the right category, for example:
   `add("Tinikling Step", 1234567890, "Classic", newer({ Added = "2027-01-15", AddedIn = 52 }))`
   - Use `newer({ ..., Partner = true })` if it looks good as a group dance.
   - Poses go in the poses list at the bottom.
   - For an R6-only animation, add `Rig = "R6"`.
3. Playtest: stand on the dance floor, open the menu, look under **✨ New**, and play it. If it doesn't load, the menu says so after 4 seconds. Leave it out, or set `Verified = false` so it stays hidden.
4. The menu count and the New filter update by themselves.

The catalog stops with an error if two dances get the same name (Id), so repeats can't sneak in.

## Avatar types
The game currently uses R15 avatars. Players with the older blocky R6 type see the 3 classic R6 dances and a message explaining why. Roblox emotes are made for R15, so they can't play on R6.
