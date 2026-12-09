# Muse & Escort of the Week (place v54)

The pageant lawn sits between the covered court, the yellow back building and
the white east building. Teleport there from the Dev panel ("Pageant Lawn").

## How players use it

1. **Do 1 task of the day.** Every day there are 3 tasks (the same for everyone),
   picked from: Patintero round, return a library book, Memory Check, sign a Slam
   Book page, eat at the canteen, take a photobooth picture, dance 1 minute on the
   party floor. Doing any 1 unlocks today's votes.
2. **Vote at the Ballot Booth** (press E at the ballot box): 1 vote for a Muse and
   1 vote for an Escort per day.
3. **Run for it at the Candidate Wall** (press E): pick Muse or Escort and a motto.
   You can step down anytime (that clears your votes for the week).
4. **Saturday 00:00 Philippine time** the week ends. The top Muse and Escort go on
   the Hall of Fame, get a sash and crown for the next week, and a coronation
   plays with confetti. Votes start from zero.

## Fair play

- No voting for yourself.
- Your vote is saved before it is counted, so leaving and rejoining never gives
  an extra vote.
- Accounts younger than 3 days can't vote (not checked in Studio).
- Mottos come from a list, so there is no free text to filter.

## What is where

| Thing | Where |
|---|---|
| Settings (time zone, reset day, tasks, mottos) | `ReplicatedStorage.Pageant.PageantConfig` |
| Votes, tasks, screens, crown, coronation | `ServerScriptService.PageantServer` |
| The voting screen | `StarterPlayerScripts.PageantClient` |
| The lawn builder | `ServerStorage.MapTools.PageantLawn` (`.run()` / `.undo()`) |

Other games tell the pageant about progress through `ServerStorage.LegendsProgress`
(fired by LegendsServer). Patintero now also reports `DashRounds` and Memory
Check reports `MemoryRounds`, so just playing a round counts.

In Studio all pageant saves use names starting with `Studio_`, so tests never
touch the real game's votes.

## Dev panel buttons

- **Finish task**: unlocks your votes for today.
- **Clear today**: clears your task and votes for today.
- **Crown preview**: shows the Muse sash and crown, then Escort, then off.
- **Coronation FX**: plays the confetti and banner (no votes change).

## Runway walk (v56)
- Candidates press **Walk the Runway** in the *Run for it* tab (or E at the back of the stage).
- Pick a style: Elegant, Cool or Fun (3 poses at the catwalk end + a final pose on stage).
- One walker at a time, up to 6 in line, 60 s cooldown. Stage lights follow the walker.
- Everyone sees a *Now on the runway* banner with a Vote button; camera flashes at each pose.


## Lawn music (v57)
- LobbyMusicClient zone **Pageant** (x 58..118, z -180..-68): 3 DistroKid catwalk tracks + soft theatre crowd (Pro Sound Effects). Fades in/out; the Music On/Off button works here too.
- A finished runway walk plays a crowd cheer + whistle for players near the lawn.

