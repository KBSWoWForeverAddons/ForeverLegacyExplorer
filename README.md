# Forever Legacy Explorer

Exploration route planner and directional guide for all **44 Eastern Kingdoms and Kalimdor zones** on **WoW: Forever** (`Interface: 16001`), built specifically for the **Explorer Legacy Challenge**.

## Features

- **Exact Legacy Challenge Sync** — Reads your Explorer achievement criteria so only subzones that actually count toward your challenge are included (covering classic zones plus WoW: Forever zones *Mount Hyjal*, *Riverglades*, *Zephras Isle*, and *Shen'dralas*).
- **Smart Door-to-Door World Travel** — Calculates the fastest route from where you are standing using your live ground speed, faction flight paths, boats, zeppelins, world portals, Hearthstone / Astral Recall, Mage teleports, and Druid `Teleport: Moonglade`.
- **Terrain & Mountain-Pass Routing** — Automatically follows required canyon passes, tunnel approaches, and road detours around impassable cliffs and mountains.
- **Directional Guidance & Map Pins** — Includes a draggable directional arrow, native WoW map pins, optional TomTom Crazy Arrow integration (`/fle tomtom`), live ETAs, and auto-advancing discovery steps.
- **Guard & Hazard Warnings** — Flags hostile faction towns whose guards see through stealth (for both Alliance and Horde) as well as elite hazard areas.

## Usage

- Click the gold **"E"** minimap button or type `/fle` to open the Zone Picker.
- Select a continent and zone, pick a starting point (zone entrance or `Current Position`), and click **Plan & Start Route**.
- Use the Route Guide's **Recalc** button anytime to re-route from your current location or jump to the fastest remaining zone.

### Slash Commands

- `/fle` (or `/legacyexplore`, `/fla`) — Toggle the Zone Picker
- `/fle guide` — Toggle the Route Guide window
- `/fle tomtom` — Toggle TomTom Crazy Arrow integration
- `/fle reset` — Clear the active exploration route
- `/fle help` — List slash commands

## Installation

1. Download or clone this repository into your WoW: Forever AddOns folder:
   ```text
   World of Warcraft/_forever_/Interface/AddOns/ForeverLegacyExplorer
   ```
2. Ensure the folder contains `ForeverLegacyExplorer.toc`, `Core.lua`, `Data/`, `Routing/`, and `UI/` directly inside `ForeverLegacyExplorer/`.
3. Restart WoW (or `/reload` if updating) and enable **Forever Legacy Explorer** on the AddOns screen.
