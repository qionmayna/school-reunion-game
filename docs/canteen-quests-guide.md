# Canteen Quests

Added 2026-12-08 (place version 38).

The canteen now has 4 Legend Titles you can earn. A green quest board on the wall behind the food counter lists them.

| Title | How to earn it |
|---|---|
| **Canteen Suki** | Order food from Ate Nena or Manang Lorna 5 times. |
| **Food Tripper** | Eat 6 different canteen foods. |
| **Kain Tayo!** | Finish 3 meals while sitting at a canteen table. |
| **Chika Champion** | Chat with 6 different people in the canteen. |

## How to play
- **Order food:** walk up to Ate Nena or Manang Lorna and press **E** ("Order Food"). A menu opens with 9 foods: Pancit, Adobo Rice, Turon, Banana Cue, Lumpia, Siopao, Kwek-Kwek, Fishball and Palamig. Pick one and it goes into your hand. You can order once every 3 seconds, and you can only hold one food at a time.
- **Eat:** click 3 times while holding the food. It gets smaller with each bite. When it's gone, it counts for Food Tripper.
- **Eat at a table:** sit on a canteen bench first, then finish your food. That counts for Kain Tayo!
- **Chat:** press **E** ("Chat") next to a seated batchmate, or **F** ("Talk") at a canteen lady. Each different person counts once for Chika Champion (10 batchmates + 2 ladies = 12 people).

## Files
- `ReplicatedStorage.Legends.LegendsConfig`: the 4 titles (CanteenSuki, FoodTripper, KainTayo, ChikaChampion) with their goals.
- `ServerScriptService.CanteenNPCServer`: the food list (`FOODS`), ordering, eating, chatting and the quest board.
- `StarterPlayerScripts.CanteenClient`: the menu screen and the small messages at the bottom of the screen.

To add a food, add a line to `FOODS` in CanteenNPCServer. It shows up in the menu by itself.
