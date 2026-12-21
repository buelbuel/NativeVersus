# NativeVersus

NativeVersus displays enemy battleground rosters in a compact raid-style grid, with team composition, in World of Warcraft: Forever.

- View observed nameplates, health, power, spell range and targeting activity.
- Left-click to target, right-click to focus. Roster positions lock during combat.
- Healer and flag carrier indicators appear when readable game data confirms them.
- Unavailable values appear as unknown. Observations do not establish exact distance.

## Installation and use

This addon is in development. Copy the `NativeVersus` folder into `Interface/AddOns` and enable it. Click NativeVersus in the addon compartment or use `/nv options` to configure the roster, `/nv preview 10` to preview it and `/nv preview off` to close the preview.

## Battleground objectives and history

Hover the objective line below the roster for the full text. It shows available team values in Blizzard’s left/right order and personal objective statistics such as flags returned. Availability varies by map and match state. A dash means the game did not provide a readable value.

Use `/nv history` for the last 100 completed battlegrounds on this character or `/nv session` for matches since login or UI reload. Open either view outside combat. Hover a match for damage, healing and personal objectives. The summary counts outcomes and shows how many matches reported honor. Leaving before completion does not record a loss.

Both **Battleground objectives** and **Record completed matches** are enabled by default in `/nv options`. Disabling recording keeps existing history. History stores the map, time, duration, result and your available statistics. It saves no roster names or GUIDs.

## Roster settings

- Choose **Native** for Blizzard raid artwork or **Modern** for flat bars and a blue-edged header. **Compact mode** hides team composition and uses 104 × 32 rows without gaps. Turn it off to restore your dimensions and composition preference.
- Choose **Reference spell** from known offensive spells with range checks, or enter `/nv set spell <ID>`. Choose **None** to clear it. An unreadable check leaves range unknown.
- **Reset settings** (`/nv defaults`) restores roster defaults and clears the spell. **Reset position** (`/nv reset`) moves only the roster. Change settings outside combat.

Part of [NativeSuite](https://github.com/buelbuel/NativeSuite).
