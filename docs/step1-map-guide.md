# Step 1 Map Guide: School Reunion: Hallway Legends

_Last updated: Monday 7 December 2026. Studio place version 4 ("Step 1 polish")._

This guide describes the map that is already built in your Studio place. Nothing here needs to be rebuilt.

## 1. Assessment of the concept art

The concept art is a cutaway picture: the roofs are removed so you can see inside. In the real game every building is complete. Here is what changed so it plays well:

| In the picture | In the game | Why |
|---|---|---|
| Rooms with no roofs | Full buildings with colored pitched roofs and white ceilings inside | Looks right from the outside, and the camera stays inside the room |
| Small doorways | All doorways are 6 to 10 studs wide (an avatar is about 2 wide) | Two players can pass each other while chasing |
| Lobby opens straight into the hallway | Two doorways on either side of the crest wall, with a waiting area just inside | Tag happens away from the spawn, so new players don't land in a chase |
| Short straight hallway | A 120-stud hallway with loops through the cafeteria (2 doors) and an exit to the court | Gives chasers and runners corners and escape routes |
| Painted backdrop buildings | 4 simple two-storey buildings behind the campus, decoration only | Makes the campus feel full without many parts |
| Many tiny details | Simple blocks, built-in materials, small parts don't cast shadows | Runs well on phones |

## 2. Layout and sizes (studs)

Doors use a standard size: 9 studs tall, at least 6 wide. Walls are 14 studs tall, so the camera has room above an avatar (about 5 studs tall).

| Area | Size (W x D) | Position (x, z) | Connects to |
|---|---|---|---|
| Street + front yard | 140 x 31 | z 110 to 141 | Gate (20 wide) to the lobby |
| Lobby | 60 x 50 | x -30..30, z 60..110 | Gate (20-wide entrance), hallway (two 6.4-wide doorways) |
| Hallway (tag) | 20 x 120 | x -10..10, z -60..60 | Lobby, cafeteria (2 doors), library, 2 classrooms, court |
| Cafeteria | 60 x 80 | x -70..-10, z -40..40 | Hallway (doors at z 0 and z 30) |
| Library | 50 x 60 | x 10..60, z 0..60 | Hallway (8-wide door) |
| Classroom A (100 stars) | 40 x 30 | x 10..50, z -30..0 | Hallway (locked door) |
| Classroom B (250 stars) | 40 x 30 | x 10..50, z -60..-30 | Hallway (locked door) |
| Covered court | 90 x 60 | x -45..45, z -150..-90 | Path from the back of the hallway |

```
              [ background buildings ]
          +--------------------------------+
          |      COVERED COURT (orange)    |
          +---------------+----------------+
                          | path
 +-----------+  +---------+---------+  +-------------+
 |           |==| HALLWAY | (tag)   |==| CLASSROOM B |
 | CAFETERIA |  |         |         |==| CLASSROOM A |
 |           |==|         |         |==|   LIBRARY   |
 +-----------+  |  waiting area     |  |             |
                +---+-----+-----+---+--+-------------+
                    |   LOBBY       |
                    | spawn, desk,  |
                    | uniforms,     |
                    | yearbook,     |
                    | daily reward, |
                    | Guardian      |
                    +-------+-------+
                          GATE
                         STREET
```

## 3. Explorer hierarchy

```
Workspace
├── Baseplate                      (grass)
├── School                         (everything you can SEE: decoration)
│   ├── Street
│   ├── FrontYard
│   │   └── FrontGate
│   ├── Lobby
│   │   ├── SpawnLocation
│   │   ├── FrontDesk
│   │   ├── CampusDirectory
│   │   ├── UniformPicker          (Mannequin1-3, each has an OutfitId attribute)
│   │   ├── YearbookWall
│   │   ├── DailyRewardKiosk
│   │   └── GuardianPost
│   │       └── Guardian           (placeholder statue, Role = "Guardian")
│   ├── Hallway
│   │   ├── TagLane                (TagTimerBoard > TimerLabel, TagScoreboard > ScoreLabel)
│   │   └── Lockers
│   ├── Cafeteria                  (Tables with 48 CafeSeat seats, Kitchen)
│   ├── Library                    (Bookshelves, ReadingTables, CozyCorner: 12 reading seats)
│   ├── Classrooms
│   │   ├── Classroom A            (LockedDoor, UnlockCost = 100)
│   │   └── Classroom B            (LockedDoor, UnlockCost = 250)
│   ├── Court
│   └── Campus                     (background buildings, trees, bushes, lamps)
└── GameplayMarkers                (INVISIBLE boxes for future systems, no behavior yet)
    ├── SpawnArea, LobbyGatherArea
    ├── UniformStations            (3 stations, each with a switched-off "Wear uniform" prompt)
    ├── HallwayTag                 (TagPlayArea, TagWaitingArea)
    ├── GuardianZone
    ├── YearbookStation, DailyRewardStation   (switched-off prompts)
    ├── ClassroomDoors             (door spots with Room + UnlockCost, switched-off "Unlock" prompts)
    └── CourtEventSpace

ServerStorage
├── MapBuilder                     (ModuleScript: our building toolbox)
└── MapTools
    └── Step1Polish                (ModuleScript: the one-time Step 1 upgrade)
```

**Decoration vs. working features:** everything under `School` is decoration. `GameplayMarkers` and the tags are where Step 2 and Step 3 scripts will plug in. The only parts that already "work" are the seats (Roblox handles sitting) and the solid locked doors.

**Tags** (CollectionService) you'll use later: `CafeteriaSeat`, `ReadingSeat`, `ReadingCorner`, `LockedClassroomDoor`.

## 4. The scripts and where they live

| Script | Where | Runs during play? | What it does, in plain words |
|---|---|---|---|
| MapBuilder | ServerStorage (ModuleScript) | No | A recipe book. Each function builds one kind of thing: `wall` (with door gaps and windows), `gableRoof`, `sign`, `palm`, `bookshelf`... The map was made by calling these recipes with sizes and positions. |
| Step1Polish | ServerStorage > MapTools (ModuleScript) | No | A one-time upgrade that was run from Studio. It widened the doorways, added the directory, uniforms, Guardian, seats, tag waiting area, and markers, then turned off shadows on tiny parts. |

Both are ModuleScripts in ServerStorage, so they never run by themselves and players can't see them. They're kept so you can read and learn from them. Backups are in this repo under `src/`.

**Trying a recipe yourself** (in Studio: View > Command Bar, paste, press Enter):

```lua
local B = require(game.ServerStorage.MapBuilder:Clone())
B.palm(workspace, 0, 120)   -- plants a palm tree in the front yard
```

Press Ctrl+Z if you don't want to keep it.

## 5. Studio checklist

Press **Play** (F5), then check:

- [ ] You spawn on the glowing pad in the lobby.
- [ ] You can walk out the gate to the street and back in.
- [ ] Both lobby doorways (marked "HALLWAY TAG") lead into the hallway.
- [ ] From the hallway you can enter the cafeteria by either door, the library, and the court.
- [ ] The two classroom doors stop you (they're locked until Step 3).
- [ ] Walking onto a cafeteria bench or a library chair or bean bag sits you down. Press Space to stand up.
- [ ] You can't walk through walls, desks or shelves. You can walk through flowers and signs.
- [ ] The Output window shows no red errors from the game. Errors from plugins like "Magic Wand" aren't from your game.
- [ ] Press **Stop**, then **File > Save to Roblox**.

I ran this walk-through with a test character on 7 December 2026, and every item passed.

## School wall (added 8 December 2026, place version 39)

One wall now goes all the way around the campus, in the same style as the old front fence: cream low wall, black bars, brick posts.
- It runs from x -166 to 166 and from z -218 (behind the back building) to the street at z 141. Every building, the court, the party stage and the gardens are inside.
- The front gate (x -11 to 11) stays open.
- An invisible, taller wall stands on the same line, so nobody can jump over.
- The old front-yard side fences (at x -75 and x 65) would have been in the middle of the campus. They were moved to `ServerStorage.MapBackup.FrontYardSideFences`.
- Built by `ServerStorage.MapTools.PerimeterWall`. To change it, run `undo()` and then `run()` in the Command Bar.

## Classrooms in the yellow back building (added 8 December 2026, place version 42)

The yellow two-floor building behind the court is no longer a solid block. You can walk into its classrooms.
- **10 classrooms:** Rooms 101-105 downstairs and 201-205 upstairs (go up the stairs in the white entrance tower). Each one has a chalkboard ("Welcome back, Batchmates!"), a teacher's desk and chair, rows of arm chairs you can sit on, ceiling lamps, ceiling fans, a clock, a bulletin board and the room name.
- **Doors open by themselves** when you walk up to them and close again after you leave. The script is `ServerScriptService.ClassroomDoors`. It moves every door tagged `ClassroomDoor`.
- **Grills on both ends of the corridors:** a low yellow wall with a maroon top and black steel window grills, on both floors and at both ends of the building. An invisible wall behind each grill stops players from slipping through.
- The part behind the white tower (x -12.5 to 13.5) stays solid.
- Built by `ServerStorage.MapTools.BackBuildingInteriors`. `undo()` puts the old solid block and door frames back (they are kept in `ServerStorage.MapBackup.BackBuilding_Interiors`). `run()` builds everything again.

## Pro covered court (added 8 December 2026, place version 44)

The basketball court now looks like a real Filipino covered court.
- **Floor:** refinished wood with full basketball lines: maroon keys, free-throw circles, 3-point lines, the center circle with the "HL" logo, and a teal sports surface around it.
- **Hoops:** padded bases, steel arms, glass backboards, orange rims, white nets and a "24" shot clock on top.
- **Roof:** a tall blue arched roof with 2 skylights, white steel trusses, 14 blue columns with padding, and 15 hanging LED lights.
- **Center scoreboard:** a 4-sided "REUNION CUP" scoreboard hangs over the middle.
- **Seats:** 2 blocks of bleachers (you can sit on the wooden seats), 2 team benches, and an official's table. There's also a ball rack and water jugs.
- **Banners:** championship and batch banners on both sides, a "HALLWAY LEGENDS COVERED COURT" sign at the entrance and a "WELCOME BACK, BATCHMATES!" banner at the far end.
- Patintero Dash (lines, join pad, scoreboard) is unchanged.
- Built by `ServerStorage.MapTools.CourtRedesign`. `undo()` puts the old court back (kept in `ServerStorage.MapBackup.Court_Original`). `run()` builds it again.

## 6. What comes next (not built yet)

Step 2: hallway tag rounds (timer + scoreboard), Guardian behavior, uniform picking, reading points.
Step 3: saved points and levels, yearbook pages, classroom unlocks, badges, daily reward.
