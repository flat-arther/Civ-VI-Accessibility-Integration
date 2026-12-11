# Game state, engine events and Lua events

[Documentation index](index.md)

## Events

### Engine Events (Events.*)

- `Events.InputGestureRecorded` — fired when gesture recording captures a key combo
- `Events.InputActionTriggered` — fired when a bound input action is triggered
- `Events.InterfaceModeChanged` — fired when interface mode changes (e.g. MOVE_TO)
- `Events.UserAcceptsEULA` — EULA accepted
- `Events.UserConfirmedClose` — user confirmed app exit
- `Events.UserRequestClose` — user requested app exit
- `Events.FrontEndPopup` — frontend popup requested (256 char limit)

### Lua Events (LuaEvents.*)

- `LuaEvents.CAIEndTurn` — CAI custom: triggers end turn
- `LuaEvents.CAICursorMoveTo(plotId, reason)` — CAI custom: unified cursor move request. Reason is `"step"`, `"jump"`, `"select"`, or `"snap"`. Speaks direction when distance > 1. Always fires `CAICursorMoved`.
- `LuaEvents.CAICursorMoveDirection(direction)` — CAI custom: directional cursor step; resolves the adjacent plot and calls `MoveTo` with reason `"step"`.
- `LuaEvents.CAICursorMoved(state)` — CAI custom: emitted after every cursor move. `state` is a table with `fromPlotId`, `toPlotId`, `distance`, `fromX`, `fromY`, `toX`, `toY`, `reason`. Listeners use `state.reason` to decide behavior (e.g. PlotToolTip speaks on `"step"`/`"jump"`, silent on `"select"`/`"snap"`).
- `LuaEvents.CAIWorldTrackerShowChat()` — CAI custom: asks `WorldTracker_CAI.lua` to force the vanilla in-game chat panel visible and re-realized before CAI pushes its own accessibility panel.
- `LuaEvents.MainMenu_ShowAdditionalContent` — opens mods screen
- `LuaEvents.MainMenu_UserRequestClose` — main menu exit request
- `LuaEvents.MainMenu_LaunchError` — game launch error
- `LuaEvents.MultiplayerPopup` — multiplayer popup (no char limit)
- `LuaEvents.FrontEndPopup_CloseConfirmationWithoutAction` — popup closed without action
- `LuaEvents.OnRaisePopupInGame` — raises an in-game popup dialog

## Game State

- `GameConfiguration.GetGameState()` — returns current state
- `GameStateTypes.GAMESTATE_PREGAME` — pre-game state constant
