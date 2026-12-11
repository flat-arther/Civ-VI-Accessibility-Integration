# Utility consolidation audit

On 2026-12-11 the user confirmed that everything works and closed all outstanding game tests. Earlier requests for checks below are historical.

## Scope and method

The earlier passes were too narrow: they matched familiar helper names and left equivalent operations under other names and inside larger functions. This pass inspected authored in-game Lua recursively, searched generic operations as well as names, and compared normalized private-function bodies. The user expanded the scope to repeated frontend/shared utilities. Edits to frontend/shared screen replacements are restricted to their accessibility blocks; standalone utility modules such as caiUtils and textProcessing remain explicitly in scope. Vendored integrations are not rewritten wholesale.

Run `scripts/Audit-LuaUtilities.ps1` for the remaining repeated-body candidates. The final pass inventories 3,124 private helper definitions and reports 29 groups; review dispositions are recorded below. This is a review aid, not a parser or an extraction approval: identical source can capture different local state. Additional searches covered public helpers, nested functions, inline append/filter loops, string patterns, and direct concatenation. Ordinary `table.concat` or collection insertion is not itself a duplicate utility implementation.

## Corrected in this pass

- Removed or promoted 80 top-level private definitions across 61 inventoried files, plus the nested World Builder text-append wrapper. Callers use the common implementation directly.
- Replaced 101 inline nonempty-text append blocks with `CAIText.AppendIfNonEmpty`; the movement-segment filter now uses it too. The inspected fragments are text/numeric values. Nested fragment flattening retains its original scalar values, including false, through `AppendFragments`.
- Consolidated `AppendIfText`, `AppendLabel`, `AddLine`, `AppendCombatResultClause`, recursive `AppendUnitFlagInfo`/`AddIfPresent`, unique trimmed text, section composition, newline-token conversion, pairwise newline collapse, comparison normalization, crisis inline formatting, scanner trim/split/key sanitization, and promotion conjunction formatting in textProcessing.
- Consolidated balance, signed-value and per-turn formatting from Ribbon, Reports, TopPanel and WorldTracker. Locale formatting patterns and the zero case are preserved. Promotion conjunction formatting still consumes the final list element, matching its old contract.
- Consolidated matching text/tooltip readers from ActionPanel, Chat, research/civics, DealView, options, Minimap, PlayerChange, Production and UnitFlagManager. Optional empty-string and nil-returning contracts remain explicit in CAIControl. Governor tooltip/value assembly preserves the distinction between optional controls and required controls/methods.
- Consolidated seven sort comparators in CAICollection, preserving numeric ordering, nil-last behavior, locale comparison and the explicit boolean ordering variant. Dynamic column headers resolve through CAIText.
- Consolidated cursor-relative plot labels from Climate, Great Works and Reports in hexCoordUtils. Cursor and coordinates are read live. The geometry module explicitly includes textProcessing.
- Removed nine `MakeId` forwarding wrappers and the RET `Lookup` wrapper in favor of the existing manager/Locale APIs. Barbarian-clan wrappers now call the game configuration API directly. Surveyor and terrain helpers share `CAIIsDatabaseTrue`.

## Why remaining text builders stay local

- Unit combat strength, modifier and result builders choose combat-specific localization and live controls. Their generic appends use CAIText; the combat policy stays in UnitPanel.
- Diplomacy relationship, agenda, agreement and conversation builders own diplomacy data and visibility rules. Their generic formatting moved; the screen-specific implementation stays together as requested.
- Civilopedia's nested capture adapter localizes paragraph keys, filters supported captured values, strips tags for article capture and intercepts the vanilla article callbacks. It is not a generic append alias.
- Chat/history/message appenders assign IDs, retain bounded history, update categories or emit events. They are state operations, not text joining.
- Scanner category-ID normalization maps legacy IDs; key schemas and record signatures encode persisted domain identities. Their generic trimming, splitting and sanitization are centralized.
- Government comparison chooses its own newline-pair policy, and improvement duplicate-line removal compares against earlier prose. Both now compose common text primitives without reimplementing those primitives locally.
- Plot/banner bucket builders interpret conditional descriptor schemas. The schema interpreter is a separate candidate below; it must not be replaced by a plain text append.

## Remaining refactor work exposed by the broader audit

The implementation families below are complete. The final audit disposition and remaining game-validation limits are recorded at the end of this document.

1. **Research coordination: implemented.** CAIResearchTree, CAIResearchData and CAIResearchChooser now share the reusable chooser/tree/grid/graph/data/filter/navigation contracts. Domain adapters retain vanilla callbacks, technology columns, civic government/modifiers, and distinct tooltip/action semantics. See the completion audit below; the user confirmed the combined in-game check on 2026-10-04.
2. **Trade integrations: implemented.** CAITradeOrigin, CAITradeOverview and CAITradeData own matching navigation/data contracts; shared CAICapturedDropdown handles native capture synchronization. Integration-specific callbacks and actions stay local. See completion audit below; combined game validation is pending.
3. **Player/game-state helpers:** matching implementations consolidated in CAIGameState and shared CAIModSupport; see the completed batch below. Distinct observer fallback and tooltip-name contracts remain with their existing owners.
4. **Dialog and view lifecycle: audited.** Matching nil-natural sort-dropdown synchronization is shared in CAIColumns. Stack teardown/focus already belong to the manager; screen-local reference cleanup, native callback ordering, input eligibility and view-specific rebuild/focus identities remain local. See completion audit below.
5. **Collection/descriptor schemas: implemented.** CAIDescriptors shares plot/banner key expansion; CAIColumns shares column lookup and sort-menu composition. Cell builders that resolve game records or choose domain-specific presentation remain local; see completion audit below.

The audit script prints exact filenames and function names for the repeated-body candidates, including these deferred families. It does not detect every semantic duplicate, and a clean output would not prove the codebase duplicate-free.

## Verification and remaining game checks

- Full repository verification passes; new coverage exercises nested fragments, sections, UTF-8 trim, literal delimiters, localized number formats, list mutation, live control values, required control failures, sort contracts and live cursor replacement.
- A one-time differential check against pre-change helper bodies passed 131 representative cases. This supplements the earlier 320 formatting comparisons; it does not cover every possible engine value.
- All 61 inventoried changed chunks compile after the narrow Firaxis annotation transform. Searches found no remaining calls to the removed private names.
- New game smoke remains: research/production and diplomacy/espionage text; governor tooltips; banner/plot details; scanner search and custom categories; report sorting and cursor-relative labels; World Builder parameter readouts. No in-game session was run by Codex for this pass.
- The pre-existing missing audio asset remains the documented packaging exception.

## Shared/frontend follow-up

- CAIControl and CAICollection now live in UI/shared and are imported once in both CAIFrontEnd and CAIInGame. Neither depends on live game state. Shared modules may use Locale and common UI controls.
- caiUtils was audited: text trimming/sentence grouping moved to CAIText.SplitTextIntoLines; Keys/Invert moved to CAICollection. All old global callers and LuaLS declarations were migrated. The two speech-section callers explicitly pass the TokenSplitLength setting, preserving user configuration. Speak/SpeakLines, logging, WrapFunc and HijackTable remain in caiUtils; they already are shared APIs. Observer/world-builder/tutorial/action routing is context-dependent code, not pure text processing.
- Frontend control readers, nonempty appends, credits whitespace, explanation composition, staging color/line normalization and duplicate-line composition use shared implementations. ConcatLines preserves blank lines. Lobby's player-name parser retains its specific comma/@ handling. Staging hidden/disabled predicates now return booleans through CAIControl.
- Includes were moved inside the accessibility blocks. Comparing all 31 marked frontend/shared replacements with HEAD confirmed no outside-block source changes (ignoring line endings and trailing file newlines). Standalone utility modules have no such blocks.
- Frontend syntax verification checks the authored accessibility block; it does not claim to compile every unchanged Firaxis annotation. The full regression suite passes. New frontend loading and speech smoke checks were subsequently closed by the user.

## Game-state consolidation (2026-10-02)

- Implemented the matching player/game-state family above in CAIGameState: explicit ID/object/pair contracts, city-state access, era labels, religious classification, known-player names and World Builder state. Callers use the module directly; private forwarding aliases were removed.
- Moved the three identical BBG detectors to shared CAIModSupport after comparing their ID lists. Observer fallback, WorldCongress tooltip names and subsystem-specific research access remain distinct contracts.
- Added 31 production-helper checks covering local/observer/missing players, live religion changes, unmet and multiplayer names, ages, World Builder and all three BBG IDs. Game smoke for this batch is tracked in the [refactor record](refactor-plan.md). Research/trade coordination and the other domain families remain open.

## Research chooser batch (2026-10-03)

- Extracted matching queue/current classification and partitioning, turns/boost descriptions, and subtree rebuilding into CAIResearchChooser. Both chooser adapters pass current-turn/control readers and row factories explicitly; vanilla includes/wrappers, control maps, tutorial ordering/delayed push, domain descriptions and activation remain local.
- Registered the module in File and CAIInGame ImportFiles. The 42 regression assertions use production widgets for stable focus, silent same-row restoration, removed-row fallback and sibling-focus preservation; data checks cover queue sentinels, header deduplication, read-only queue factories, live turns precedence and just-completed suppression.
- This is the chooser portion of research coordination. Row/control adapters and technology/civics tree, grid, graph, filters, and view coordination still need comparison and extraction where justified. No performance or player-visible behavior change is claimed.
- The user confirmed the preceding game-state smoke good. The new chooser smoke checklist is in the [refactor record](refactor-plan.md); Codex has not run the game.

## Technology/civics completion audit (2026-10-03)

- Finished the research family as one batch at the user's request. CAIResearchTree owns widgets, row factories/detail buckets, era/column grouping, graph edges, queue inspection, filters/results, search, view settings/switches, focus, breadcrumbs and lifecycle. CAIResearchData owns live data descriptions and topology maps; both choosers share control resolution and cost/progress/description formatting in addition to their earlier queue/turn/rebuild extraction.
- The domain screen adapters retain all vanilla/DLC/scenario includes, captured functions and events, operation/path contracts, technology prerequisite-column calculation and alliance output, civics government/policy/modifier data, and the existing distinct tooltip visibility rules. No lazy-rebuild/performance change was made without profiling. No new keys or user-visible behavior are intended.
- Remaining exact-match candidates in these screens were reviewed: GetUiNode/GetLiveData are the explicit context-reader boundary; GetModifierCache owns separate chooser/tree cache lifetimes; OnPanelOpenedCAI closes over distinct builders and pending-open state, with research-only tutorial delay downstream. They remain local deliberately. There is no remaining planned research coordinator extraction.
- The current whole-UI inventory reports 3,258 top-level private definitions and 54 repeated-body groups. It does not inventory nested coordinator functions and is not a completeness metric. The earlier counts reflect different scope/state.
- All 177 research regression assertions pass, including both real screen adapters with production widgets. A one-time original-versus-refactored run passes the same 72 flow assertions and has identical initial/tree/filter snapshots (338 lines). Full repository verification passes. One combined game checklist is tracked in the [refactor record](refactor-plan.md); earlier chooser-only pending wording above is superseded by that checklist.

## Trade completion audit (2026-10-04)

- Shared origin controller owns live button matching, list rebuilding, stable focus and lifecycle. Adapters retain city-object versus city-ID capture and native-click versus direct BTS relocation.
- Shared overview controller owns tabs, captured tree rebuilding, choose/produce trader rows, focus and lifecycle. Header schemas/tooltips, native tab callbacks, scenario/BBG selection, running/available route actions and BTS automation remain local.
- Shared trade data owns city/quest queries, destination names, header bonuses and route tooltip composition. Vanilla aggregate and BTS per-yield formats remain distinct; live versus captured yield timing is preserved. Removed the unused vanilla header visibility query.
- Captured dropdown utility lives in UI/shared and is imported in both contexts. Filter deduplication limits and group native IDs remain explicit in adapters.
- Remaining audit candidates: the two BTS BuildRouteTooltip closures bind each screen's captured yield functions and perform city lookup before composing shared text; the two CloseConfirmDialog closures mutate separate context-local dialog references. These are small dependency/state adapters, retained deliberately.
- Verification: 30 helper assertions plus 84 screen assertions across all six variants, using production manager/widgets/dialogs and mocked game APIs. The original adapters pass the same 84 assertions; all 201 speech/tooltip/widget snapshot lines match. Dispatcher tests check BBG/scenario branch selection, not engine mod compatibility. One combined game checklist is in the [refactor record](refactor-plan.md).

## Descriptor/column completion audit (2026-10-05)

- CAIDescriptors replaces the two conditional descriptor walkers. It preserves key/keys/bucket precedence, duplicates, traversal order, context reads and exception propagation. Banner kind selection and plot dynamic-group definitions remain local.
- CAIColumns consolidates 13 sort-menu builders and nine column-lookup implementations across 11 screen/helper files; together with plot/banner callers, 13 files were migrated. Twelve sort builders and eight private lookup wrappers were removed; Global Resources retains its column-selection adapter and the unit browser retains its public GetColumn method.
- Caller policies retain separators, direction order, natural-order sentinel values, sort-label preference and filtering of already-grouped columns. The shared helper owns no screen/widget state, cached labels, cell values or sorting operation. Both modules are registered in both UI contexts.
- Cell-column factories remain local where they resolve live unit records, format numeric values, choose game-specific tooltips or build dynamic player columns. Consolidating these would move screen policy into generic helpers; plain column table literals alone do not justify another factory.
- Full verification passed: 118,011 assertions. The descriptor/column suite has 28 assertions, including production banner/plot selectors, live labels, lookup identity, callback failures and production dropdown values. One-time baseline mode passed 343 assertions; all 308 snapshot lines from 15 actual migrated call sites across initial/changed/empty data match the original helpers. The snapshots are committed; the original files stay in ignored local artifacts. Game checks are deferred in docs/refactor-game-tests.md.
- The river suite initially rejected the new registered descriptor include through its old bootstrap allowlist. Its boundary now loads the real descriptor module; the complete river suite passes. No river behavior was changed.

## Dialog/view lifecycle completion audit (2026-10-05)

- Removed eight matching synchronization helpers across City-States, DiplomacyActionView, DiplomacyRibbon, Governors, Great People/Heroes, Global Resources and the unit browser. Nineteen callers now use CAIColumns.SyncSortSelection, which preserves first-match ordering, direction-independent nil natural order, silent selection and unchanged state on a lookup miss. Screen-owned option rebuilding and event callbacks are untouched.
- No generic dialog controller was added. RemoveFromStack already owns destruction and return focus; introducing another owner would duplicate those responsibilities. Simple cleanup closures must still clear their screen-local variables. Frontend pickers, dialog popups and panel teardown differ in whether they retain references, remove child state, or depend on native hide events.
- EventPopup removes the old dialog before native OnClose synchronously opens the next queued popup. Top-dialog identity, root-presence and hidden-context input checks have different meanings. Tutorial Escape gating and fallback handlers remain local.
- View toggles are short forwarding adapters whose setters own different identities: city-state player, governor index or victory competitor team. WorldRankings also rebuilds the active victory entry. These setters remain intact.
- Distinct synchronization stays local: Better Reports unit sync rebuilds options and falls back to the first option; policy/minor sync uses exact direction matching; city-status reports use a string natural sentinel. RET expects its constructed sort control to exist, unlike the pre-build optional-dropdown contract. Do not hide these differences behind generic lifecycle flags.
- Verification: full repository suite passes 118,153 assertions. Test-ViewLifecycle.lua adds 142 checks across actual migrated call expressions and production widgets: silent refresh, missing options, natural order, duplicate first match, sibling focus, user callbacks, nested close, silent return, subtree destruction, repeated close, same-ID reopen and destroyed return targets. Optional baseline mode passed 190 checks against the prior eight helpers. Existing trade/staging/browser suites also pass. No engine test was run; checklist is deferred.

## WorldInput plot-interaction extraction (2026-10-05)

- Moved the approximately 360-line selection-mode plot interaction feature into CAIPlotInteractions, registered for VFS/in-game imports. The factory receives the manager and live context readers rather than caching cursor/interface state. It owns collection, execution, picker construction and the existing suspend-close token.
- WorldInput keeps native/scenario include selection, input dispatch, cursor fallback, active-interface event priority, mode descriptors, World Builder and shutdown. A one-time byte comparison confirms everything outside the extraction and the explicit include/two action calls is identical to the baseline.
- Actions and ordering are preserved: owned units/cities, met major/minor diplomacy, visibility-qualified espionage view, city/district strike, revealed clan and available silo weapons. Silo actions only enter native targeting. No new gameplay commands, keys, validation rules or snapshot timing were introduced.
- Test-PlotInteractions.lua passes 41 checks against the extracted module and the previous WorldInput block with the same production widgets and mocked game APIs. Full verification passes 118,195 assertions. The new checklist is deferred; engine timing, DLC/scenario loading and actual targeting remain game-validation boundaries.

## World Builder input extraction (2026-10-05)

- CAIWorldBuilderInput owns the approximately 540-line editor feature plus brush/sight update hooks: marked source, brush lock, placement/visibility bridge, undo/redo, coordinate entry, tool/editor/quick-navigation bindings and deferred sight recomputation. Live cursor/scanner dependencies are explicit; the module is registered in-game.
- WorldInput retains root stack ownership, native includes/dispatch, event registration, validated cursor/camera handling and update order. The marked-source global and shared CAIInfo reader are rebound each load to the new controller. Status callbacks are added/removed using the same function identity.
- Placement flag pairs, tutorial-independent editor shortcuts, result-aware visibility operations, status bursts and next-tick ownership refresh are unchanged. No new keys or game API calls were added. Existing visibility/scanner modules remain authoritative.
- Production widgets and mocked placement tests pass 74 assertions, including the old implementation comparison, actual WorldInput update/cursor hooks and fresh shared-reader publication. The full suite passed with the initial 65 WB assertions; the strengthened 74-assertion suite then passed independently. Current aggregate coverage is 118,270 assertions. Engine history/brush/visibility timing still needs the deferred checklist.

## Reports ownership review (2026-10-05)

- Extracted the existing shared Resources section into CAIReportResources and Gossip collection/filter/list ownership into CAIReportGossip. Dependencies are live manager/player/resource readers and existing report widget factories; no generic section configuration language was introduced.
- Removed nine declaration-only shared-host leftovers: PANEL_ID, TABS_ID, m_panel, m_tabs, m_trees, m_capturedTabs, m_isMirroringTab, m_activeTab and m_pendingOpenFocusKey. Their live counterparts remain in each variant. Six gossip state locals moved to the gossip owner.
- Retained Yields/City Status and their city-cycling/sort/data relationships in the host. Retained BRS-specific tab logic, its copied vanilla provider and native lifecycle wrappers; these express different data/callback contracts rather than duplicate Resources/Gossip implementations.
- Formalized the five-return CAIReportsDataSource contract in ideHelpers.lua and corrected the shared provider comment. The later final audit removed the unnecessary delayed-manager protections in shared RefreshCAIData and both variant Open wrappers; WorldInput initializes the manager first. Automated variant/section tests and old-source comparisons pass; engine validation remains deferred.

## World Rankings ownership review (2026-10-05)

- CAIRankingsScore owns Score tree/table builders and contribution formatting usage; CAIRankingsGeneric owns generic/custom victory tree builders. Factories accept the initialized manager and explicit native/data/presentation callbacks. Captured score rows are read per rebuild; no private capture state moves into a presenter.
- Native population wrappers, capture ownership and optional external adapter recovery remain in the host. Scenario/BBG include priority, comparison table configuration, player visibility labels, view switching and tab lifecycle remain shared there. Generic external adapters are the intended protected boundary, unlike bundled scanner callbacks.
- Science/Culture/Domination readers serve both dedicated views and shared comparison/Overall logic; retain those relationships rather than forcing all victories into one row schema. Generic diplomatic tree and dedicated diplomatic comparison table also retain distinct contracts. No new duplicated helper or manager-availability guard was introduced.
- Production host/widget checks pass in base, XP2, BBG and War Machine include configurations; previous-host comparison passes the same 130 checks and all 196 snapshot lines match. Native engine implementations are mocked in that suite; live scenarios/mods remain deferred.

### ProductionPanel review (2026-10-05)

- Kept queue rows, native delete/reorder dispatch, pending positional focus and rebuilding in ProductionPanel. Reversed the unnecessary single-screen controller extraction at the user's direction; removed its callback interface, annotations and VFS registrations. Retained the local helper for duplicate current/queued keyboard bindings.
- Kept purchase/production item construction and actions, Ctrl+Enter queue opening, category synchronization, city selection, tutorial restrictions, scenario includes and placement/tab lifecycle local. Those depend on shared native capture and panel state; file size alone does not justify separating them. ProductionManager/multi-queue remains outside this stage.
- Full verification passes (119,455 assertions; 347 VFS files). All 45 queue checks also pass against the previous host's extracted blocks. Tests execute the real panel queue and teardown blocks with production widgets; native callbacks/game state are mocked. Purchase/scenario/context integration remains on the deferred game checklist. No intentional player-facing behavior change or changelog entry.

## Final audit disposition (2026-10-05)

The planned implementation stages are complete; deferred game validation remains. The final inventory reports 3,124 top-level private definitions and 29 repeated-body groups, down from 41 at the start of this pass. This heuristic does not parse every nested function or prove the repository duplicate-free.

- Removed two declaration-only private helpers (AdvancedSetup.BuildLeaderInfoSections and textProcessing.IsWordChar). Removed the three pure forwarding helpers in GameSummaries, GameSummaries_GameDetails and Lobby. Repository searches found no exports, callback registrations or debug-local/upvalue lookup for the dead helpers.
- Shared setup sorting, value identity and Advanced/Scenario invalid-reason fallback in CAISetupParameters, with four real frontend consumers. Staging's no-fallback invalid-reason behavior remains local, using one reader for both parameter/value records.
- Reused CAIText.SafeKey in audio/settings; centralized replay numeric text and raw replay preference persistence in existing text/settings owners. Shared optional religion-name lookup and silent descendant collapse with their existing game-state/tree owners.
- Removed Reports manager refresh/assert logic in all three hosts and the artificial delayed-publication test. Resources/Gossip receive the initialized manager directly. Removed the unsupported changelog claim and corrected verification/API documentation.
- Retained nil-only versus nil-or-empty localization adapters and friend-status adapters: their input contracts differ (Lobby now calls Locale directly, Staging retains nil handling). Retained setup root/parameter/control readers and unique-icon classification bound to screen-owned native tables and leader descriptors.
- Retained dialog/panel teardown, push, input and view-toggle adapters. They manage private references, current roots, priorities and native callbacks; previous lifecycle audit already covers the common manager behavior. Moving them would add callbacks/state plumbing without removing an independent duplicated algorithm.
- Retained research live-node/data/cache readers and open hooks, cursor/surveyor state readers, tutorial always-receive-input adapters, reveal event callbacks and static-text factories. They capture different context-owned data, cache lifetimes, event identities or widget factories.
- Retained BTS tooltip adapters because their yield builders depend on each native context; shared tooltip composition already lives in CAITradeData. Retained unit-movement and climate record keys: identical colon concatenation encodes unrelated domain identities.

Verification: the full repository gate passes 119,519 assertions with 348 VFS files. The new suite contributes 60 ordinary assertions and passes 649 assertions in optional baseline mode, including the removed setup helper bodies and preservation of vanilla source outside all seven changed frontend accessibility blocks. Reports retains 98 assertions and identical 84-line snapshots. Engine callbacks and optional mod loading are mocked; use the consolidated game checklist. The known missing audio packaging asset remains unresolved and is not a refactor regression.

## CAI namespace migration (2026-10-06)

- Moved all 18 CAI-owned top-level ExposedMembers fields into the native CAI table. caiUtils installs 14 colon-style service/state-table getters; native DLL functions remain intact. The message-buffer provider is now CAI.MessageBuffer, with GetMessageBuffer still resolving the current player's buffer.
- Migrated publishers, consumers, UI/audio lifecycle, cloud/World Builder handoff flags, tutorial bridges, scanner and optional-mod adapters. No old field aliases remain. The external RMA bridge and ExposedMembers.CAI root retain their contracts.
- Removed local message/audio accessor wrappers where the CAI getter now supplies the same access. Kept genuine owner lifecycle and optional-system checks. Getter calls do not initialize systems or refresh the manager.
- Full verification passes with 119,681 assertions (285 formatting/syntax, including all getter callers; 94 namespace assertions). All 31 affected full replacements preserve source outside their accessibility blocks, except the existing CAI bootstrap comment in Options, whose field name was updated. Lua syntax verification now handles a leading UTF-8 BOM and recognizes marked full replacements outside frontEnd as well.
- Namespace tests execute the real accessor definitions and manager bootstrap/audio/shutdown methods. They verify identity, repeat inclusion, native-function preservation, replacement/clearing, optional availability, active-player message buffers, saved suspension, character registration and the audio-preserving Options shutdown path. Game/context integration remains deferred.

## Scenario/mod query follow-up (2026-10-06)

- CAIModSupport now owns ten scenario predicates and registry queries for all currently detected integrations, beyond BBG. Moved the four optional-mod helpers out of caiUtils, the DMT/RET inline checks and Tutorial/Babylon active-list scans. Removed the duplicate UnitFlagManager ruleset readers and redundant map-info activation facades.
- Screens retain native include ordering, cached initialization flags, scenario presentation and tutorial lifecycle. Native expansion helpers, recovery enablement and vendored code are unchanged. Explicit imports make the query owner available before native dispatch.
- The former Babylon query used the Rise and Fall ID; native Babylon manifest/configuration inspection established the correct ID and Heroes-mode requirement. ProductionPanel now uses that condition. Queue logic remains local as directed.
- Full automated verification passes 119,941 assertions, including 255 query/include-chain checks. Live scenario/mod integration is tracked in the consolidated deferred checklist.


## Shared text composition (2026-10-02 refactor)

- `caiUtils` includes `textProcessing`, which now exposes `CAIText`. Migrated in-game callers use this namespace directly; no local forwarding aliases or old global compatibility functions remain. `AppendIfNonEmpty`, `NormalizeFormattedText`, and `SplitFormattedLines` were removed from `inGameHelpers_CAI` and their callers migrated together.
- `JoinNonEmpty(parts, separator)` filters empty fragments and defaults to the empty separator; `JoinLines(parts, separator)` accepts a missing list and defaults to `[NEWLINE]`. Both accept preformatted strings/numbers. `AppendText` and `JoinTextLines` additionally convert values; `ToString` maps nil/false to empty text. `LabelValue` preserves the old label fallback and accepts a separator.
- `SplitLines` normalizes token/CRLF/CR boundaries, preserves indentation, and discards empty lines. Options `trim=true` and `normalizeCarriageReturns=false` explicitly select the other existing behaviors. `SplitFormattedLines` trims without treating embedded CR as a new boundary. `SplitNewlineToken` preserves empty fields; `SplitSections` groups at empty lines without discarding indentation. `JoinTooltipLines` preserves absent tooltip values.
- `TrimAscii`, `TrimStart`, and `TrimHorizontal` use explicit ASCII whitespace. Horizontal trimming preserves nil and vertical whitespace; `TrimOptional` returns nil for absent/blank control text. Report/TopPanel leading trimming now uses ASCII whitespace instead of locale-sensitive `%s`.
- These helpers compose text without resolving icons/colors. `ProcessText` remains the final speech filter. With `tidy=false`, native newlines survive, while a Civ VI `[NEWLINE]` token still becomes a comma separator. Diplomacy content selection and callbacks remain owned by its screen.
### Private dead-code audit (2026-10-02)

- Removed 34 top-level local functions across ChatPanel, CivilopediaScreen, ClimateScreen, cursor, DiplomacyActionView, EspionageEscape, GovernorPanel, ProductionPanel, ReligionScreen, Better Reports integration, TopPanel and WorldScanner. Each name occurred only in its declaration at removal time; no callback registration, export or ordinary call referenced it. No debug-local lookup/dynamic loader was found in these callers.
- Ten TopPanel helpers became unreferenced after removing its obsolete yield/resource tree builders and were removed in dependency order. Live readout functions remain. Diplomacy keeps its active overview/intel implementation and vanilla wrappers; removal affects only unreachable earlier builders and unused accessors.
- This criterion applies to private lexical functions, not exported APIs or game callbacks. Generic map-count functions in CityStates, DiplomacyActionView and RevealAnnouncements were subsequently consolidated in CAICollection. Avoid pulling a large game-state helper dependency into diplomacy solely for counting entries.
### Control and collection utilities (2026-10-02)

- `CAIControl.lua` and `CAICollection.lua` are dependency-free in-game modules, registered in both the top-level VFS list and `CAIInGame` imports. Each migrated caller includes its module explicitly before use. No frontend/shared module was changed for this slice.
- `CAIControl.IsHidden` and `IsDisabled` return false when the optional control/method is absent; otherwise they query live state. `IsVisible` additionally requires a control to exist. These contracts match the migrated helpers in ActionPanel, research/civics chooser/tree, diplomacy action/deal views, ProductionPanel, WorldTracker, DeclareWarPopup and EspionagePopup.
- `ReadText` and `ReadTooltip` return nil for absent controls/methods or empty values and otherwise return the live value unchanged. EspionagePopup/Escape call them directly. The helpers neither cache values nor normalize formatting; getters that throw still propagate errors.
- LaunchBar, Minimap, GovernorAssignmentChooser and CityBanner visibility helpers have distinct missing-control/method policies; this slice preserves those local contracts. Control readers that trim text, exclude hidden controls or require methods also retain their own distinct behavior.
- `CAICollection.CountEntries` counts every key using `pairs`, including sparse numeric and dictionary keys. Missing collections produce zero. It replaces the three private counters without introducing a game-state dependency into diplomacy.
- Twenty-four local definitions were replaced across fourteen callers. Automated checks cover live mutations, absent methods, text/markup preservation, sparse keys, caller syntax and explicit includes. In-game context loading remains the focused smoke check.
### Corrective utility audit (2026-10-02)

- `docs/utility-audit.md` records the broader semantic/name/body inventory. Generic text helpers now also cover nested fragments, unique trimmed text, sections, literal delimiter splitting, scanner safe keys, comparison forms, newline-token conversion, crisis plain inline presentation, localized number/rate formats and conjunction lists. Final `ProcessText` behavior is unchanged. `JoinWithConjunction` intentionally retains the old list mutation; `AppendFragments` retains scalar false values, unlike optional text filtering.
- Scanner whitespace cleanup and crisis plain inline cleanup now use ASCII whitespace sets, avoiding locale-sensitive `%s` corruption. SplitNonEmpty uses a literal delimiter; the migrated persisted scanner format uses only comma. Unrelated serialization schemas stay local.
- `CAIControl.Text`/`Tooltip` provide empty-string fallback over optional live readers. `TooltipWithValue` combines live governor controls with a localized fallback label; its required-controls argument preserves the assignment chooser's failure contract, while optional governor controls remain valid. Required getters are not protected or silently ignored.
- `CAICollection.CompareValues` handles numeric, nil-last and locale text order; `CompareTypedValues` additionally preserves explicit boolean order. These replace seven private comparators. Column header callbacks resolve through `CAIText.ResolveLabel`.
- `CAIHexCoordUtils.relativePlotLocation` and `appendRelativePlotLocation` replace three duplicate implementations. They read the current exposed cursor each time and preserve missing-plot/cursor/coordinate behavior. The geometry helper now explicitly includes textProcessing; river fixture bootstrap loads that real dependency and tests cursor replacement.
- `CAIIsDatabaseTrue` in inGameHelpers is shared by terrain and Surveyor metadata checks; accepted values remain true, 1, "true" and "1". Generic ID/Locale forwarding wrappers were removed where direct existing APIs suffice. Screen callbacks, domain identity schemas, frontend/shared replacements and diplomacy ownership remain in scope as documented in the audit.
### Shared utility ownership and frontend boundary (2026-10-02)

- User scope now includes generic utility/text duplicates in frontend/shared code. Changes to replacement screen files stay strictly inside `--#Accessibility integration` / `--#End of accessibility integration`; standalone utility files such as caiUtils/textProcessing are explicitly audited separately.
- CAIControl/CAICollection moved from UI/inGame to UI/shared. VFS names remain unchanged; both frontend and in-game ImportFiles now register them. caiUtils includes both; migrated frontend screens also include their direct shared dependencies inside their accessibility blocks.
- SplitTextIntoLines moved from caiUtils to CAIText; it retains complete sentences, native/token line boundaries, ASCII whitespace, byte-length limits and a default limit of 75. Configured callers pass CAISettings.GetNumber("TokenSplitLength") explicitly. GetKeys/SwapPairs moved to CAICollection.Keys/Invert without compatibility aliases.
- CAIText.ConcatLines preserves empty entries, unlike JoinLines. Staging's SplitTokenLines recognizes only the literal token. NormalizeMultiline strips colors, deletes CR, normalizes horizontal spaces and trims line edges. Credits trimming additionally handles a complete UTF-8 nonbreaking-space sequence. Scenario explanations suppress identical additions while advanced setup preserves them. Lobby splitting remains local because it interprets the listing's player-name syntax.
- Full frontend replacement compilation was not used as an engine substitute: the test compiler checks authored accessibility blocks and only narrowly strips known Firaxis annotations. Outside-block code was independently compared with HEAD for all 31 marked replacements.### Game-state utility contracts (2026-10-02)

- `UI/inGame/CAIGameState.lua` owns matching local-player queries, city-state meeting checks, era age keys, religious unit/alliance/majority predicates, visibility-aware player names and World Builder state checks. Queries read live state.
- Local-player return contracts are explicit: GetLocalPlayerID accepts any nonnegative ID, including observer IDs; GetLocalPlayer returns ID plus optional object; GetLocalPlayerObject returns only the object; GetExistingLocalPlayer discards the ID if the object is absent. None substitutes a viewing player. caiUtils observer/viewing-player behavior stays separate.
- GetKnownPlayerName preserves WorldTracker/WorldCrisis rules: conceal unmet leaders except multiplayer humans, whose player names are appended. WorldCongress tooltip-based names remain local. Religious alliance checks tolerate the absent base-game alliance row; majority religion is read live.
- `UI/shared/CAIModSupport.lua` owns BBG detection for ProductionPanel, TradeOverview and WorldRankings. All three previously used the same current/codenaugh/beta IDs (suffixes 240/217/231). It is registered in both contexts and preserves scenario-specific caller branching; the 2026-10-06 extension also reads GameConfiguration for scenario queries.

## Final utility audit findings (2026-10-05)

- WorldInput publishes the manager before report contexts load. Removed the shared RefreshCAIData and both variant Open manager refresh/assert blocks, plus the artificial delayed-publication test. Normal initialization remains covered with all four vanilla/BRS and base/XP2 combinations.
- AdvancedSetup.BuildLeaderInfoSections and textProcessing.IsWordChar had only their private declarations and no exports, registrations or callback references; removed them. AdvancedSetup's live BuildLeaderInfoTooltip and unique-type classifier remain.
- Setup sort comparison and selected-value matching are identical across three frontend screens each; CAISetupParameters now owns those contracts. Advanced/Scenario invalid reasons share their fallback tag; Staging retains its distinct no-fallback rule and shares one local reader between values and parameters.
- Audio/settings identifiers now use CAIText.SafeKey (callers consume only the string return). Replay graph values share CAIText.FormatNumberOrText. Interface/scanner religion names share CAIGameState.GetReligionName, preserving nil for unavailable names; the stricter ReligionScreen reader stays local. Native name lookup is confirmed in TradeRouteChooser and UnitFlagManager.
- SubMenu and TreeItem silent descendant collapse use the existing tree helper owner. The same recursion clears expanded descendants and their child cache without emitting collapse events; it does not change the root or focus-key cache.

- Replay graph grouping flags use CAISettings.ReadConfigBool/WriteConfigBool for raw profile config (no metadata lookup or settings-change event). The accepted true spellings and serialized true/false strings match the former readers/writers; unavailable config callbacks retain false/no-op behavior.

## Batch outcomes

- The user confirmed the first control/collection batch passed. The deeper corrective audit removed/promoted 80 more private helpers across 61 inventoried files, replaced 102 inline text filters and one nested forwarding wrapper, and consolidated generic formatting, control readers, sort comparators and location helpers. See `docs/utility-audit.md` for scope, evidence and remaining work.
- User reported the corrective/shared/frontend utility work good so far and authorized continuation; prior utility smoke requests are closed on that basis.
- Shared/frontend batch complete: CAIControl/CAICollection live in UI/shared with both-context registration; caiUtils sentence splitting and collection primitives moved to their owners; frontend duplicates migrated. All 31 marked replacements preserve source outside accessibility blocks.
- Game-state batch implemented: CAIGameState consolidates matching local-player, city-state, era, religion/alliance, name-visibility and World Builder queries; shared CAIModSupport consolidates three BBG detectors. Return contracts remain explicit; no observer fallback added. Automated suite passes; Codex has not run the game.
- Minimap now uses the current root lookup with object identity; obsolete LeaderView was removed after checking registrations, source references, and vanilla include behavior.
- AGENTS now points to the existing `docs/Civ-6-Documentation/Civ6Docs.html` and Lua IDE helpers.
- Game-state smoke closed as successful on 2026-10-03: user reported all good so far for the listed checks, including BBG where installed.
