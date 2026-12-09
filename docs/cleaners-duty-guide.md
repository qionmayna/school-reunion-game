# Cleaners' Duty (v58)

A co-op chore game in **Room 103** of the back school building (ground floor, door at x 27).

## How it plays
1. Press **E** at the *Cleaners of the Day* board (inside, right of the door). Everyone in the room gets a **walis tingting**.
2. 2 minutes to clean together (hold E):
   - **Sweep** 10 piles of paper, wrappers, leaves and dust
   - **Wipe** the 5 dirty jalousie windows
   - **Fix** 8 messy or knocked-over arm chairs
3. **Ma'am Rosa** (class adviser) walks in when time is up or everything is clean:
   - 100% = 3 stars, 80%+ = 2 stars (pass), less = 1 star (fail)
4. Passing gives every helper the stat CleanDuties (title **Cleaner of the Year** at 3, and the **Cleaners** Muse & Escort daily task). Every chore adds ChoresDone.

## Pieces
- ServerStorage.MapTools.CleanersRoom run()/undo(): jalousie windows (old glass hidden, attr CR_OrigT), cleaning corner, board, door sign, CleanersZone, MaamPath1-3. Already run.
- ServerScriptService.CleanersDutyServer: the game. State in ReplicatedStorage.Cleaners attributes (Phase Idle/Ready/Cleaning/Check/Cooldown, EndsAt, Swept/Wiped/Fixed + goals), CleanersEvent for messages.
- StarterPlayerScripts.CleanersDutyClient: chore card, messages, verdict with stars.
- ClassroomDoors now also opens for parts tagged DoorOpener (Ma'am).
- Dev hook ServerStorage.CleanersDev: Invoke("Start", player), ("Do", player, n), ("TimeUp"). Dev panel teleport "Cleaners' Duty".
