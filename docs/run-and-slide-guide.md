# Run and Slide

Added 8 December 2026 (place version 47). Script: `StarterPlayerScripts.SprintSlideClient`.

## Controls
| | Computer | Phone | Controller |
|---|---|---|---|
| **Run** | hold **Shift** | tap **RUN** (turns running on / off) | click the left stick |
| **Slide** (while running) | **C** or **Ctrl** | tap **SLIDE** | click the right stick |

- Running speed is 26 (walking is 16). The camera widens a little while you run.
- **Stamina:** a yellow bar shows at the bottom while you run. It lasts about 5 seconds and fills up again after you stop. If it runs out it turns red, and you walk until it is a little full again.
- **Slide:** you drop low into a sitting pose and slide forward fast, then slow down to walking speed (0.7 seconds). It costs some stamina and you can slide again after 1.2 seconds. Jumping ends the slide.
- The phone buttons sit next to the jump button and only show on touch screens.

## Where you can't run
- During a **Quiet Please!** round (running makes noise; tiptoe with C there).
- During a **Patintero Dash** match (everyone has the same speed).
- While sitting, while flying with the Dev panel, or after the Dev panel changed your speed (Speed 32 / 64).

## Settings
At the top of SprintSlideClient: `RUN_SPEED`, `STAMINA_DRAIN`, `STAMINA_REFILL`, `SLIDE_SPEED`, `SLIDE_TIME`, `SLIDE_COOLDOWN`, `RUN_FOV`.

Note: if a player turned on **Shift Lock** in their own Roblox settings, Shift also switches the camera lock for them. That is a Roblox setting (StarterPlayer > EnableMouseLockOption) and was left on.
