# NativeVersus

NativeVersus displays enemy battleground rosters in a compact raid-style grid, with team composition, in World of Warcraft: Forever.

- View observed nameplates, health, power, spell range and targeting activity.
- Left-click to target, right-click to focus. Roster positions lock during combat.
- Healer and flag carrier indicators appear when readable game data confirms them.
- Unavailable values appear as unknown. Observations do not establish exact distance.

## Installation and use

This addon is in development. Copy the `NativeVersus` folder into `Interface/AddOns` and enable it. Use `/nv options` to configure the roster, `/nv preview 10` to preview it and `/nv preview off` to close the preview.

## Roster settings

- Choose **Native** for Blizzard raid artwork or **Modern** for flat bars and a blue-edged header. **Compact mode** hides team composition and uses 104 × 32 rows without gaps. Turn it off to restore your dimensions and composition preference.
- Choose **Reference spell** from known offensive spells with range checks, or enter `/nv set spell <ID>`. Choose **None** to clear it. An unreadable check leaves range unknown.
- **Reset settings** (`/nv defaults`) restores roster defaults and clears the spell. **Reset position** (`/nv reset`) moves only the roster. Change settings outside combat.

Part of [NativeSuite](https://github.com/buelbuel/NativeSuite).
