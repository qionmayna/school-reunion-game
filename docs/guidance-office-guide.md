# Guidance Office

Added 8 December 2026 (place version 45). The old "Locked Classrooms" building (next to the hallway, x 10..50, z -60..0) is now the Guidance Office.

## The two rooms
- **Guidance Office** (north door in the hallway): Ma'am Grace, the guidance counselor, stands behind her desk. The room also has visitor chairs, a sofa with a coffee table and a yearbook, posters ("Your story matters", "It's okay to ask for help"), certificates, a bookshelf, a filing cabinet and the **Top Memory Keepers** board.
- **Slam Book Corner** (south door, or through the doorway inside): a table with slam books, chairs, bean bags, fairy lights and two **Slam Book Wall** boards.
- Both doors open by themselves (the same script as the back-building classrooms).

## The games
| Game | How to play | Titles |
|---|---|---|
| **Memory Check** | Walk up to Ma'am Grace and press **E**. She asks 5 "Remember when...?" questions about Filipino school days (flag ceremony, Patintero, turon, 1/4 sheet of paper, JS Prom...). Pick 1 of 4 answers within 20 seconds. Get 4 or 5 right to pass. Press **F** to just chat with her. | **Memory Keeper**: 20 right answers. **Guidance Graduate**: pass 3 times. |
| **Slam Book** | Press **E** at the slam book table. Pick your favorite subject, dream job, merienda, best school memory and a message to the batch. Your page shows on the Slam Book Wall for everyone in the server (the newest 12 pages, one per person). | **Slam Book Star**: write 3 times. |

The Top Memory Keepers board shows who has the most right answers in the server today.

## Files
- `ServerStorage.MapTools.GuidanceRoom`: builds the rooms. `undo()` puts the old classrooms back (kept in `ServerStorage.MapBackup.Guidance_Original`). `run()` builds it again.
- `ServerScriptService.GuidanceServer`: Ma'am Grace, the questions (`QUESTIONS`), the slam book answers (`SLAM`), the boards and the titles.
- `StarterPlayerScripts.GuidanceClient`: the Memory Check and Slam Book windows.
- `ReplicatedStorage.Legends.LegendsConfig`: the 3 new titles.

To add a question, add a line to `QUESTIONS` in GuidanceServer. Put the right answer first. The game shuffles the answers.
