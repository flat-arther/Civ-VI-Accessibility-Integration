# Map cursor

[Documentation index](index.md)

## Cursor position and shortcuts

- `navCursor.lua` owns the CAI map cursor:
  - Public movement uses two LuaEvents: `CAICursorMoveTo(plotId, reason)` for absolute moves and `CAICursorMoveDirection(direction)` for hex stepping.
  - `reason` is `"step"` (adjacent hex), `"jump"` (scanner/search), `"select"` (unit/city selection), or `"snap"` (post-move/initial placement).
  - `CAICursor:MoveTo(plotId, reason)` is the single internal entry point. It updates coordinates and zones, speaks direction on `"jump"` and `"select"`, and fires `LuaEvents.CAICursorMoved(state)` with a state table (`fromPlotId`, `toPlotId`, `distance`, `fromX`, `fromY`, `toX`, `toY`, `reason`).
  - `Map.GetAdjacentPlot(x, y, direction)` returns `nil` when a directional step leaves a non-wrapping map edge. `CAICursor:MoveDirection(...)` retains the current plot and announces `LOC_CAI_NAV_CURSOR_MAP_EDGE` in that case; it does not fire `CAICursorMoved` because no move occurred.
  - Listeners use `state.reason` to decide behavior: PlotToolTip speaks on all reasons except `"select"`. Direction speech is reason-based (`"jump"` and `"select"`), not distance-based.
  - Zone tracking announces continent, owner, territory (XP2 deserts/mountains/seas/lakes/oceans), volcano (XP2), natural wonder, and national park on first entry only.
  - Query-style access remains available through the WorldInput `UI` hijack: `UI.GetCursorPlotID()` and `UI.GetCursorPlotCoord()`.
  - Current implementation stores one global cursor position plus one global zone-memory set (`curX`, `curY`, `lastOwnerZone`, `lastContinentZone`, `lastTerritoryZone`, `lastVolcanoZone`, `lastNationalParkZone`). For hotseat, that state should be split per local player so turn handoff can restore the right plot and zone history before any focus-driven speech resumes.
  - Current default cursor input actions are `CAICursorMoveNorthWest`, `CAICursorMoveNorthEast`, `CAICursorMoveWest`, `CAICursorMoveEast`, `CAICursorMoveSouthWest`, and `CAICursorMoveSouthEast`, bound by default to `Q/E`, `A/D`, `Z/C` with numpad `7/9`, `4/6`, `1/3` as alternate bindings.
- `CAICursorJumpToSelection` is a global world input action bound to `/`. It checks `UI.GetHeadSelectedUnit()` first, then `UI.GetHeadSelectedCity()`, resolves the object's plot with `Map.GetPlot(x, y):GetIndex()`, and raises `LuaEvents.CAICursorMoveTo(plotIndex, "jump")`.
- `CAICursorJumpToCapital` is a navigation-cursor world input action bound to `Ctrl+S`. It resolves the local player's capital through `Players[Game.GetLocalPlayer()]:GetCities():GetCapitalCity()`, converts the city coordinates to a plot index, and raises `LuaEvents.CAICursorMoveTo(plotIndex, "jump")` without changing the current city or unit selection.
  - `CityPanel_CAI` handles `Events.CitySelectionChanged` after bracket-key city selection and requests its `Name` summary from live `GetCityData(city)`; vanilla `CitySupport.lua` supplies `CityName` and `IsCapital`. The selected-capital name uses the same city-name-then-localized-`Capital` ordering and `[NEWLINE]` separator as the cursor city zone's `cityName` plot helper. Do not prepend `[ICON_Capital]` to spoken city names: its text replacement can join directly to the name.
  - CAI city selection replacements use `WorldSelectPreviousCity_CAI` (`[`), `WorldSelectNextCity_CAI` (`]`), and `WorldSelectCapitalCity_CAI` (`\`). They mirror vanilla `WorldInput.lua`: previous/next call `UI.SelectPrevCity(UI.GetHeadSelectedCity())` / `UI.SelectNextCity(UI.GetHeadSelectedCity())`; capital resolves the local capital city and calls `UI.SelectNextCity(capital)`. Use CAI-owned name/description locale keys for these replacement actions; reusing vanilla `LOC_OPTIONS_HOTKEY_GLOBAL_*` labels conflicts in the keybinding UI.
