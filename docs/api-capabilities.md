# Forever API capabilities

Target: 1.60.1, interface 16001. Source examined on 2026-12-19; no installed client or in-game verification available.

## Source-confirmed interfaces
- [PvpInfoDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/PvpInfoDocumentation.lua): C_PvP.GetScoreInfo(index) and GetScoreInfoByPlayerGuid are SecretInActivePvPMatch. PVPScoreInfo name, faction, className and classToken are NeverSecret; guid is not. Guard table and fields before use.
- [PVPMatchUtil.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PVPMatch/PVPMatchUtil.lua): GetNumBattlefieldScores and indexed scores.
- [PVPMatchResults.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PVPMatch/PVPMatchResults.lua): GetBattlefieldArenaFaction for local match side, PVP_MATCH_ACTIVE/COMPLETE, SetBattlefieldScoreFaction for UI tabs. NativeVersus does not change scoreboard filtering.
- [UnitDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua): UnitGUID and UnitName have identity restrictions; UnitHealth has secret returns; max health and power may be secret; UnitIsUnit can be restricted. All readable primitive values checked before use.
- [SpellDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellDocumentation.lua): C_Spell.IsSpellInRange(spell,unit) returns true/false/nil.
- [Forever nameplate base](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_NamePlates/Blizzard_NamePlateBase.lua): existing visible frames expose GetUnit(); driver registers NAME_PLATE_UNIT_ADDED/REMOVED. Reload seeding uses that accessor, not a guessed property. Forbidden frames are skipped; event-derived observations remain independently available.
- [NamePlateDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/NamePlateDocumentation.lua): C_NamePlate.GetNamePlates.
- [Blizzard naming announcement](https://worldofwarcraft.blizzard.com/en-us/news/24304161/crea-un-nome-solo-tuo-su-wow-forever): combined first name and surname unique within a region. Use exact complete names, never short names. UnitName two-return representation is independently reported in [ATT issue 2630](https://github.com/ATTWoWAddon/AllTheThings/issues/2630).

## Runtime validation required
- Scoreboard visibility during preparation/combat and after reload; filtering, update timing, name separator and team assignment.
- Nameplate lifecycle events and frame token property during reload; target/focus/mouseover and group target tokens.
- Readability of identity, health, power, range, death and target relationships per unit source. No attempt to convert secret values; secret health is currently not rendered.
- Secure targeting: deferred until exact full-name targeting syntax and combat behavior can be tested. No secure frames or protected targeting in this alpha.
- [Camelot scoreboard](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PVPMatch/Camelot/PVPMatchScoreboard.lua) confirms RequestBattlefieldScoreData, UPDATE_BATTLEFIELD_SCORE and PLAYER_JOINED_PVP_MATCH; runtime timing remains unverified.
- [SecureTemplates.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua) confirms native target, focus, and macro actions exist. Exact full-name targeting and stable secure row binding in combat remain unverified.

## Behavior reference
[Battlegrounds Enemies Forever](https://www.curseforge.com/wow/addons/battlegrounds-enemies) reports similar roster and detection behavior on 1.60.1. Only public feature descriptions consulted; no implementation copied.

## Limitations
A one-team, empty, or incomplete scoreboard snapshot does not replace the last usable roster. It is marked unconfirmed until a complete two-team snapshot returns. Full roster availability cannot be guaranteed if Blizzard filters the score view. Ambiguous names without readable GUIDs remain unresolved. Friendly target counts are observed lower bounds, not team-wide truth. No exact distance, stealth detection, cooldown/aura tracking, spec inference, or combat-log fallback.
