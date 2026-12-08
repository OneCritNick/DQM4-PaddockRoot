# Paddock Root 1.0.0

A **root in the Paddock** for **DRAGON QUEST MONSTERS: The Withered World (PC)**. The Paddock has no root, so you
can't synthesise there: walk out, find a root, come back. This mod plants one right in the Paddock. It's a real root
from the game, so it works like any root in the field: **Synthesis**, the **Depository** and **Rest** (full heal).

Requires **[Mod Hub](https://github.com/OneCritNick/DQM4-ModHub)** (its main download includes UE4SS v4.0.0).
Please play offline while using mods.

## Installation

1. Install [Mod Hub](https://github.com/OneCritNick/DQM4-ModHub/releases/latest) first, if you don't have it yet.
2. Go to the [latest release](https://github.com/OneCritNick/DQM4-PaddockRoot/releases/latest) and download the zip.
3. Open your game directory: right-click the game in your Steam library, then "Manage" -> "Browse local files".
4. Drag and drop the `DragonQuestMonsters4` folder from the zip directly into your game directory (not into any of
   the folders in it). Afterwards this folder exists: `DragonQuestMonsters4\Binaries\Win64\ue4ss\Mods\PaddockRoot\`
5. All done. Start the game and head to the Paddock.

To uninstall, delete the `PaddockRoot` folder again.

## Options

In the Mod Hub menu (**F4**, or **R1 + L3** on a controller):

| Option | |
|---|---|
| Mod active | root in the Paddock on / off |
| Grass glow ring | the glowing grass ring around the root |
| Glow effects | the root's glow and halo effects |
| Root light | the small light the root casts around it |

Presets: **Default** (everything on) and **Plain** (ring and glow effects off, in case the glow clipping into the
Paddock's grass bothers you).

## Good to know

* The root stands in both versions of the Paddock, before and after the story changes it. It appears a second or two
  after the Paddock has finished loading.
* It comes already watered. The menu is the game's own, so it follows the game's rules: early in the story, before
  the game unlocks synthesis, the root offers only what the game allows at that point.
* Nothing is saved: the root exists only while you're in the Paddock, and your save is never changed. Removing the mod
  at any time is safe.
* Full game only.
* Something wrong? Open an [issue](https://github.com/OneCritNick/DQM4-PaddockRoot/issues) and attach
  `DragonQuestMonsters4\Binaries\Win64\ue4ss\UE4SS.log` (the lines with `[PaddockRoot]` tell what it did).

## Source

A UE4SS Lua mod that registers its options with Mod Hub.

| File | |
|---|---|
| `mod/PaddockRoot/Scripts/main.lua` | Mod Hub registration, the check loop (every 30 frames): which map, when to place the root, options |
| `mod/PaddockRoot/Scripts/pr/root.lua` | spawning the game's camp root Blueprint (`BP_CampRoot`) with its own ID and already watered, the spot per Paddock map, hiding parts |

The root is only placed once the Paddock is playable (player, field HUD shown, no loading screen): placing it while
a save is still loading crashes the game.

No game files are included: everything is taken from your installed game while it runs.
