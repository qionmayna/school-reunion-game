# Hallway Legends: lockers, Then & Now Photobooth, Legend Titles

Added 2026-12-07 (place version 20).

## How to play
1. **Claim a locker.** Walk up to any purple locker in the hallway and hold **E** on "Claim Locker". Your name and title go on the door plate. One locker each; claiming another one moves you (photos come along). Your locker number is saved, so you get it back next visit if it's free.
2. **Take a photo.** Go to the **Then & Now Photobooth** in the lobby (front-right corner). Step onto the stage and a panel appears: pick a THEN school uniform, a NOW alumni outfit and a pose, then press **Take Photo!** (or press E at the camera). Everyone on the stage is in the photo (up to 6).
3. **Pin it.** Press "Pin to My Locker" on the finished photo, or open **My Locker** (left button) and click an empty spot. Your first pinned photo also shows as a small picture on the outside of your locker door. Others can "Peek Inside" your locker.
4. **Earn titles.** Press **Titles** (left button) to see all titles, your progress, and to wear one. It floats above your head.

## Photobooth upgrade (place v26)
- New booth panel (plum, cream and gold) with a **Batch Year** dropdown (1960 to 2026). Your year is saved and remembered next visit. The year shows as a gold "BATCH 1998" ribbon on the NOW picture and in the caption. A group with different years shows "Batch 2008 & 2010".
- Every photo **saves to My Album automatically** and stays there until you delete it. The album holds 60 photos and never deletes anything by itself; when it's full, new photos aren't saved until you delete some.
- If you have a locker with an empty spot, the new photo is also pinned there automatically.
- **My Album** button (left side, and inside My Locker): see all your photos, click one to see it bigger, or press **Delete** (asks first). Deleting also removes it from your locker.
- The data is saved about 8 seconds after a photo is added or deleted, and again when you leave.
- Year range and album size: `BATCH_YEAR_FIRST`, `BATCH_YEAR_LAST`, `DEFAULT_BATCH_YEAR`, `ALBUM_MAX` in LegendsConfig.

## Group photos and backgrounds (place v27)
- The booth panel has two tabs: **Your Look** (batch year, THEN and NOW outfits) and **Pose & Place** (your pose, group pose, background).
- **Group poses** make everyone on the stage do the same pose: Barkada Hug (stand close, arms around), Jump Shot, Grad Cap Toss (caps fly in the NOW picture) and Finger Heart. If anyone on the stage picks a group pose, the whole group uses it.
- **Backgrounds** for the NOW picture: Reunion Party, Graduation Stage, School Gate, Fiesta. The THEN picture stays the classroom.
- A 3-2-1 countdown shows "Everyone: <pose>!", then a flash and a camera click.
- Every person on the stage gets the photo in their own album. The caption says who you were with ("You with Ana & Mark").
- Jump and cap photos use a taller frame so heads and caps are not cut off (the `Lift` attribute on the built scene).
- Settings: `GROUP_POSES`, `SCENES`, `SHUTTER_SOUND` in LegendsConfig.
- Only real players are in photos. The pretend "Test Batchmate" figures used for testing in Studio are off (`STUDIO_PHOTO_BUDDIES = 0`), and any old ones are taken out of saved photos when a player joins (place v29).

## Your own avatar in NOW (place v30)
- The **NOW** picture always shows each player's own Roblox avatar, with their own clothes.
- The **THEN** picture uses the outfit picked on the Your Look tab: any school uniform **or** the Barong / Filipiniana (one outfit). Tap the chosen outfit again to take it off, and THEN shows your own clothes too.
- Hair stays on in uniform photos, including 3D (layered) hair.
- Older photos that were taken with an alumni outfit in NOW keep showing it.

## Why the photos aren't real screenshots
Roblox games can't save screenshots. Each photo is saved as a small recipe (who was in it, their uniform, outfit and pose). When someone looks at it, the server rebuilds the people as frozen avatar figures in front of a chalkboard (THEN) or a reunion party wall (NOW), and the screen shows them in a little 3D picture frame (ViewportFrame).

## Titles
| Title | How to earn |
|---|---|
| Batchmate | Everyone starts with it |
| Most Friendly | Booth photos with 5 different batchmates |
| Class Clown | "Silly!" pose in 3 booth photos |
| Photogenic | 5 booth photos |
| Locker Legend | Pin 4 photos in your locker |
| Patintero Legend | 10 trips HOME in Patintero Dash |
| Line Guardian | Tag 5 runners as a Patintero guard |
| Champion Batch | Win 3 Patintero matches |
| Fashion Icon | Wear 4 different Uniform Gallery outfits |
| Campus Explorer | Visit all 7 campus areas |
| Reunion Regular | Visit on 3 different days |

Words, colors and goals are in `ReplicatedStorage > Legends > LegendsConfig`.

## Where things are
- `ReplicatedStorage.Legends`: LegendsConfig, LegendsRequest (RemoteFunction), LegendsEvent (RemoteEvent), PhotoCache (built photo figures).
- `ServerScriptService.LegendsServer` (+ child module `PhotoStudio`): saving, lockers, booth, titles. Other scripts report progress with `ServerStorage.LegendsAward:Fire(player, "DashTrips", 1)`.
- `StarterPlayerScripts.LegendsClient`: all screens.
- `ServerStorage.MapTools.LegendsBuilder`: built the locker plates (lockers have attribute `LockerNo` 1-61) and `Workspace.School.Lobby.Photobooth` + `GameplayMarkers.Photobooth.PhotoboothZone`. `undo()` removes them.

## Saving
Uses a DataStore named `HallwayLegends_v1`. In Studio it only saves when Game Settings > Security > "Enable Studio Access to API Services" is on; otherwise everything works but is forgotten when you stop.

## Note
The old Locker Hide & Seek (in ServerStorage.Backups) also put prompts on lockers. If it is ever brought back, its "Hide" prompt and the "Claim Locker" prompt would sit on the same lockers and need sorting out.
