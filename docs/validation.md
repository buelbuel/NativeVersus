# Manual validation (not yet executed)

1. Install the NativeVersus folder, enable Lua errors and reload. Confirm no load errors and no other addon dependency.
2. Run /nv preview 10, 15, and 40. Check all rows, mousewheel, tooltips, class icons, layout, lock, reset, /nv options and /nv preview off.
3. Enable /nv diagnostics on before queueing. Enter a battleground. Verify the panel opens and remains hidden outside the BG.
4. Compare both team counts and full names against the native scoreboard; test preparation, active match, late joins, departures, and scoreboard faction tabs. Confirm stale/incomplete snapshots are labelled.
5. Turn hostile nameplates on. Approach and leave a visible opponent; check the P (visible nameplate) indicator clears, target/focus/mouseover observations are distinct, and unknown health is not displayed as 100%. Test two players sharing a first name.
6. Observe player death, respawn, target swaps, and recycled nameplate tokens. Check no stale state or duplicated entries.
7. Set a known hostile spell ID and check in/out/unknown behavior. Validate friendly target counts and incoming targeting only when observable.
8. Reload mid-match. Confirm recovery and no stale rows after leaving. Check large battleground scrolling.
9. Check combat errors/taint and verify the addon never selects a target. Settings changes during combat must be rejected.
10. Run /nv diagnostics show, capture output and client build; share results without private character information.
