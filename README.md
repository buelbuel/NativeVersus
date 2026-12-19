# NativeVersus

**Know your opposition.**

A standalone, dependency-free battleground awareness addon for World of Warcraft: Forever (1.60.1, interface 16001).

## Install
Copy the inner NativeVersus directory into the client's Interface/AddOns directory. Enable NativeVersus in the addon list. No NativeUI installation is required.

## Alpha 0.1.0-alpha.1
- Scoreboard roster and observed team composition.
- Full first-name/surname identity, with readable GUIDs where available.
- Local detection from native nameplates, target, focus, and mouseover; separate teammate observations. P marks a visible nameplate, T a teammate-only observation; neither implies exact distance.
- Readable health, optional power, spell range, current target/focus, observed friendly target counts and incoming targeting.
- Native movable frame, mousewheel scrolling, class icons, preview, and an AddOns settings panel.
- No automatic targeting, no protected actions, no secret-value extraction.

This is an experimental alpha; no actual Forever runtime test has been performed. Protected data is intentionally shown as unknown. Manual click targeting is not implemented.

## Commands
- /nv options
- /nv preview 10 (or 15, 40, off)
- /nv lock / unlock / reset
- /nv enable / disable
- /nv set width 320
- /nv set maxRows 12
- /nv set spell 585 (example spell ID; choose a known hostile spell)
- /nv set sort class (scoreboard/class/name)
- /nv set health on (or power, icons, range, composition, focusFire, pressure; on/off)
- /nv diagnostics on / show / off

See docs/api-capabilities.md and docs/validation.md before reporting runtime results.
