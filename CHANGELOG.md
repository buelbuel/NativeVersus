# Changelog

## 0.2.0-alpha.3 (development)

- Use a static appearance label and default during Settings registration while investigating blocked action bar clicks. Show NativeSkin status in the dropdown and skip managed appearance on reset.

## 0.2.0-alpha.2 (development)

- Retry incomplete appearance changes. Commit roster and match panel style state after rendering.
- Keep the managed appearance guard local to the settings consumer. Leave combat bindings and range fading unchanged.

## 0.2.0-alpha.1 (development)

- Register under NativeSuite and support Native, Minimal and Modern with or without NativeSkin.
- Restyle the roster, objectives and history without changing unit assignments, targeting or range opacity.

## 0.1.0-alpha.12

- Choose Native raid artwork or a flat Modern grid in AddOns settings. Preview, objectives and match history follow the same choice.
- Hide restricted health and power values. Keep range uncertainty, class colors and combat-locked targeting in both appearances.

## 0.1.0-alpha.11
- Replace the two roster styles with a compact raid grid following friendly Edit Mode dimensions and health text. Class icons default off. Custom dimensions remain available.
- Fade whole frames by observation and spell range. Hide missing health and move observation and targeting details to tooltips.
- Count teammate-only observations once per enemy, normalize full names with Forever’s separator and refresh observations across combat, death and resurrection.
- Add opt-in token, identity and spell diagnostics with `/nv diagnostics show`.

## 0.1.0-alpha.10
- Fix an invalid tooltip SetText argument when hovering battleground objectives. Use a standard title and wrapped objective line.

## 0.1.0-alpha.9
- Add a native addon compartment launcher that opens NativeVersus settings.

## 0.1.0-alpha.8
- Strongly fade confirmed out-of-range health and power bars and label them explicitly, keeping names and selection indicators readable.
- Distinguish undetected enemies from confirmed out-of-range enemies; show range uncertainty in tooltips.
- Check the configured reference spell on observed teammate target tokens as well as local unit tokens, when permitted.

## 0.1.0-alpha.7
- Replace individual tooltip borders with Blizzard raid-border artwork around compact five-player columns.
- Apply native raid fill atlases directly to status-bar textures; use a separate power lane, opaque backing, and more compact team header.
- Keep unavailable health empty, use native healer role artwork when available, and distinguish target, focus and incoming targeting without competing full borders.

## 0.1.0-alpha.6
- Use Blizzard raid-frame health, background, resource, target and incoming-targeting artwork; native borders and a transparent roster container.
- Give player names the full top line and move targeting counts to the bottom corner; simplify unknown and dead states.
- Adopt the same Blizzard vertical Settings layout, proxy settings, sliders and controls as NativeInterface and NativeEconomy.
- Keep all addons standalone and preserve secure targeting and combat-locked roster positions.

## 0.1.0-alpha.5
- Replace the enemy list with a compact raid-style grid, five players per column by default.
- Class-colored live health, dark unknown-health frames, dedicated name and health labels, and compact corner indicators.
- Configurable frame width, height and rows per column; display up to 40 enemies without scrolling.
- Keep secure targeting, focus and combat-locked positions.

## 0.1.0-alpha.4
- Add secure right-click focus by name, alongside existing left-click targeting.
- Show readable healer roles and observed Warsong Gulch flag auras when available.
- Distinguish target, focus, incoming targeting and observed friendly target counts.
- Add configurable row gap and inactive opacity; preview the new indicators.

## 0.1.0-alpha.3
- Add secure left-click exact-name targeting for uniquely identified enemies, prepared outside combat.
- Keep visible roster identities and layout fixed during combat while updating live observations.

## 0.1.0-alpha.2
- Render live enemy health and optional power using native status bars and permitted percentage formatting, including restricted values when the client supports them.
- Recheck readable unit identity before displaying live values; unavailable values remain unknown.
- Increase roster contrast and readability.

## 0.1.0-alpha.1
- Initial standalone battleground roster, composition, identity reconciliation and detection.
- Native roster frame, preview, settings commands and opt-in diagnostics.
- Conservative handling of unavailable or secret values.
