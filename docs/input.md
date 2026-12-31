# Keyboard input and bindings

[Documentation index](index.md)

Check the bindings below before adding shortcuts. See also [world input](world-input.md), [unit actions](units.md), [survey controls](surveyor.md) and [online pause](pause-menu.md).

## Safe Mod Keys

- With Detailed Map Tacks, Shift+M (`CAIMoveMapTac`) starts [moving a map tack](map-pins.md#moving-a-tack-with-detailed-map-tacks). Navigate to preview, press Enter to move or swap, or Escape to cancel.

- `LuaEvents.CAICursorMoved(state)` supplies the wrap-aware hex distance in `state.distance`. WorldInput centers every cursor movement with the instant overload `UI.LookAtPlot(x, y, 0, 0, true)`, so jumps and directional steps share the same snap behavior. When the distance is greater than 10 hexes, it then calls `UI.PlaySound("Camera_Whoosh")`. The event name is the Wwise event declared in the installed `Base/Platforms/Windows/audio/Ambiences.txt` and `Ambiences.xml`; the bank contains four underlying `Camera_Whoosh_0..3` wave variants, but callers use the parent event name.

- World Builder map widget reserves unmodified `Keys.L` on key-up for brush lock (key-up avoids repeat toggles). `LuaEvents.CAICursorMoved` supplies `fromPlotId` and `toPlotId` after coordinates change. While locked and CAI/World Builder are active, WorldInput passes the destination explicitly to `WBEditCursorPlot(true, plotId)`, bypassing M's marked source for automatic painting. The existing placement bridge reads live tool parameters, retains visibility result handling, and closes an undo block per move. Toggling on itself does not paint; jumps also paint their destination. Confirmed against `decompiled/Assets/UI/WorldBuilderPlacement.lua` `OnPlotSelected` and `cursor_CAI.lua` movement dispatch. `docs/Civ6Docs.md` is absent in this checkout.

- `CAIZoomIn` / `CAIZoomOut` are configurable World actions on Alt+= / Alt+-, dispatched as `Started` through WorldInput's shared action map. The existing keyboard gesture tokens are `LOC_OPTIONS_KEY_PLUS` (the equals key, not numpad plus) and `LOC_OPTIONS_KEY_MINUS`; these Alt combinations are distinct from scanner slot gestures. Vanilla `WorldInput.lua` uses `UI.GetMapZoom()` and `UI.SetMapZoom(value, 0.0, 0.0)`, subtracting 0.1 for zoom in and adding 0.1 for zoom out. CAI uses 0.05 (five percentage point) steps, reads live zoom before each adjustment, clamps the requested zoom to 0..1, and reports rounded `(1 - requestedZoom) * 100` through `Speak`, so fully zoomed in is 100 percent. User testing showed that reading `UI.GetMapZoom()` immediately after `UI.SetMapZoom()` announces the previous level (including a wrong-direction announcement after reversing); announce the clamped request instead of the immediate readback. Both zoom actions play `UI.PlaySound("Play_UI_Click")`, matching existing WorldInput action feedback; load-time zoom initialization does not play a click. The wrapped `OnLoadScreenClose` sets zoom to 0 after initializing the game view only when `CAI.Active ~= false`, matching the existing action-dispatch activation guard. When CAI is inactive, this startup zoom and its accompanying camera snap are skipped. Both initialization and manual adjustments use `SetCAIMapZoom`: immediately after `UI.SetMapZoom`, resolve `UI.GetCursorPlotID()` and snap with `UI.LookAtPlot(x, y, 0, 0, true)` to refresh positioned audio without moving the logical cursor or announcing the tile. Zero in LookAtPlot preserves zoom; the instant call matches vanilla NaturalWonderPopup and existing cursor-step behavior. Missing cursor plots log a warning. PR-7 documents close/mid/far native targets 0/0.25/1, corresponding to CAI percentages 100/75/0: nearby positioned detail, terrain/city middle ambience, and wind with prominent unit action. Its audio-bank analysis reports a four-second camera-height audio ramp; README notes that audio can take several seconds to settle. The actions work in game; the corrected percentage announcement, limits, and rapid presses still need retesting. `docs/Civ6Docs.md` is absent; the local reference is `docs/Civ-6-Documentation`, with API stubs under `docs/civ6 ide helpers/Objects/UI.lua`.

- `TopPanel_CAI.lua` owns `UI_TopPanelSpeakCityWarnings` / `UI_TopPanelSpeakCityWarningsDetails` through its existing `InputActionStarted` handler. Both scan the same live warning set; H counts distinct affected cities, Shift+H concatenates the count and alphabetically sorted city warning lines with `[NEWLINE]` into one `Speak(..., true)` call, per user request. Empty empires and empires with no warnings have separate localized messages. Low loyalty is detected from the level's `GrowthChange < 1` / `YieldChange < 0`, preserving the warning while loyalty recovers; negative loyalty per turn is reported independently. No panel selection, focus change, or cached report data is involved.

- Empire city-warning readers use configurable World actions on H / Shift+H. CAI already moves Fortify Until Healed to Alt+H (`CAIFortifyUntilHeal`); vanilla's original default is H. Follow the existing CAI input-action dispatch, not a raw key handler.
- City warning sources verified in vanilla `CitySupport`, `CityPanelOverview`, XP1 `CityPanelCulture`, and XP2 `CityPanelPower`: `GetHousingGrowthModifier()` is a multiplier (0 = halted, up to 0.5 = slowed); happiness labels come from `GameInfo.Happinesses[GetHappiness()].Name`, with negative live happiness growth/non-food-yield modifiers identifying penalties. `GetTurnsUntilStarvation() ~= -1` identifies starvation. Loyalty uses `GetLoyaltyLevel()` / `GameInfo.LoyaltyLevels` plus negative `GetLoyaltyPerTurn()` even before the level becomes harmful. Power is a warning only when `GetRequiredPower() > 0` and `IsFullyPowered()` is false. Occupation is excluded from H/Shift+H warnings by user request. The count wording is `{1_Count} city warnings`, still counting each affected city once. Siege uses the owning player's district collection `FindID(city:GetDistrictID()):IsUnderSiege()` (lookup can legitimately fail during city transitions). These reads need no open city panel or report and must enumerate only the current local player's cities.

Keys confirmed safe to bind in mods without conflicting with game defaults:

- `Keys.VK_TAB` — not bound by default in game
- `Keys.VK_HOME`, `Keys.VK_END` — not bound by default
- `Keys.VK_PRIOR` (Page Up), `Keys.VK_NEXT` (Page Down) — not bound by default
- `Keys.VK_NUMPAD1` through `Keys.VK_NUMPAD9` — hex grid navigation
- `Keys.VK_OEM_2` / `/` — CAI global cursor-to-selection action
- `Keys.VK_SPACE` — safe for checkbox toggle (game uses for other contexts)
- `Keys.VK_RETURN` — safe for button activation
- `Keys.VK_DELETE` — safe for focused, context-specific destructive row actions; bind it only where the focused item can perform that action and put irreversible actions behind confirmation where appropriate
- `Keys.VK_ESCAPE` — standard cancel/close
- `Keys.A` through `Keys.Z` — letter keys (use with IsControl for shortcuts like Ctrl+A)
- `Keys["0"]` through `Keys["9"]` — number-row digit keys. Access them with the string-index form: `Keys.1` is not a valid Lua identifier, and the digit key codes are stored under the string keys `"0"`..`"9"` (the input-help `KEY_NAMES` table and `LOC_OPTIONS_KEY_0..9` confirm this). Separate from `Keys.VK_NUMPAD0..9` (the numpad).

## Input System

### Input (global)

- `Input.GetActionId(name)` — returns numeric action ID for a named action
- `Input.GetActionCount()` — total number of registered input actions
- `Input.GetActionName(actionId)` — returns LOC key for action name
- `Input.GetActionCategory(actionId)` — returns LOC key for action category
- `Input.GetActionDescription(actionId)` — returns LOC key for action description
- `Input.ShouldShowActionKeybinding(actionId)` — whether this action appears in keybinding UI
- `Input.GetGestureDisplayString(actionId, index)` — human-readable key string for binding (index 0 = primary, 1 = alt); nil if unbound
- `Input.BindAction(actionId, index, gesture)` — binds a gesture to an action
- `Input.ClearGesture(actionId, index)` — clears a binding
- `Input.BeginRecordingGestures(exclusive)` — starts capturing key input for binding; fires `Events.InputGestureRecorded` when captured. Works at engine level below Lua input handlers.
- `Input.StopRecordingGestures()` — stops gesture capture
- `Input.ClearRecordedGestures()` — clears captured gestures
- `Input.SetActiveContext(context)` — sets the active input context (e.g. `InputContext.Startup`)
  - `InputContext` is defined by `Assets/UI/Scripts/InputSupport.lua`; it is not an engine global guaranteed in every Lua context. CAI widgets should normally leave context ownership to the UI manager's GameView/focus lifecycle. Notification Center and Tutorial Goals must not switch to `InputContext.Shell` themselves: doing so duplicates manager behavior and previously caused a nil-index crash in contexts that did not include `InputSupport`.
  - Civ VI Lua globals are context-local. `IsTutorialRunning()` is defined by `Civ6Common.lua`, not by the engine. Vanilla `NotificationPanel.lua` does not include `Civ6Common`, so its wildcard `NotificationPanel_CAI` extension explicitly includes it before `SetTutorialAlwaysReceiveInput()` uses that function. Without the include, Notification Center crashes before being pushed.
- Vanilla English key names in `Assets/Text/en_US/UI_Options_Text.xml` use symbol-only values for 12 `LOC_OPTIONS_KEY_*` tags: underscore, semicolon, the equals key (`LOC_OPTIONS_KEY_PLUS`), comma, minus, period, slash, tilde, left bracket, backslash, right bracket, and quote. CAI overrides these through an English `UpdateText` SQL file so gesture display strings contain spoken names that screen readers announce without an all-symbols verbosity setting.
- CAI hotkey categories in `src/data/hotkey_config_CAI.xml` are intentionally split by task instead of one broad CAI bucket. Current narrow buckets are `CAI_MESSAGE_BUFFER`, `CAI_NAVIGATION_CURSOR`, `CAI_WORLD_SCANNER`, `CAI_SURVEYOR`, and `CAI_INFORMATION`; the existing `CAI_UNIT`, `CAI_GLOBAL`, `CAI_UI`, `CITY`, `CAI_ONLINE`, and `CAI_LENSES` categories remain separate.
- The `CITY` hotkey category should expose only compact city-panel actions, not overview-tab navigation. As of 2026-07-10 the kept CAI city actions are `CityToggleOverview`, `CityManageCity`, `CityPurchaseWithGold`, `CityPurchaseWithFaith`, `CityChangeProduction`, and `CityChangeCitizenYieldFocus`; the old overview-tab actions (`CityOpenBuildings`, `CityOpenLoyalty`, `CityOpenPower`, `CityOpenReligion`, `CityOpenAmenities`, `CityOpenHousing`, `CityOpenCitizens`) plus the separate `CityPurchaseTile` / `CityManageCitizens` entries are intentionally not registered in the hotkey UI.
- For CAI unit hotkeys, keep the hotkey surface aligned with vanilla `VisibleInUI`. If a `UnitOperations.xml` or `UnitCommands.xml` row is hidden there, do not register a CAI `InputActions` row for it and do not assign a `HotkeyId`, or it will appear in the keybinding UI even though vanilla intentionally hides it.
- Avoid exposing duplicate keybinding entries for the same user action. In particular, `UNITOPERATION_UPGRADE` already covers unit upgrading in the keybinding UI, so CAI should not also expose a separate `UNITCOMMAND_UPGRADE` binding row.
- UI-manager base widgets reserve `Shift+F1` for speaking only the focused widget's installed input bindings and `Shift+F2` for speaking the complete manager focus path from root to focused leaf. These are direct widget bindings, not configurable world `InputActions`; input bubbles from the focused leaf so the base action runs on the actual focused widget.

## Unit action exclusions

- Also avoid exposing unit actions whose vanilla UI expands one action id into multiple concrete choices or collapses several DB rows into one chooser. Confirmed examples are `UNITOPERATION_BUILD_IMPROVEMENT`, `UNITCOMMAND_ENTER_FORMATION`, `UNITOPERATION_WMD_STRIKE`, and the offensive-spy mission operations.

## ContextPtr

- To receive input in a LUA context, set a function to be a callback handler.
The handler function should return true if the input was handled.
The handler function should return false if the input was not handled or it was handled but should be considered by other inputs.
Once input is marked as handled (true), no other controls (or contexts) within that root context will receive input. But other controls/contexts within other root contexts will receive a chance to handle the input, despite if it was marked has handled (true) in a different root context.
(NOTE: Root contexts are set via C++, chances are you are working within a single root context.)
Only one input handler callback can be set per context.
There are two types of handlers that can receive input.
Simple Handler
The simple handler will callback when input occurs passing in 3 parameters:
function InputHandler( uiMsg, wParam, lParam )
The uiMsg will be the type of input (keyboard, mouse, pointer, etc…), wParam and lParam will be values that have meaning, based on the type of input that comes in.
To set the handler call SetInputHandler() on the context, passing in the name of function to receive input.
ContextPtr:SetInputHandler( InputHandler );
Example
function InputHandler( uiMsg, wParam, lParam )
if (uiMsg==KeyEvents.KeyDown) then
if (wParam==Keys.VK_ESCAPE) then
OnBack();
return true;
end
end
if (uiMsg==MouseEvents.MouseMove) then        
InspectWhatsBelowTheCursor();
return true;
end
return false;
end
ContextPtr:SetInputHandler( InputHandler );
Extended Handler
The extended handler works almost the same as the simple handler except that it receives a single parameter which is a table of input information:
function InputHandler( inputStruct )
The inputStruct is the same one as "InputStruct" defined in ForgeUI. It allows for detailed querying of the input through various functions.
To set the input handler:
ContextPtr:SetInputHandler(
InputHandler, true );
InputStruct functions include:
Function
Returns
Description
GetFlags
number
Return the low level bit-flags the input system is using.
GetKey
number
Obtain the AppHost key code.
GetMessageType
number
The type of input message contained in this instance of the structure.
Values include:
KeyEvents.KeyDown
KeyEvents.KeyUp
MouseEvents.LButtonDown
MouseEvents.LButtonDoubleClick
MouseEvents.LButtonUp
MouseEvents.MButtonDown
MouseEvents.MButtonDoubleClick
MouseEvents.MButtonUp
MouseEvents.PointerDown
MouseEvents.PointerUp
MouseEvents.RButtonDown
MouseEvents.RButtonDoubleClick
MouseEvents.RButtonUp
GetMouseDX
number
Obtain the horizontal delta for the mouse since the last frame of input.
GetMouseDY
number
Obtain the vertical delta for the mouse since the last frame of input.
GetTouchID
number
The unique ID associate with this touch generating an event.
GetWheel
number
Get mouse wheel value
GetX
number
Horizontal coordinate for this mouse or touch event.
GetY
number
Vertical coordinate for this mouse or touch event.
IsShiftDown
bool
Is the shift key held down?
IsControlDown
bool
Is the control key held down?
IsLButtonDown
bool
Is the left mouse button (or touch equivalent) down?
IsRButtonDown
bool
Is the right mouse button down?
IsMButtonDown
bool
Is the middle mouse button (commonly the mouse wheel) down?
IsAnyButtonDown
bool
Is the left, right, or middle mouse button down?

## UI-opening input-action eligibility

- CAI's `UI_CAIOpen*` actions delegate to vanilla toggle actions only after checking the same live gate used by their owning HUD context. A failed open must call `Speak(Locale.Lookup(...))`; silently returning leaves a screen-reader user unable to distinguish an unavailable screen from a broken binding.
- `LaunchBar.lua` gates Technology and Civics by capability. Government, Religion, Great People, and Great Works additionally use live launch-button visibility; the Government button is disabled during anarchy and its tooltip contains the remaining-turn reason. Great People, Great Works, and Espionage also honor the vanilla `DISABLE_*_HOTKEY` global parameters.
- Government unlocks after the local culture component reports at least one unlocked policy. Religion unlocks after Faith becomes available. Great Works unlock when an owned city building contains a Great Work; vanilla keeps that screen unlocked after the first discovery. Therefore CAI should use the live LaunchBar control state rather than independently caching displayed or historical values.
- `PartialScreenHooks.lua` unlocks City-States after `Players[local]:GetDiplomacy():HasMet(...)` succeeds for an alive minor, Trade Overview after `GetOutgoingRouteCapacity() > 0`, and Espionage after `GetSpyCapacity() > 0`. Each also has its corresponding game capability gate.
- `UI_CAIOpenCityStates` is handled directly by the `PartialScreenHooks_CAI` `InputActionStarted` wrapper, alongside the other partial-screen actions. After the live contact check, call included `CheckCityStatesUnlocked(localPlayer)` to update vanilla's private cache, then call the actual `OnToggleCityStates()` open function and preserve the click sound.
- The Gathering Storm World Congress ribbon button requires `CAPABILITY_WORLD_CONGRESS` and `Game.GetEras():GetCurrentEra() >= GlobalParameters.WORLD_CONGRESS_INITIAL_ERA`. `GameInfo.Eras[GlobalParameters.WORLD_CONGRESS_INITIAL_ERA].Name` supplies the localized configured era name for failure speech.
- The WorldTracker research/civic chooser hotkeys are blocked while `IsTutorialRunning()` is true and while the corresponding live tracker controls are hidden or disabled. Minimap map search and lens opening are blocked without a local player, during district placement, or in World Builder; lens and map-pin controls add their own capability/visibility/disabled gates. Realtime in-game chat requires the Chat feature and network multiplayer.
