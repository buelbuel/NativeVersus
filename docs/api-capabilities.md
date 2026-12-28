# Forever API capabilities

Target: 1.60.1, interface 16001. FrameXML reference [2b3f093](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac). Live-client verification is pending.

## Source-confirmed interfaces
- [PvpInfoDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/PvpInfoDocumentation.lua): C_PvP.GetScoreInfo(index) and GetScoreInfoByPlayerGuid are SecretInActivePvPMatch. PVPScoreInfo name, faction, className and classToken are NeverSecret; guid is not. Guard table and fields before use.
- [PVPMatchUtil.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PVPMatch/PVPMatchUtil.lua): GetNumBattlefieldScores and indexed scores.
- [PVPMatchResults.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PVPMatch/PVPMatchResults.lua): GetBattlefieldArenaFaction for local match side, PVP_MATCH_ACTIVE/COMPLETE, SetBattlefieldScoreFaction for UI tabs. NativeVersus does not change scoreboard filtering.
- [UnitDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua): UnitGUID and UnitName have identity restrictions; UnitHealth has secret returns; max health and power may be secret; UnitIsUnit can be restricted. All readable primitive values checked before use.
- [SpellDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellDocumentation.lua): C_Spell.IsSpellInRange(spell,unit) returns true/false/nil.
- [Forever nameplate base](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_NamePlates/Blizzard_NamePlateBase.lua): existing visible frames expose GetUnit(); driver registers NAME_PLATE_UNIT_ADDED/REMOVED. Reload seeding uses that accessor, not a guessed property. Forbidden frames are skipped; event-derived observations remain independently available.
- [NamePlateDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/NamePlateDocumentation.lua): C_NamePlate.GetNamePlates.
- [Blizzard naming announcement](https://worldofwarcraft.blizzard.com/en-us/news/24304161/crea-un-nome-solo-tuo-su-wow-forever): combined first name and surname unique within a region. Use exact complete names, never short names. UnitName two-return representation is independently reported in [ATT issue 2630](https://github.com/ATTWoWAddon/AllTheThings/issues/2630).

## Compact frames and observation counts

Reviewed [CompactUnitFrame.lua](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_UnitFrame/Shared/CompactUnitFrame.lua), its [XML](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_UnitFrame/Shared/CompactUnitFrame.xml) and [NameUtil.lua](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_FrameXMLUtil/Camelot/NameUtil.lua). NativeVersus uses the raid dimensions, textures, fonts, health text preference, healer micro icon and selection artwork. Native tints the focus texture blue. Minimal and Modern use a narrow gold target or pale teal focus stripe. Selection inherits the overall fade so the entire row stays coherent.

The earlier header excluded teammate-only observations. It could show zero with matched tokens. The old name join also used a global fallback instead of Forever’s separator constant. Neither proves what happened in a particular match. Scoreboard membership alone provides no live unit. Death does not explicitly disable detection. Compare diagnostic snapshots before and after death to see whether player tokens disappear, become restricted or fail to match. Readable nonmatches include friendly players.

## Current implementation

- After rechecking unit identity, the UI displays a bar only when both the current and maximum values are readable and the maximum is positive. Percentage text requires a readable result from UnitHealthPercent.
- For unique, eligible full names, secure action buttons bind left-click to `/targetexact` and right-click to `/focus` outside combat. Combat freezes roster positions and bindings while observations continue to update.
- The reference spell selector reads [player spellbook skill lines](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellBookDocumentation.lua), filters known active offensive spells with range checks and preserves a saved ID when the spellbook is unavailable. Manual selection uses `/nv set spell <ID>`. Local units and observed teammate targets can supply a readable range result. Only an explicit false result gives a living enemy the native 50% out-of-range fade. Unknown range and undetected enemies remain distinct.
- Readable role data can identify healers. The flag indicator checks observed Warsong Gulch auras 23333 and 23335.

- The [widget manager](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/UIWidgetManagerDocumentation.lua) supplies visible top-center DoubleStatusBar and DoubleIconAndText values. The roster preserves left/right order. Widget events refresh the objective line independently of roster layout.
- `C_PvP.GetScoreInfoByPlayerGuid` supplies personal stats when readable. `PVP_MATCH_COMPLETE` supplies winner and duration. The outcome compares the winner to `GetBattlefieldArenaFaction()` as in Blizzard’s results UI. Later scoreboard updates can fill missing personal stats. Restricted fields stay unknown.

## Runtime validation required
- Check objective widget coverage on each map, team orientation, match completion timing, late personal stats, and per-character history after reload.
- Scoreboard visibility during preparation/combat and after reload; filtering, update timing, name separator and team assignment.
- Nameplate lifecycle events and frame token property during reload; target/focus/mouseover and group target tokens.
- Readability of identity, health, power, range, death and target relationships per unit source. Confirm that restricted values hide the corresponding bars in all three appearances.
- [Camelot scoreboard](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PVPMatch/Camelot/PVPMatchScoreboard.lua) confirms RequestBattlefieldScoreData, UPDATE_BATTLEFIELD_SCORE and PLAYER_JOINED_PVP_MATCH; runtime timing remains unverified.
- [SecureTemplates.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua) confirms native target, focus, and macro actions exist. Verify full-name targeting and focus, including names with spaces, combat lockdown and rebinding after combat.

## Behavior reference
[Battlegrounds Enemies Forever](https://www.curseforge.com/wow/addons/battlegrounds-enemies) reports similar roster and detection behavior on 1.60.1. Only public feature descriptions consulted; no implementation copied.

## Limitations
A one-team, empty, or incomplete scoreboard snapshot does not replace the last usable roster. It is marked unconfirmed until a complete two-team snapshot returns. Full roster availability cannot be guaranteed if Blizzard filters the score view. Ambiguous names without readable GUIDs remain unresolved. Friendly target counts are observed lower bounds, not team-wide truth. No exact distance, stealth detection, cooldown or general aura tracking, spec inference, or combat-log fallback.
