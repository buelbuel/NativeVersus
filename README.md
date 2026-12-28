# NativeVersus

**Improve your battleground awareness.**

Development build `0.1.0-alpha.13` for manual testing. This addon has its own Settings page and needs no other NativeSuite addon.

NativeVersus displays enemy battleground rosters in a compact raid-style grid, with team composition, in World of Warcraft: Forever.

- View observed nameplates, health, power, spell range and targeting activity.
- Where secure targeting is available, left-click to target and right-click to focus. Roster positions lock during combat.
- Healer and flag carrier indicators appear when readable game data confirms them.
- Unavailable values appear as unknown. Observations do not establish exact distance.

## Installation and use

This addon is in development. Copy the `NativeVersus` folder into `Interface/AddOns` and enable it. Click NativeVersus in the addon compartment or use `/nv options` to configure the roster, `/nv preview 10` to preview it and `/nv preview off` to close the preview.

## Battleground objectives and history

Hover the objective line below the roster for the full text. It shows available team values in Blizzard’s left/right order and personal objective statistics such as flags returned. Availability varies by map and match state. A dash means the game did not provide a readable value.

Use `/nv history` for the last 100 completed battlegrounds on this character or `/nv session` for matches since login or UI reload. Open either view outside combat. Hover a match for damage, healing and personal objectives. The summary counts outcomes and shows how many matches reported honor. Leaving before completion does not record a loss.

Both **Battleground objectives** and **Record completed matches** are enabled by default in `/nv options`. Disabling recording keeps existing history. History stores the map, time, duration, result and your available statistics. It saves no roster names or GUIDs.

## Roster settings

Choose **Native** (default) for Blizzard raid artwork or **Modern** for flat bars and a narrow target or focus indicator. Both use the same positions, range rules and clicks. Restricted health and power bars stay hidden. The choice also applies to previews, objectives and history.

- The grid follows Edit Mode raid dimensions. Disable **Match raid frame size** to use custom dimensions. **Compact mode** uses 72 × 36 frames and hides composition.
- Full opacity indicates confirmed spell range when range checks are enabled. Unknown range uses 80%, confirmed out of range uses 50%, and unobserved enemies default to 30%. Dead enemies show Blizzard’s localized dead label. Missing health hides the bar and leaves the name in class color.
- **Seen** counts distinct enemies observed locally or through teammate targets. Hover for the source, range and targeting details.
- Choose **Reference spell** from known offensive spells with range checks, or enter `/nv set spell <ID>`. Choose **None** to clear it. An unreadable check leaves range unknown.
- **Reset settings** (`/nv defaults`) restores roster defaults and clears the spell. **Reset position** (`/nv reset`) moves only the roster. Change settings outside combat.

## Protected action under investigation

A mouse click on MultiBar5Button1 (slot 145) was blocked in an earlier development bundle. The warning named different addons across reports. The source remains unknown. Compare the same spell with all addons off and NativeVersus alone before opening Settings, then after preview and in a battleground. Capture the current taint log if it recurs.

## Investigating zero seen

Use `/nv diagnostics on`, then `/nv diagnostics show` while the issue is visible and again after respawning or leaving combat. Use `/nv diagnostics off` to stop. Each source shows matched tokens divided by observed tokens. Multiple tokens can refer to one enemy. Plate events and API rejections accumulate since enabling diagnostics or reloading. The report contains no player names or GUIDs.

Part of [NativeSuite](https://github.com/buelbuel/NativeSuite).
