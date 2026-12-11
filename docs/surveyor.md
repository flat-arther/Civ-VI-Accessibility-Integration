# Surveyor

[Documentation index](index.md)

## Surveyor world input

- `Surveyor_CAI.lua` is an in-world hotkey module for answering "what is within N tiles of the CAI cursor."
- It is included by `WorldInput_CAI.lua`, uses `CAIHexCoordUtils.plotsInRange(...)`, and keeps its radius as private module-local state clamped from 1 to 5.
- Surveyor reads live game state on each action rather than caching scope results.
- Current default bindings:
  - `Shift+W` grows Surveyor radius.
  - `Shift+X` shrinks Surveyor radius.
  - `Shift+Q` reads summed yields.
  - `Shift+A` reads visible resources.
  - `Shift+Z` reads terrain, features, and elevation.
  - `Shift+E` reads friendly units.
  - `Shift+D` reads visible enemy units.
  - `Shift+C` reads known cities and barbarian camps.
  - `Ctrl+Shift+A` / `Ctrl+Shift+Numpad 4` counts improvements.
  - `Ctrl+Shift+D` / `Ctrl+Shift+Numpad 6` reads visible neutral units.
  - `Ctrl+Shift+Z` / `Ctrl+Shift+Numpad 1` counts tile ownership.
  - `Ctrl+Shift+Q` / `Ctrl+Shift+Numpad 7` counts districts.
  - `Ctrl+Shift+X` / `Ctrl+Shift+Numpad 2` counts revealed land tiles by appeal.
- `PlotReadDistrictBuildings` was removed after its district, building, and great-work bucket was merged into `PlotReadGeography` on `B`. `UnitViewAbilities` remains `Alt+/`, and `WorldTrackerOpenCivicsChooser` remains `Ctrl+C`.
- Surveyor resources should use `plot:GetResourceType()` and `localPlayer:GetResources():IsResourceVisible(resource.Hash)` so invisible strategic resources stay hidden, and count one per plot (like vanilla `ReportScreen.GetCityResourceData`). Do NOT use `plot:GetResourceCount()` for the survey tally: on a revealed-but-fogged plot (which shared team vision brings into range) it returns -1, marshalled to ~65535, producing bogus counts.
- Surveyor appeal follows the vanilla plot-tooltip classification through `plot:GetAppeal()` and the first matching `GameInfo.AppealHousingChanges()` row. It counts non-water revealed plots, sorts appeal bands by descending tile count with localized name as the tie-breaker, omits empty bands, and does not expose appeal when `CAPABILITY_LENS_APPEAL` is unavailable.
- Surveyor units should scan `Units.GetUnitsInPlotLayerID(x, y, MapLayers.ANY)` on revealed plots; enemy-unit speech should additionally require actual visibility through `PlayersVisibility[observer]:IsUnitVisible(unit)`.
- The 2026-07-15 Civ V parity pass added four Civ VI results:
  - Improvements counts revealed improvements by localized name, excluding barbarian camps and tribal villages. It does not count routes, which Civ VI models separately.
  - Neutral units lists actually visible units belonging to met, non-barbarian players who are neither friendly/team units nor at war with the local player.
  - Tile ownership counts every revealed plot under `Yours`, vanilla `Unclaimed`, a known owner's civilization adjective, or localized `Unknown owner` without leaking an unmet identity.
  - Districts counts revealed, non-internal districts by localized name and excludes city centers, matching the World Scanner district definition.
- Civ V Surveyor terrain delegates each plot to `PlotSections.terrainShape.Read(...)`. Hills are additive: an ordinary grass hill contributes `Hills` plus the underlying `Grassland` terrain, unless a feature such as jungle, marsh, oasis, flood plains, or ice suppresses the base terrain. Mountains dominate and contribute only `Mountain`; a natural wonder dominates even the mountain and contributes only its wonder name. Civ V also adds a separate count of river-adjacent tiles.
- Civ VI Surveyor now normalizes elevation-qualified terrain records before aggregation. `GameInfo.TerrainClass_Terrains()` maps an official or modded hill terrain to its class's flat terrain record, so a grass hill contributes `Grassland` plus `Hills` rather than `Grassland (Hills)` plus `Hills`. Ordinary mountains follow Civ V's dominant-shape rule and contribute only `Mountains`, without their elevation-qualified terrain or regular feature-independent base. River counting remains intentionally omitted from the Civ VI terrain result.
- Civ VI feature suppression is derived from `GameInfo.Feature_ValidTerrains()` instead of hard-coding Civ V feature types. Each valid terrain is split into its base class from `GameInfo.TerrainClass_Terrains()` and elevation (`flat`, `hills`, or `mountain`). If every valid terrain shares one base class, the feature uniquely implies that base and Surveyor omits the base-terrain bucket. If every valid terrain shares the same non-flat elevation, the feature uniquely implies that elevation and suppresses the generic elevation bucket. Natural wonders are an explicit dominant case and emit only the wonder name. With official data this suppresses redundant terrain for oasis, marsh, each typed floodplain, and reef; `Volcano` suppresses the generic mountain. Forest, jungle, volcanic soil, and geothermal fissure retain terrain because they span several base classes, while forest/jungle also retain `Hills` where present because they span flat and hill terrain. Ice also suppresses Coast/Ocean: both are `TERRAIN_CLASS_WATER` in `TerrainClass_Terrains`, so ice implies one base class (matching Civ V's ice policy). A feature with no valid-terrain rows suppresses nothing, providing a safe fallback for custom placement and mods.
- The terrain-shape rules above live in `GetTerrainShape(plot)` in `inGameHelpers_CAI.lua` (metadata built lazily once per context) and are shared by Surveyor and the plot-info key `terrainShape`. `terrainShape` replaces the `plotName` + `feature` pair in the cursor-move readout (and so map search), queued-path waypoint labels, valid-target labels (including REBASE/AIRLIFT), and the default bucket used for WMD/ICBM target labels. It speaks the feature (with the Conservation old-growth/second-growth suffix), then `Mountain` (`LOC_HUD_MAP_SEARCH_TERMS_MOUNTAIN`), then `Hill` (`LOC_HUD_MAP_SEARCH_TERMS_HILL`), then the flat base terrain (`Coast` / `Lake` via `LOC_TOOLTIP_COAST` / `LOC_TOOLTIP_LAKE`), following Civ V's feature-first order. Unrevealed plots read `LOC_CAI_PLOT_UNEXPLORED` ("Unexplored"), as do `plotName` and the interface-info key, instead of vanilla `LOC_MINIMAP_FOG_OF_WAR_TOOLTIP` ("Uncharted Territory"). On a lake the feature is kept and the base is `Lake`. A non-wonder feature on a mountain that does not imply mountains is kept before `Mountain`. The `plotName` and `feature` keys remain available to other callers.
- Fresh-water access is a cross-cutting Surveyor terrain bucket. Every revealed plot for which `plot:IsFreshWater()` is true increments the localized `LOC_SETTLEMENT_RECOMMENDATION_FRESH_WATER` bucket, even when a natural wonder or feature suppresses the plot's ordinary terrain-shape tokens. This reuses the same API and label as the navigation cursor's `W` information bucket and does not infer fresh water from river presence.
- The remaining Civ V Surveyor behaviors already have Civ VI equivalents: radius 1-5, yields, visible resources, terrain/features/elevation, friendly units, visible enemy units, cities/barbarian camps, unexplored-tile count, live reads, count-first bucket sorting, and distance/direction instance sorting.
- Civ VI intentionally improves on the Civ V module in several areas: radius is isolated per local player, actions are remappable, output uses Civ VI localization, and unit/city labels use shared owner-aware names (including unit formation suffixes).
