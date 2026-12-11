# World input and interface modes

[Documentation index](index.md)

## Native input wrapper

- `WorldInput_CAI.lua` wraps vanilla `WorldInput.lua`:
  - CAI installs all `UI` table overrides in one `InstallUIOverrides()` section. Current overrides are `UI.GetCursorPlotID()` and `UI.GetCursorPlotCoord()`.
  - CAI keeps the vanilla `Events.LoadScreenClose` boundary by wrapping `OnLoadScreenClose(...)`; the main game view widget is created and pushed only after the load screen closes.
  - CAI input action entries are records with `Type` and `Action`. Use `Type = "Started"` for repeat-style inputs such as cursor movement, and `Type = "Triggered"` for one-shot inputs such as path info or interface primary action.
  - CAI registers separate dispatchers for `Events.InputActionStarted` and `Events.InputActionTriggered`, while vanilla `WorldInput` keeps its own subscriptions.
  - Interface-mode-specific action records override shared action records for the same action id.
  - `InterfaceInfo` is the Space-bound world action. `WorldInput_CAI.lua` dispatches it to `SpeakActiveInterfacePlotInfo(...)`, which resolves the CAI cursor plot and calls the active `InterfaceInfoHelpers[UI.GetInterfaceMode()]` function.
  - Shared interface widget activation now has a generic event fallback: when the active interface widget does not override `InterfaceWidgetPrimaryAction` or `InterfaceWidgetSecondaryAction`, `WorldInput_CAI.lua` raises `LuaEvents.CAIInterfaceWidgetPrimaryAction(widgetId, plotId)` or `LuaEvents.CAIInterfaceWidgetSecondaryAction(widgetId, plotId)` using the current CAI widget id and the plot id under the CAI cursor.
  - Current default ActionPanel bindings are `ReplaceEndTurn_CAI` on `Ctrl+Space`, `ActionPanelSpeakTurnBlockers` on `Shift+Space`, and `ActionPanelOpenTurnBlockers` on `Ctrl+Shift+Space`; plain Space is reserved for interface-specific information.
  - CAI targeting widgets cover `RANGE_ATTACK`, `CITY_RANGE_ATTACK`, `DISTRICT_RANGE_ATTACK`, `AIR_ATTACK`, `WMD_STRIKE`, `ICBM_STRIKE`, and `COASTAL_RAID`. Return delegates to the matching vanilla execution handler and Escape delegates through vanilla `OnPlacementKeyUp(...)`.
  - Vanilla camera movement has two main paths: continuous camera panning through `UI.PanMap(panX, panY)` / `ProcessPan(...)`, and plot-centering through `SnapToPlot(plotId)` -> `UI.LookAtPlot(plot)`.
  - CAI cursor follow listens to `LuaEvents.CAICursorMoved(x, y, plotId)`, resolves the plot with `Map.GetPlotByIndex(plotId)`, and calls `UI.LookAtPlot(plot)` when the plot is valid. This follows the vanilla snap-to-plot pattern without selecting units/cities or changing interface mode.
  - Do not use `UI.PanMap(...)` for CAI cursor follow; it is designed for analog/held camera pan state and does not naturally target a discrete cursor plot.

## Interface previews and city management

- `GetActiveInterfacePlotInfo(plot)` dispatches by `UI.GetInterfaceMode()` through `InterfaceInfoHelpers[...]`.
- `SpeakActiveInterfacePlotInfo(plot)` is the one-shot speech wrapper for the Space-bound `InterfaceInfo` action. Helpers remain plain functions and return either a string, a list of strings, nil, or `false` when explicit speech was handled by side effect.
- Current supported preview modes include `MOVE_TO`, `CITY_MANAGEMENT`, `DISTRICT_PLACEMENT`, `BUILDING_PLACEMENT`, `RANGE_ATTACK`, `CITY_RANGE_ATTACK`, `DISTRICT_RANGE_ATTACK`, `AIR_ATTACK`, `DEPLOY`, `REBASE`, `FORM_CORPS`, `FORM_ARMY`, `AIRLIFT`, `SACRIFICE_SELECTION`, `KILL_WEAKER_UNIT`, `TRANSFORM_UNIT`, `RESTORE_UNIT_MOVES`, and `NAVAL_GOLD_RAID`. Great Person transfer uses a Unit Panel city list instead of a map preview.
- Ranged, city ranged, district ranged, and air attack helpers call `LuaEvents.CAISpeakCombatPreview()` and return `false`; combat preview speech remains owned by `UnitPanel_CAI.lua`.
- `CITY_MANAGEMENT` interface info is now rebuilt from the same live `CityManager.GetCommandTargets(...)` data that `PlotInfo.lua` uses instead of reading overlay controls:
  - citizen management uses `CityCommandTypes.MANAGE` and reads `PLOTS`, `CITIZENS`, `MAX_CITIZENS`, and `LOCKED_CITIZENS`
  - tile swapping uses `CityCommandTypes.SWAP_TILE_OWNER`
  - tile purchase uses `CityCommandTypes.PURCHASE` plus live `city:GetGold():GetPlotPurchaseCost(plotId)` and local treasury gold
  - speech intentionally does not split compact vs explicit modes; passive preview and explicit `Space` both say the same full plot-state line and omit unavailable states
- `PlotInfo_CAI.lua` now replaces `PlotInfo` and keeps vanilla overlay logic, but listens for the generic `CAIInterfaceWidgetPrimaryAction` and `CAIInterfaceWidgetSecondaryAction` Lua events.
  - It reacts only when `widgetId == "CAIWorldInputCityManagement"`.
  - Primary resolves to purchase first when the purchase lens is active on that plot, otherwise citizen manage; secondary resolves explicitly to tile swap.
  - It wraps vanilla `OnClickCitizen(...)`, `OnClickPurchasePlot(...)`, and `OnClickSwapTile(...)` only to prime a pending action payload with owner, city id, and clicked plot id.
  - Result speech is then driven by matching game events: `CityWorkerChanged(ownerPlayerID, cityID)` for manage, `CityMadePurchase(owner, cityID, plotX, plotY, purchaseType, objectType)` for purchase, and `CityTileOwnershipChanged(owner, cityID)` for swap.
  - Vanilla uses both a 2-arg and a 4-arg `OnCityWorkerChanged` helper signature in different UI files, but CAI's pending manage feedback should treat the event as owner + city only and then speak the pending plot's refreshed state.
  - Purchase matching should agree on owner, city, and purchased plot id. Swap matching should agree on owner and city, then speak the pending plot's refreshed state.
  - It also listens to `LuaEvents.CAICursorMoved` and reuses vanilla `OnSpinningCoinAnimMouseEnter(...)` to play the purchase coin animation when the CAI cursor lands on an affordable purchase plot.

## Targeting and cursor restrictions

- The navigation-cursor boundary applies only to `InterfaceModeTypes.CITY_MANAGEMENT` and follows the selected city's live interaction envelope rather than plot ownership alone:
  - tile-purchase mode necessarily exposes unowned `CityCommandTypes.PURCHASE` targets
  - citizen management exposes workable/specialist plots through `CityCommandTypes.MANAGE`, while `CityCommandTypes.SWAP_TILE_OWNER` can expose a plot currently assigned to a neighboring city; such a plot is outside the selected city's current footprint but still belongs to the local empire
  - base data sets `CITY_MAX_BUY_PLOT_RANGE` to 3, while passive culture acquisition can reach `PLOT_INFLUENCE_MAX_ACQUIRE_DISTANCE` 5; local-player ownership is too broad because it includes other cities, while the selected city's current plot assignment alone is too narrow because it excludes purchase and swap targets
  - use plots assigned to the selected city as the traversal backbone and add live manage, purchase, swap, and scenario-specific action plots as explicit exceptions
  - CAI enforces the envelope at `CAICursor:MoveTo(...)`, the common step/jump choke point, so scanner jumps, bookmarks, and other cursor moves cannot bypass the lock; a rejected move retains the current plot and announces the localized city-management boundary
  - live selected-city membership is checked with `Cities.GetPlotPurchaseCity(plot)` so a newly purchased tile remains admitted even while `Map.GetCityPlots():GetPurchasedPlots(city)` is briefly stale; action plots come from the authoritative city-management helper
  - `WorldInput_CAI.lua` invalidates and revalidates the scope on interface-mode entry, selected-city changes, purchases, worker changes, tile-owner swaps, and local-player changes; if the current cursor is outside the new envelope, it moves to the selected city center with the internal `scope` move reason
- Non-attack targeting/destination helpers use shared `CAIInterfaceTargets` target resolution. Space says `Valid` plus the plot target label, `Invalid target` when the CAI cursor is not on an eligible plot, and for `FORM_CORPS` / `FORM_ARMY` appends `formation target` after the target unit name.
- **WorldInput interface-mode rework (2026-09-30):** `CreateModeWidgetData` builds common labels, Escape, exit speech and Enter dispatch for targeting, district/wonder placement, and city management. The mode table retains each vanilla action/cancel callback. Movement, city management's cross-context action events, and World Builder keep their distinct activation paths. Enter on targeted modes resolves `CAICursor:GetPlotId()` and uses `CAIInterfaceTargets.GetTargetAtPlot(plot, true)` to query live targets without the scanner/readout cache; invalid targets speak `LOC_CAI_PLOT_INTERFACE_INVALID_TARGET` and leave the interface open. Unit ranged Enter also checks vanilla `UnitManager.CanStartOperation`; city/district ranged Enter checks `CityManager.CanStartCommand`; placement checks `IsSelectionAllowedAt` before calling vanilla.
- Vanilla `WorldInput.lua` `OnMouseUnitRangeAttack` calls `UnitRangeAttack(UI.GetCursorPlotID())`; `UnitRangeAttack` deselects the unit when `UnitManager.CanStartOperation(... RANGE_ATTACK ...)` fails and *always* returns to `SELECTION`. CAI's shared guard now prevents that invalid call. `InstallUIOverrides()` in `inGameHelpers_CAI.lua` overrides `UI.GetCursorPlotID()` with the CAI navigation cursor while active, so valid vanilla callbacks receive the guarded plot. Vanilla city/district ranged handlers remain in mode when their command cannot start. Other handlers retain their distinct war-confirmation, WMD-confirmation, purchase-placement and scenario behavior.
- District/wonder cursor previews now read the same `Buildable` / `Purchasable` target classification as the Valid Targets scanner. Target cache construction publishes plot membership before rendering placement scanner labels, because those labels request interface info, which looks up that membership. Formation targets still come from `UnitCommandResults.UNITS`. Ranged, city ranged, district ranged, air attack, WMD/ICBM, coastal raid, and Royale Grieving Gift cursor readouts now append Valid or Invalid target; the four attack modes keep their explicit Space combat preview in `UnitPanel_CAI.lua`. In-game verification was subsequently closed by the user.

## Movement and targeting modes

- `WorldInput_CAI.lua` exposes both move mode and district placement mode through CAI `InterfaceMode` widgets; district placement uses the same Escape / primary-action widget pattern as move mode, but routed to `OnMouseDistrictPlacementCancel()` and `OnMouseDistrictPlacementEnd()`.
- `WorldInput_CAI.lua` also exposes targeting widgets for `RANGE_ATTACK`, `CITY_RANGE_ATTACK`, `DISTRICT_RANGE_ATTACK`, `AIR_ATTACK`, `WMD_STRIKE`, `ICBM_STRIKE`, `COASTAL_RAID`, `DEPLOY`, `REBASE`, `FORM_CORPS`, `FORM_ARMY`, `AIRLIFT`, `SACRIFICE_SELECTION`, `KILL_WEAKER_UNIT`, `TRANSFORM_UNIT`, `RESTORE_UNIT_MOVES`, and `NAVAL_GOLD_RAID`. Return delegates to the matching vanilla execution function, and Escape delegates through vanilla `OnPlacementKeyUp(...)`. It intentionally has no Great Person transfer widget.
- Base-game interface modes that still do not have CAI world-input widgets fall into two groups:
  - World-input-light modes whose useful information lives elsewhere:
    - `MAKE_TRADE_ROUTE` - `WorldInput.lua` only changes cursor; route choice and route details live in `Choosers/TradeRouteChooser.lua` plus related city-banner trade selection hooks.
    - `PLACE_MAP_PIN` - `WorldInput.lua` only changes cursor and commits placement; the user-facing flow lives in `Popups/MapPinListPanel.lua`.
    - `SPY_CHOOSE_MISSION` and `SPY_TRAVEL_TO_CITY` - `WorldInput.lua` only resets cursor/lens; chooser content lives in `Choosers/EspionageChooser.lua` and `Popups/EspionagePopup.lua`.
    - `FULLSCREEN_MAP` - visible content lives in `FullscreenMapPopup.lua`.
    - `VIEW_MODAL_LENS` - world input only routes clicks; active lens labels and state live in `MinimapPanel.lua`, `Panels/ModalLensPanel.lua`, and other HUD listeners.
    - `CITY_SELECTION` - `WorldInput.lua` only resets cursor; the mode is entered by `Panels/CityPanelOverview.lua` and coordinated with `Panels/ModalLensPanel.lua`.
    - `CINEMATIC` and deprecated `NATURAL_WONDER` - world input only toggles fixed tilt / cursor state; actual content lives in cinematic popups such as `NaturalWonderPopup.lua`, `WonderBuiltPopup.lua`, and `ProjectBuiltPopup.lua`.
  - Modes with little or no normal gameplay payload in world input:
    - `SELECTION` - ambient/default world mode. Useful speech is already split across CAI cursor reads, plot tooltip, scanner, surveyor, unit panel, city panel, and notification/HUD readers rather than a dedicated world-input widget.
    - `DEBUG` and `WB_SELECT_PLOT` - debug / World Builder only.
- Expansion world-input replacements add interface modes that CAI currently does not mirror:
  - Expansion 1 adds `PARADROP` and `PRIORITY_TARGET` in `DLC/Expansion1/UI/Replacements/WorldInput_Expansion1.lua`. Expansion 2 includes that XP1 replacement layer too.
  - Expansion 2 adds `BUILD_IMPROVEMENT_ADJACENT` and `MOVE_JUMP` in `DLC/Expansion2/UI/Replacements/WorldInput_Expansion2.lua`.
  - Unlike city management, these four expansion modes are true world-input-owned target-selection modes. Their visible payload is built directly by the world-input replacement itself from `UnitManager.GetCommandTargets(...)` or `UnitManager.GetOperationTargets(...)` plus placement / movement overlays, so CAI should eventually add first-class interface widgets for them rather than delegating them to another popup or panel.

## Interface Modes

- `InterfaceModeTypes.MOVE_TO` — unit movement mode
- `UI.GetInterfaceMode()` — returns current interface mode
- `UI.SetInterfaceMode(mode)` — changes interface mode

## WorldInput interface-mode extraction (2026-10-05)

- `CAIWorldInputModes.Create(mgr, context)` owns mode descriptors and widget construction. WorldInput passes native functions directly after its selected vanilla/DLC/scenario include; module code does not resolve context-local callbacks through `_G`. The existing target resolver remains authoritative and range/placement predicates run after target lookup.
- WorldInput retains action dispatch, current widget ownership, World Builder exclusion, movement cleanup, stack removal/destruction and city-scope invalidation/repositioning. The controller returns no widget for unsupported modes; city management deliberately has no primary action override.
- Verified vanilla `OnPlacementKeyUp` consumes Escape and returns to SELECTION; district/building modes retain their dedicated native cancellation callbacks. Pirates retains `IsTargetPlot` and script command subtypes from its native replacement. These contracts were checked against decompiled WorldInput and WorldInput_PiratesScenario; no bindings or engine behavior were added.
