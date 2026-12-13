# Chat

[Documentation index](index.md)

## Chat panel findings

- `Assets/UI/Popups/ChatPanel.lua` owns four main behaviors: send/edit target handling, incoming chat history, clickable map-pin chat entries, and the player-action / kick-vote area.
- The in-game chat parser path matches staging-room behavior through shared helpers: `ParseInputChatString(...)` handles `/g`, `/t`, `/w`, and `/help`, and `PlayerTargetToChatTarget(...)` converts the player-target model into the `Network.SendChat(...)` tuple.
- `/help` uses two different vanilla outputs:
  - `ChatPrintHelpHint(...)` seeds the one-line hint near the input.
  - `ChatPrintHelp(...)` prints the full help text into chat history.
- Clickable map pins are transmitted as `[pin:<playerID>,<pinID>]`. `OnChat(...)` special-cases that token and resolves the live pin through `GetMapPinConfig(...)`.
- `BuildPlayerList()` is the durable rebuild choke point for the player-actions area. Vanilla chat already calls it for kick-vote changes, player connect/disconnect, host migration, player-info changes, and game-config changes.
- `OnMapPinPopup_RequestChatPlayerTarget()` only needs the current target state; the base screen answers by calling `PlayerTargetChanged(m_playerTarget)`.
- A `ChatPanel` include-after wrapper cannot directly reuse base locals like `m_playerTarget`, so `ChatPanel_CAI.lua` needs its own mirrored target/history state and should reuse the global helper functions instead of trying to mutate the base locals.

## Chat history, player list and kick votes

- `Assets/UI/Popups/ChatPanel.lua/.xml` is the in-world multiplayer chat surface mounted inside WorldTracker's `ChatPanelContainer`, not a standalone modal. Base layout is a compact bottom-left tracker card (`294x118` plus border) with a `ChatLogPanel` scroll area, a target `PullDown` styled as `ChatPullDown`, expand/contract buttons, and a drag-resize handle. In Play By Cloud the normal chat card is hidden and replaced by a minimal `PlayByCloudPanel` that only exposes the show-player-list toggle.
- Sighted chat usage is primarily mouse and keyboard-enter based: type into the `ChatEntry` edit box owned by the `ChatPullDown` style, press Enter to send, switch target with the pulldown (`To All`, `To Team` when applicable, or a human player whisper target), click expand/collapse, or drag the bottom-right resize handle. Target changes also recolor the edit box through `PlayerTargetLogic.lua` (`ChatMessage_Global`, `ChatMessage_Team`, `ChatMessage_Whisper`) and can be changed with slash commands parsed in `ChatLogic.lua` (`/g`, `/t`, `/w`, `/help`).
- Chat history is a bottom-growing stacked log of plain text rows plus special map-pin rows. Normal messages are rendered as `player name: text`, with whisper rows including the target name. Messages containing `[pin:x,y]` become `MapPinChatEntry` rows with a clickable pin-name button that calls `UI.LookAtPlot(hexX, hexY)`. The panel auto-scrolls only once the history exceeds the visible log height, and it seeds the log with `LOC_CHAT_HELP_COMMAND_HINT`.
- Accessible map-pin chat rows retain owner/pin ids and resolve the live pin again on activation, then move the navigation cursor through `LuaEvents.CAICursorMoveTo(plotIndex, "jump")`; camera movement follows through the shared cursor listener. Their message-buffer append includes `{ x = hexX, y = hexY }` as the third `CAIAppendToMessageBuffer` argument, so the ordinary message-buffer move-to action can jump to the shared pin location even after the chat panel closes.
- The adjacent `PlayerListPanel` is a separate toggleable side panel offset to the right of chat. It lists current human / connected players as `PlayerListEntry` pulldowns with a connection-status icon, player name, and a status label from `NetConnectionIconLogic.lua`. Per-player pulldown actions are conditional: host kick, start kick vote, and friend request. The panel may also append an Invite button and an EOS/crossplay join-code row whose text copies to the system clipboard on click.
- Kick-vote flow is another side panel (`KickVotePanel`) using `VoteKickPlayerEntry` rows with a title plus Yes/No buttons. Starting or completing a vote also writes chat-log lines. The local player only sees live vote buttons when they are neither the target nor the initiator.
