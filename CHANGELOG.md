# Changelog

## [v0.2.0] - 2026-12-11

### Added
- **Standalone Subzone Boundary Data:** Added interior ADT boundary coordinates (`Data/AreaBounds.lua`) covering 581 Eastern Kingdoms and Kalimdor subzone areas, including disjoint patches.

### Changed
- **Nearest-Edge Exploration Routing:** Upgraded the zone router to target the closest interior boundary cell of each remaining subzone instead of always routing to its center, cutting average route distance by ~23.5% across 43 zones (up to 30–42% shorter in large zones like Stranglethorn Vale, Feralas, and Stonetalon Mountains) while keeping existing mountain-pass and canyon approach detours intact.

## [v0.1.0] - 2026-12-03

### Added
- **Exact Explorer Legacy Challenge Sync:** Tracks actual Explorer achievement criteria across all 44 Eastern Kingdoms and Kalimdor zones, including custom WoW: Forever zones (*Mount Hyjal*, *Riverglades*, *Zephras Isle*, and *Shen'dralas*).
- **Door-to-Door World Travel Router:** Computes the fastest route to and through each zone using live player ground speed, faction flight paths, boats, zeppelins, world portals, Hearthstone / Astral Recall, Mage teleports, and Druid *Teleport: Moonglade*, including mandatory canyon passes and mountain detours.
- **Compact Route Guide & Waypoints:** Includes a movable Zone Picker, auto-advancing Route Guide with live ETAs, smart **Recalc** re-routing, a draggable 64x64 directional arrow, native WoW map pins, optional TomTom Crazy Arrow support (`/fle tomtom`), and a draggable gold **"E"** minimap button.
- **Faction Guard & Hazard Alerts:** Displays warnings when approaching opposing-faction towns with stealth-detecting guards (for both Alliance and Horde) as well as high-level elite hazard areas.
