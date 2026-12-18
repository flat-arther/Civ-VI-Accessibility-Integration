# Emergencies and World Congress

[Documentation index](index.md)

## Emergency participation

Ctrl+W opens the emergency tracker. Activating an entry raises `WorldCrisisTracker_EmergencyClicked`. In Rise and Fall the tracker, notification click and `Events.EmergencyAvailable` all reach the native `OnCrisisReceived`. It calls `FetchData` and queues the popup only if the lookup succeeds. CAI captures that return value before the popup opens. Gathering Storm passes its data to `ShowEmergency` and delays display. Both paths build the dialog on show and clear the data on close or hide.

Use Tab or the arrow keys to review the details and choose a button. Enter activates the selected button. Join is the default for a pending invitation. The buttons click the native Join, Reject or OK controls.

`scripts/Test-WorldCrisisPopup.lua` exercises both callback paths with the production dialog. In game, check a pending invitation from the tracker and at turn end, confirm the chosen response takes effect, then reopen an ongoing emergency to check OK.

## World Congress popup

- Gathering Storm's World Congress UI is split across three standalone popup contexts under `decompiled/DLC/Expansion2/UI/Additions/`:
  - `WorldCongressIntro.lua/.xml`: a full-screen intro banner with title, two centered body paragraphs, and one `Continue` button. It opens on `Events.WorldCongressStage1/Stage2`, and `Escape`, `Enter`, and the `EndTurn` action all dismiss it into the main congress popup.
  - `WorldCongressPopup.lua/.xml`: the main congress screen. It is a full-screen framed overlay with a fixed left member ribbon (`CongressMembers`), a centered title + Favor total, a large central content frame, bottom navigation buttons, a top launch-bar strip with `World Congress` and `Diplomacy` buttons, and a close button in the top-right corner.
  - `WorldCongressBetweenTurns.lua/.xml`: the between-turns waiting banner shown after the player submits votes in single-player. It shows a vertical list of leader portraits with `Waiting` / `Submitted` status rows and a centered status line until all players finish.
  - Between-turn roster accessibility must not treat the local `WorldCongressStage1/2` callback as proof that the visible rows are gone. Vanilla clears its private stage/player lookup tables on that callback, but the already-created row controls and centered status can remain visible. CAI retains explicit `{ playerID, row }` records for the lifetime of the visible popup, replacing them on `OnShow` and clearing them on actual hide. Player identity comes from `LeaderIcon:GetToolTipString(playerID)`, preserving vanilla's met/unmet and multiplayer naming rules; the row's live `Label` supplies its changing `Waiting` / `Submitted` text.
- Main popup stages and phases:
  - stage 1 = regular session voting
  - stage 2 = special session / emergency voting
  - stage 4 = out-of-session review
  - while in session, the popup uses two phases: phase 1 is vote entry, phase 2 is a summary/confirmation screen before submission
- Sighted stage-1 / stage-2 layout:
  - left column: one portrait tile per alive major civ, wrapping vertically, with Favor and sometimes grievance values beneath the portrait
  - main body: a scrollable stack of framed cards
  - bottom buttons: `Prev`, `Next`, `Pass`, `Submit`, or `Return` depending on stage/tab
  - the active screen title also shows the local player's remaining spendable Diplomatic Favor on the right
- Resolution cards (`ResolutionItem`) are visually rich and stateful:
  - title + icon + description
  - two large A/B outcome slots
  - each outcome has a separate up/down vote widget with live vote count and incremental Favor cost
  - a target selector under the chosen outcome, using either a normal pulldown or a player pulldown with civ + leader icons
  - favored/disfavored player badges showing how many leaders prefer each side
  - a `MoreInfo` button whose tooltip summarizes how this same resolution went the previous time it appeared
  - visual selection state is shown by swapping frame textures and line colors once the player has both chosen an outcome and selected a target
- Discussion / emergency proposal cards (`ProposalItem`, `EmergencyProposalItem`) show:
  - title, description, target leader or proposal-type icon
  - a single vote widget for up/down support during an active session
  - expandable emergency details outside a session
  - in the `Available Proposals` review tab, a checkbox-style selector is used instead of live voting so the player chooses which emergency proposals to submit for a future special session
- Review mode (stage 4) has three top tabs:
  - `Last Session Results`: shows passed/failed resolutions and discussions, with expandable per-player vote breakdowns
  - `Active Effects`: shows currently active resolutions and how many turns remain
  - `Available Proposals`: shows emergencies/special-session proposals the player can currently submit
- Input and launch behavior:
  - the HUD congress button (`CongressButton.lua`) either resumes the live congress session or opens the results/review popup when congress is not in session
  - the main popup's `DiploButton` opens diplomacy directly from the congress overlay
  - clicking leader portraits in the left ribbon opens diplomacy for that leader when met
  - `Enter` advances from phase 1 to phase 2, or submits on the confirmation screen; in review mode it activates the visible submit/return path
  - `Escape` closes the popup; the close button mirrors that behavior

## Vanilla Gathering Storm World Congress voting flow

- `DLC/Expansion2/UI/Additions/WorldCongressIntro.lua` opens a blocking introduction on `Events.WorldCongressStage1`. The visible action is `Begin Voting`; clicking it dequeues the intro and fires `LuaEvents.WorldCongressIntro_ShowWorldCongress`, which opens `WorldCongressPopup` at stage 1, phase 1.
- A normal-session ballot is a two-phase popup. Phase 1 calls `PopulateResolutions()` and displays each resolution as one card with outcome A and outcome B, each with its own `VotingWidget`, followed by a target pulldown for the currently selected outcome. The voting widget's up control adds a vote and its down control removes one; these are not for/against controls. Clicking the first add-vote control selects A or B and reveals that outcome's target pulldown. Switching outcomes clears the former target and zeroes the other outcome's votes.
- The player must give every resolution at least one vote and select both an outcome and a target. `CanMoveToNextPhase()` keeps `Next` disabled until all three conditions are true for every resolution. The tooltip says `You must vote on all submitted Proposals.`
- Player targets use a leader/civilization pulldown; non-player targets use an alphabetically displayed pulldown of the resolution's possible targets. The stored target remains the game-core index rather than the displayed sort index.
- The first vote on a resolution is free. Additional add/remove controls show the incremental Diplomatic Favor cost/refund; the popup displays remaining Favor at the top and the total resolution cost in the resolution category heading.
- Clicking `Next` moves to phase 2, where `PopulateSummary()` presents the chosen outcomes, targets, and votes for review. `Previous` returns to the editable ballot. `Submit` calls `OnAccept()`, sends one `WORLD_CONGRESS_RESOLUTION_VOTE` operation per voted resolution, then `WORLD_CONGRESS_SUBMIT_TURN`, requests end turn, and disables submission.
- Outside hotseat, submission closes the ballot and opens `WorldCongressBetweenTurns`, which shows every Congress member as waiting/submitted. After resolution processing, `OnWorldCongressResults(...)` reopens `WorldCongressPopup` at stage 4 in results/review mode; its tabs include Last Session Results, Active Effects, and Available Proposals when special-session proposals exist.
- The accessible World Congress action tutorials are contextual rather than screen-root tutorials: stage 1 phase 1 explains resolution outcome, target, and vote entry; stage 2 phase 1 explains support/oppose voting on special-session proposals; stage 4 Available Proposals explains selecting an emergency to submit for a future session. Checks are deferred to the next context update after a body rebuild or tab change so the tutorial is the final focus-affecting operation. Closing the popup clears any pending check.
- CAI intentionally keeps one pending target per resolution hash rather than per outcome because vanilla populates both outcome pulldowns from the same `PossibleTargets` list and submits only one `PARAM_RESOLUTION_SELECTION`. The CAI target dropdown remains available before outcome/vote selection, its setter changes only pending CAI state, and the CAI Next action writes all valid pending targets into the captured vanilla resolution choices immediately before invoking vanilla Next. Switching A/B therefore preserves the pending target even though vanilla's `OnVoteResolution(...)` clears its own target when the outcome changes.
- The CAI phase-1 Next button cannot mirror `Controls.NextButton:IsDisabled()` while targets are pending outside vanilla. Its live disabled predicate and tooltip validate the CAI outcome and pending target for every normal resolution; it does not add a separate normal-resolution vote blocker because committing an outcome automatically supplies the free first vote. Actionable special-session proposals still validate their required explicit vote. On activation Next commits pending targets, calls vanilla `UpdateNavButtons()`, then clicks the now-valid vanilla Next control.
- World Congress `ResolutionItem` instances all expose the XML root ID `Root`; it is not a unique instance identity. CAI resolution tree rows therefore use the resolution definition hash for `FocusKey` (`res:<hash>`). Using `instanceRoot:GetID()` produces duplicate `res:Root` keys, causing cached tree re-entry to resolve to the first resolution regardless of the previously focused row.
- World Congress stateful widgets follow the shared value-binding contract. Outcome and target dropdowns use `SetValueSetter(...)` for their pending CAI state; silent `SetSelectedIndex(..., true)` is initialization only. Emergency-proposal checkboxes silently seed from `SelectBox:IsSelected()`, bind changes through `SetValueSetter(...)`, and click vanilla only when its live selection differs from the requested value. Do not use `value_changed` as a substitute for a backing setter or retain empty `value_changed` handlers.
- Committing outcome A or B through the CAI resolution dropdown first updates CAI's selected outcome, then clicks that outcome's live vanilla up-vote control when its vote count is zero. Vanilla clears the other outcome while switching, so this commits the resolution's free first vote without duplicating vanilla vote state; recommitting an outcome that already has votes must not add a paid vote. The placeholder option uses vanilla `LOC_WORLD_CONGRESS_TT_NO_VOTING_DOWN`, the same localized first-vote guidance shown on the initial resolution vote button.
