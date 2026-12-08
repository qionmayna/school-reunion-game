# Canteen Quests

Added 2026-12-08 (place version 38). Menu photos, EAT button and the modern canteen look added in place version 40.

The canteen has 4 Legend Titles you can earn. A green quest board on the wall behind the food counter lists them.

| Title | How to earn it |
|---|---|
| **Canteen Suki** | Order food from Ate Nena or Manang Lorna 5 times. |
| **Food Tripper** | Eat 6 different canteen foods. |
| **Kain Tayo!** | Finish 3 meals while sitting at a canteen table. |
| **Chika Champion** | Chat with 6 different people in the canteen. |

## How to play
- **Order food:** walk up to Ate Nena or Manang Lorna and press **E** ("Order Food"). A menu opens with a real photo, a price and a short description for each of the 9 foods: Pancit, Adobo Rice, Turon, Banana Cue, Lumpia, Siopao, Kwek-Kwek, Fishball and Palamig. The prices are only for show: everything is free ("LIBRE") at the reunion. Pick one and it goes into your hand. You can order once every 3 seconds, and you can only hold one food at a time.
- **Eat:** while holding the food, press the green **EAT** button at the bottom of the screen (or just click). Your character lifts the food to their mouth 3 times (the plate or cup stays level), crumbs fly, and part of the food disappears with each bite: noodles from the top, adobo pieces, a banana or fishball off the stick, the drink level goes down. The food in your hand is a detailed model (plate, rice, adobo, noodles, sticks, cups) and gets smaller for small avatars. When it's gone, it counts for Food Tripper. If you put the food away halfway, you keep it for later.
- **Eat at a table:** sit on a canteen bench first, then press EAT. That counts for Kain Tayo!
- **Chat:** press **E** ("Chat") next to a seated batchmate, or **F** ("Talk") at a canteen lady. Each different person counts once for Chika Champion (10 batchmates + 2 ladies = 12 people).

## The modern canteen look
Made by the tool `ServerStorage.MapTools.CanteenRedesign`. It added:
- a checkered floor and teal wall paint with maroon and gold stripes
- a steel serving line with a sneeze guard, heat lamps, food pans, a tray stack, a cutlery bin and a cash register
- two hanging menu screens ("HOT MEALS" and "MERIENDA & DRINKS")
- a glass-door drinks fridge full of bottles and cans
- hanging lamps over the tables, 6 wall posters, a wall clock and trash/recycle bins
- the old cups and trays on the tables were removed

Everything new is inside `Workspace.School.Cafeteria.Redesign`. The old pieces are saved in `ServerStorage.MapBackup.Canteen_Original`.

To undo it, run this in the Studio command bar:
```lua
require(game.ServerStorage.MapTools.CanteenRedesign).undo()
```
To build it again, use `.run()` instead of `.undo()`.

## Files
- `ReplicatedStorage.Legends.LegendsConfig`: the 4 titles (CanteenSuki, FoodTripper, KainTayo, ChikaChampion) with their goals.
- `ServerScriptService.CanteenNPCServer`: the food list (`FOODS`: name, photo, price, description), ordering, eating, chatting and the quest board.
- `StarterPlayerScripts.CanteenClient`: the menu screen, the EAT button and the small messages at the bottom of the screen.
- `ServerStorage.MapTools.CanteenRedesign`: the modern canteen look (run/undo).

To add a food, add a line to `FOODS` in CanteenNPCServer. It shows up in the menu by itself. For the photo, use the id of a free Creator Store decal.
