# Combat previews and results

On 2026-12-11 the user confirmed that everything works and closed all outstanding game tests. Earlier requests for checks below are historical.

[Documentation index](index.md)

## Game verification

- [x] Confirm anti-air interception previews and combat results. Closed by user confirmation on 2026-12-11.

## City capture in results

- A city at zero health still stands until a unit walks in, and it can be attacked again. Zero health alone is therefore no capture. Recorded `Events.Combat` payloads (2026-12-28) of a capital under barbarian attack at zero health had `DEFENDER_CAPTURED = false` throughout and `ATTACKER_ADVANCES = false` for archers, but `ATTACKER_ADVANCES = true` for warriors, although the city stayed ours.
- `DidCombatTakeCity` in `UnitPanel_CAI.lua` announces a capture when the city has no health left and the attacker advances, except for barbarians against a capital. `DEFENDER_CAPTURED` still counts by itself.
- No payload of a real city capture has been recorded yet.

## Preview visibility

- Vanilla shows or refreshes combat preview in these cases:
  - entering city or district ranged-attack mode
  - moving the cursor onto a different visible plot while a valid attacking unit, district, or city attack context is active
  - moving the cursor onto an enemy unit flag while a valid attacking context is active
  - leaving an enemy unit flag, which immediately re-evaluates the plot under the cursor
- Vanilla `WorldInput.lua` attack-related interface modes:
  - `RANGE_ATTACK` executes `UnitOperationTypes.RANGE_ATTACK`; it shows valid target plots on the attack-range lens with attack arcs from the unit, focuses a valid target hex on mouse move, and enables UnitPanel combat preview on hover/flag focus.
  - `CITY_RANGE_ATTACK` and `DISTRICT_RANGE_ATTACK` execute `CityCommandTypes.RANGE_ATTACK`; they show valid target plots on the attack-range lens with arcs from the city center or district, focus valid target hexes on mouse move, and enable UnitPanel combat preview. UnitPanel also swaps the subject display to the attacking city-center district or district on mode entry.
  - `AIR_ATTACK` executes `UnitOperationTypes.AIR_ATTACK`; it highlights valid target plots on `Hex_Coloring_Attack`. UnitPanel records explicit air-attack target plots and can show combat preview for hovered unit, district, improvement, or owned plot targets, including interceptor and anti-air data when present.
  - `WMD_STRIKE` executes `UnitOperationTypes.WMD_STRIKE`; it highlights valid strike plots with attack-range-style target arcs, but UnitPanel `CanShowCombat()` explicitly suppresses combat preview. Selection shows only the targeting lens plus the launch / war confirmation flow.
  - `ICBM_STRIKE` executes `CityCommandTypes.WMD_STRIKE`; it highlights valid strike plots with attack-range-style target arcs and uses the launch / war confirmation flow. Vanilla WorldInput does not pair it with a UnitPanel combat-preview subject path.
  - `COASTAL_RAID` executes `UnitOperationTypes.COASTAL_RAID`; it highlights valid raid plots on `Hex_Coloring_Attack` and may trigger war confirmation. WorldInput itself does not add target details beyond the lens.
  - `InterfaceModeTypes.ATTACK` is allocated in the handler table but has no vanilla enter/leave/mouse mappings in `WorldInput.lua`.
  - Several non-attack modes reuse `CursorTypes.RANGE_ATTACK` or target-plot highlighting (`DEPLOY`, `REBASE`, `TELEPORT_TO_CITY`, `FORM_CORPS`, `FORM_ARMY`, `AIRLIFT`, `SACRIFICE_SELECTION`, hero `KILL_WEAKER_UNIT`, `TRANSFORM_UNIT`, `RESTORE_UNIT_MOVES`, `NAVAL_GOLD_RAID`), but their displayed information is only eligible target plots / movement-style lens feedback, not normal combat-preview data.
- Vanilla suppresses or hides combat preview in these cases:
  - `m_combatResults` is nil
  - `CanShowCombat()` rejects the current mode, currently including `WMD_STRIKE`
  - the selected unit has neither normal combat nor religious strength
  - the hovered plot is not visible to the local player
  - the hovered flag belongs to the local player
  - `UI.IsGameCoreBusy()` prevents simulation
