# Roll Selected

Add a keyboard shortcut that rolls only selected dice in Dice Have No Eyes. With no dice selected, it does nothing, even when there are blank dice on the table. Compatible with build `2026.11.27-76d72f4`, Animation Speed, and Star Guts Pool.

## Install

Close the game. Download `Roll-Selected-v*.zip` from **Releases** and extract it into your game save folder. You can also download [controls.lua](src/states/controls.lua) and place it at `src/states/controls.lua` inside that folder.

- **Windows** `%APPDATA%\dice_have_no_eyes\`
- **Steam Deck / Proton** `steamapps/compatdata/4535880/pfx/drive_c/users/steamuser/AppData/Roaming/dice_have_no_eyes/` in your Steam library

Start the game and open **Options → Keybinds → Roll Selected**. The default shortcut is **F**. If another action already uses **F**, the mod picks a free key. To use **R** for selection-only rolls, assign it to **Roll Selected**. The game's keybind menu swaps the two bindings.

To uninstall, close the game and delete `src/states/controls.lua` from your save folder. If you reassigned **Roll**, you can set it back in the game's keybind menu.
