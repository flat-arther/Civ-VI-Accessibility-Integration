# Repository verification

Run from PowerShell on Windows. No game deployment or global PATH change is required.

## Message-buffer current-plot wording (2026-12-07)

GetEntryLocationText now supplies the complete location phrase: localized "here" for matching live cursor coordinates, otherwise localized "at" plus direction/distance. Speech and Notification Center history templates consume the same phrase in all six UI languages.

Full Verify-Repository.ps1 passes; final XML/localization static checks pass (57 XML, 389 VFS, 93 replacements, 12 locale directories). A focused temporary harness loading the real MessageBuffer and six XML translations passes 32 assertions for current/other plots, speech, history composition and entries without locations. git diff --check passes.

Pending in game: read a located message from its plot using buffer speech and Notification Center history; confirm "here" alone, then move the cursor away and confirm the normal direction prefix.

## UI priority experiment (2026-10-07)

Full repository verification passed with 120,074 assertions, 57 XML files,
348 VFS files, 93 replacements and 12 locale directories. Changed Lua also passed
targeted syntax checks; all six changed frontend files preserve native code
outside accessibility integration blocks. The known audio packaging exception
remains unrelated to this change.

`Test-UILayering.lua` adds 120 behavioral assertions using the production manager,
all six vanilla/Better Trade Screen origin/route/overview adapters, and the four
frontend picker accessibility blocks. It checks popup-first and panel-first
arrival, focused input routing, close restoration, unchanged CAI-only inheritance,
owned picker Tab/input trapping, temporary hiding/rebuild under a popup, reopen
and return to the opening control. It also opens all four directly shown native
dialogs above owners at 99 and Current, checking inherited priority/focus and
restoration. WidgetHarness now uses the real Low=100 and
Medium=500 enum values, with High/Current available for these cases. Native
controls/lifecycle are mocked; in-game acceptance is recorded separately.

## Coastal raid reward categories (2026-10-07)

The engine-description experiment was unsuccessful in the user's game and has
been replaced by live improvement/district `PlunderType` categories. The focused
tests cover each supported yield, healing, already pillaged improvements,
capture-only/no-plunder targets, invalid targets and live category changes,
without amounts or operation-description queries. Game validation is recorded
in `docs/refactor-game-tests.md`; actual reward amounts/world-view speech are deferred.
Full repository verification passed, including 838 interface-mode assertions
(14 category-reader checks), Lua syntax and manifest/XML checks.

## Setup

Install Visual Studio or Visual Studio Build Tools with the Desktop development with C++ workload. Then run:

```powershell
./scripts/Install-TestLua.ps1
```

The script downloads [Lua 5.4.8 from the official source archive](https://www.lua.org/ftp/), checks its published SHA-256, and builds an x64 test interpreter using the installed MSVC toolchain. Source, archive, object files, and executable stay in the ignored `obj/test-lua` directory. It does not modify the game or install a global interpreter. A checksum mismatch stops the build; remove the named archive before retrying a failed download.

## Run checks

```powershell
./scripts/Verify-Repository.ps1
```

The default command requires the local vanilla fixture at `decompiled/Assets/Maps/Utility/RiversLakes.lua`. To run the redistributable subset on a fresh checkout without decompiled game sources:

```powershell
./scripts/Verify-Repository.ps1 -WithoutVanillaRiverFixture
```

This explicitly skips 264 river assertions that compare against vanilla source. The remaining production geometry, reveal restrictions, formatter, scanner, and destination tests still run. CI uses this mode because decompiled Firaxis code is not tracked or redistributed.

Use `-LuaPath C:/path/to/lua.exe` for an existing Lua 5.4 interpreter. `-StaticOnly` runs just the repository checks and explicitly reports that behavior tests were not run. Neither option silently falls back when a requested test fails.

## Coverage

- Scanner regression repair (2026-10-06): full verification passes 119,954 assertions. Twelve additional mod-support checks load the complete Red Death/Pirates category adapters without retired MapInfo activation aliases and exercise CanScan across standard, both expansions and both scenarios. One additional authored-file syntax check comes from the Red Death adapter's explicit shared-module include. Live scanner reload/navigation/search/settings retest remains pending.
- XML parsing across `src`, modinfo file existence, duplicate VFS entries, action-file registration, and required replacement properties.
- Localization Row/Replace uniqueness, language attributes, English tag counterparts, numbered placeholder identities, and full tag parity for the six complete locale directories. Metadata-only locales are checked for their existing entries, without requiring a complete translation.
- Retired manager calls in registered authored in-game Lua. This is a targeted guard, not a full Lua type checker or dead-code detector.
- Production Minimap and manager: open/toggle/reopen, Escape, disabled activation, vanilla lens callback, placement/World Builder gates, externally removed roots, modal priority, return focus, stable-key rebuild without repeat speech, and shutdown unsubscription.
- Production unit browser, widgets and shared record helpers: live names/health, selected-unit focus, filtering and sorting, table/list switching, close-before-selection, cursor jumps, Civilopedia, stale/removed records, empty rosters, local-player identity on reopening, and ready/all unit cycling with fixed distance anchors, remembered sort, and wrapping. The remaining UnitPanel chunk is syntax-checked with the narrow Firaxis annotation transform.
- Real text composition helpers: nil/empty values, separators, optional values, UTF-8, indentation, CR/LF distinctions, section boundaries and final speech filtering. All in-game callers containing `CAIText` are syntax-checked. A one-time comparison against pre-refactor helper bodies also passed 320 representative cases.
- Existing Real Era Tracker and river suites. The river test enumerates a snapshot of mock plot owners so adjacency lookups cannot mutate the table being traversed and skip records.
- Frontend staging lifecycle: production JoiningRoom and StagingRoom accessibility blocks with real widgets; cloud recovery waits, duplicate/completion/cancellation/failure events, preservation of save mods, recycled native controls, changing slot counts, submenu/chat-dropdown focus, missing colour rows, and construction/refresh failures. The optional first argument to `Test-StagingLifecycle.lua` supplies an older StagingRoom source for regression comparison.

The tests load production Lua against narrow game/control mocks. Minimap and browser tests share `scripts/test-support/WidgetHarness.lua` to load the real manager and widgets while substituting game APIs and unrelated helper services. It explicitly suppresses automatic manager initialization so each test owns lifecycle. The Real Era Tracker suite has a narrow transformation for Firaxis type annotations; this is not a general parser for all annotated game Lua. Passing these checks does not establish engine UI-context load order, scenario coverage, or an in-game playthrough.

## Known packaging exception

`src/CivViAccess.modinfo` still lists `Platforms/Windows/Audio/English(US)/225557858.wem`, which is absent from this checkout. The verifier warns for exactly this path. Other missing registered files fail verification. The existing reference is retained until its intended source or removal is established; verification success does not mean a complete audio package. Once resolved, remove this exception from the verifier and this document.

## Final handoff results (2026-10-06)

`./scripts/Verify-Repository.ps1` passed again on the final implementation commit `253896d`: 119,941 assertions; 57 XML files, 348 VFS files, 93 replacements and 12 locale directories. The existing missing-audio exception was reported. Expected external-adapter failure diagnostics are test cases, not suite failures.

This run includes the local vanilla river fixture. It does not establish engine behavior, scenario/mod load order or in-game acceptance. All outstanding game checks are consolidated in `docs/refactor-game-tests.md`. No runtime code changed during the handoff; GitHub Actions was not run by this session.

## Historical results (2026-10-04 onward)

- Static checks passed: 57 XML files, 342 VFS files, 93 replacements, 12 locale directories.
- Minimap/manager: 16 assertions; unit browser: 40; staging lifecycle: 74; Real Era Tracker: 161; full river suite: 117,073. Text formatting and caller syntax: 210. Shared utilities and caller checks: 89. Game-state helpers: 31. Research chooser: 51; research trees: 72; research data: 54. Trade data/dropdowns: 30; trade screens: 84. Descriptor/column helpers: 28. View lifecycle: 142. Plot interactions: 41. World Builder input: 74. Total: 118,270. The complete repository suite passed after the initial staging fixes (then 54 lifecycle assertions). After the engine retest exposed the preparatory-leave regression, the corrected lifecycle suite passed all 55 assertions. The subsequent diagnostics-only addition passes 66 lifecycle assertions, including disabled logging without queries, missing parameter versus missing value, deduplication, preserved constructor returns and original exceptions. The subsequent content-preservation fix passes 74 lifecycle assertions, modeling destructive true-mode behavior and checking GUID-only/case-insensitive membership and copied identities. The user confirmed the repaired cloud-save flow works in game on 2026-10-04; no new log was inspected for exact content counts. Unrelated suites were not repeated.
- The staging lifecycle test fails against the pre-fix source at `CAI_GetRoleStatus` when it accesses a recycled control. The repaired code passes. All three changed frontend/shared replacements preserve their original source byte-for-byte outside the accessibility markers. Cloud-save creation is confirmed working by the user. Remote map-size changes still need engine testing.
- The fixture-free mode omits 264 vanilla-source assertions (116,809 remaining river/location checks). That mode passed before the corrective utility batch; it was not rerun for this batch. GitHub Actions itself has not been run in this session.
- The Minimap regression was also checked against the previous API calls in memory: it fails at the second toggle on undefined `HasWidget`, establishing that the test detects the repaired defect.
- Minimap confirmed working in game by the user. Browser also confirmed working in game by the user. The recommended browser regression checklist was: open Ctrl+U, sort/filter and switch views, select/jump/open Civilopedia, close/reopen, then cycle ready/all units with remembered sort and wrapping. Check a unit removal and local-player switch where available. Historical checks remain closed.

- User reported the formatting batch good; its pending smoke check is closed. The subsequent private dead-code cleanup passed syntax checks for all 12 changed chunks (63 assertions including the shared formatting cases). Removed functions had no references outside their definitions; dependent TopPanel helpers were removed only after their callers disappeared. Full regression suite passed; no game session was run by Codex.

- Control/collection utility checks cover live state, absent methods, untouched text, native getter errors, sparse key counts, caller syntax and explicit includes. The user confirmed the initial module batch passed. The user subsequently reported the utility work good so far; the game-state smoke was confirmed good on 2026-10-03. The user confirmed the completed technology/civics batch works on 2026-10-04.

- Corrective utility audit: 131 additional differential cases against pre-change helpers passed. All 61 inventoried modified Lua chunks compile (146 assertions including shared text cases); the main suite covers discovered CAIText/CAIControl/CAICollection callers. The river suite now includes seven live relative-location checks. docs/utility-audit.md records the audit scope and remaining families.

- Shared modules are verified in both frontend/in-game ImportFiles. Text/caller syntax coverage now includes frontend accessibility blocks, shared modules and affected framework helpers. Shared utility tests run with no Game/Players/Map dependencies. The user reported the shared/frontend batch good so far; automated checks do not substitute for engine coverage.

- Game-state tests cover the different local-player return contracts, city-state meeting, era ages, religious predicates, unmet/multiplayer names, World Builder state and all supported BBG identities. Caller syntax coverage includes CAIGameState and CAIModSupport consumers.

- Research chooser tests cover queue sentinels, current-first ordering, separately captured header deduplication, completed/current turn precedence, boost descriptions and read-only queue factory arguments. Production-widget checks cover silent stable-key restore, removed-row fallback and sibling focus. Both chooser adapters compile. The full repository suite passed after this extraction; in-game verification remains pending.

- Complete research verification: 177 assertions across chooser controls/turn/queue contracts, shared live data/topology, and both production tree screen adapters using real widgets. Coverage includes grid/graph/tree selection, dropdown persistence, native/fallback operations, disabled/reveal/tutorial gates, search/filter navigation, jump/back, queue inspection, filtered close, government slot focus, missing local player and empty catalogs. Both original adapters passed the same 72 flow checks in a one-time differential run; 338 initial/tree/filter snapshot lines match. Automated checks do not establish DLC context load order or game-engine behavior. The user confirmed the combined research test on 2026-10-04.

- Trade consolidation: full repository suite rerun and passed on 2026-10-04 (117,980 assertions). Test-TradeScreens.lua loads all six production vanilla/BTS adapters through their dispatchers and the real manager/widgets/dialog builder. Its 84 checks cover same-name origins, live controls, missing-button fallback, refresh focus, filters, confirmation/cancellation, sorting, repeat/best-route automation, overview tabs, group-ID mapping, trader actions and lifecycle cleanup. Thirty data/dropdown checks cover lookup misses, quest availability, distinct yield formats, religion, tourism/visibility wording and silent synchronization. Engine APIs and BTS sorting are mocked; actual sorting engine behavior and mod load order require the combined game check.
- Optional Test-TradeScreens.lua arguments: adapter source directory, then snapshot output path. One-time comparison against saved pre-refactor adapters passed the same 84 assertions with 201 identical widget snapshot lines. The baseline is an ignored local artifact, not a CI dependency.

- Descriptor/column stage (2026-10-05): full repository verification passed, totaling 118,011 assertions with 341 VFS files. Test-DescriptorColumns.lua exercises production descriptor selectors, key expansion, column lookup, live sort labels, failure propagation and a production Dropdown. It executes sort-menu expressions from all 15 migrated call sites against a committed 308-line pre-refactor fixture. An optional baseline directory argument compares the removed helper bodies and regenerates that fixture; this one-time mode passed 343 assertions. Normal CI uses no local baseline artifacts. The suite does not load every affected full screen or prove game-engine integration; game tests remain deferred.

- Dialog/view lifecycle stage (2026-10-05): full suite passes 118,153 assertions. Test-ViewLifecycle.lua runs all 19 migrated synchronization call expressions with real Dropdown widgets and checks existing manager modal teardown/focus behavior (142 assertions). An optional baseline directory compares the previous eight helpers as well (190 assertions). Replaced helpers do not own data sorting or game operations; tests do not establish engine callback timing. Screen-owned close/input/view-switch adapters were deliberately retained after audit.

- WorldInput plot interactions (2026-10-05): full verification passed with 341 VFS files and 118,195 assertions. Test-PlotInteractions.lua covers 41 action, permission, ordering and picker lifecycle checks with production widgets and mocked engine APIs; its optional argument loads the original WorldInput file's interaction block. Both implementations pass the same checks. The context outside the extraction and explicit wiring was compared byte-for-byte. No full engine input-context or scenario session was run.

- World Builder input (2026-10-05): full repository run passed with 342 VFS files and 65 initial WB assertions. Test-WorldBuilderInput.lua was then strengthened and independently passed 74 assertions, as did its optional pre-extraction WorldInput baseline mode; aggregate current coverage is 118,270. It uses real InterfaceMode/EditBox widgets and mocks engine placement/history. Coverage includes exact add/remove flag pairs, source marks, brush lock, visibility bridges, deferred/coalesced sight, history availability, coordinate validation, all 16 tool shortcuts, quick navigation, editor/pause keys, modal isolation and live context update/camera order. It also verifies fresh marked-source publication after controller recreation. Actual engine behavior remains deferred.

- WorldInput interface modes (2026-10-05): full repository verification passed with 343 VFS files and 119,094 assertions. Test-WorldInputModes.lua adds 824 checks using production InterfaceMode widgets, mocked target resolution and explicit native callback spies. The optional pre-extraction WorldInput argument passes the same checks. Coverage includes all registered ordinary modes, Red Death and Pirates, invalid target rejection, range/placement legality, cancellation, city management without a primary override and scenario command coordinates/subtypes. Native confirmation dialogs, context load order and engine transitions remain deferred game checks. The existing missing-audio packaging exception remains unchanged.

- Scanner/focus contracts (2026-10-05): full verification passed with 343 VFS files and 119,179 assertions. Test-ScannerContracts.lua adds 30 checks with the production manager, Settings and category manager: rebuilt/removed/hidden/unkeyed return targets, inactive roots, root focus, replacement handoff, external DMT failure recovery and internal label-error propagation. Test-ScannerCore.lua adds 55 checks for shared reveal traversal, callback arguments/order, nil scans, sorting, memberships/pruning, scanner model restoration, observer changes and propagation of all five callback-phase errors in both build paths. Its optional pre-change core argument passes the same 45 behavior-preservation checks (excluding the ten deliberately changed error-policy checks). Game input timing, full category catalogs, search/quick slots and external mod load order remain on the deferred checklist.

- Reports sections (2026-10-05): full verification passed with 345 VFS files and 119,278 assertions (211 formatting/caller checks; 98 new report checks). Test-ReportSections.lua loads the complete shared report host and both real variant adapters with production widgets, mocked native report functions and a five-return data provider. It covers base/XP2 resource details, stockpile-only resources, live flow/amenity readers, focus restoration, gossip filters/data refresh/reopen, absent local player and panel teardown. All 98 checks also pass against the previous host with a manager available at load, and all 84 widget snapshot lines match. The artificial delayed-manager case was removed in the final audit: WorldInput initializes the manager before Reports loads. BRS's copied provider is compiled after a narrow Firaxis annotation transform but its engine calls are mocked; BRS-only tabs, full Yields/City Status and real context load order remain deferred game checks. Optional arguments: shared-host baseline (or --current), snapshot output path.

- World Rankings presenters (2026-10-05): full verification passed with 347 VFS files and 119,410 assertions (213 formatting/caller checks, 130 new Rankings checks). Test-WorldRankings.lua loads the full host with production Tree/DataTable widgets under base, XP2, BBG and War Machine include configurations, using narrow native/game mocks. Coverage includes native capture order and filtered team membership, score fallback/category totals, tree/table switching, silent focus restore, unmet labels, generic native presentation, live requirements and diplomatic points, BBG details/thresholds, valid/empty/nil/failing/invalid external adapter results and close cleanup. Expected adapter-failure diagnostics are deliberately printed during the test. The previous host passes the same 130 checks; 196 widget snapshot lines match. Optional arguments: prior host path (or --current), then snapshot output path. Real scenario population, all other victory tabs and mod/context integration remain deferred game tests. No delayed-manager case was introduced; WorldInput initialization order is the project contract.

- ProductionPanel queue (2026-10-05): full repository verification passed with 347 VFS files and 119,455 assertions. `Test-ProductionQueue.lua` adds 45 checks using production manager/MenuItem/List widgets, the actual panel queue and teardown blocks, and mocked native queue callbacks. Coverage includes all four queue directives, current production's live text, native zero/seven index boundaries, physical Delete/Shift+Up/Down handling, positional and stable focus, silent refresh, sibling focus, missing data/city/queue/page, unknown entries, teardown/reopen and native error propagation. The same 45 checks pass against the prior host's queue blocks via its optional first argument. The suite compiles the full host but does not execute the full production/purchase or scenario adapters; their native engine integration remains deferred. The ignored baseline is not a CI dependency. No player-visible behavior change is intended.

- Final audit (2026-10-05): full gate passes 119,519 assertions, 348 VFS files, 57 XML files and 93 replacements. `Test-FinalUtilityAudit.lua` covers setup parameter matching/sorting/fallback, replay number formatting/raw boolean preference parsing, identifier sanitation, live/absent religion names, native error propagation and real TreeItem/SubMenu descendant collapse (60 assertions). Optional baseline directory `obj` adds comparisons against removed setup helpers and source outside seven frontend accessibility blocks (649 total); normal CI needs no baseline. Reports tests use the real initialization order and retain all 98 assertions; its 84 snapshot lines match before/after the manager cleanup. Full frontend game flows, scenarios and optional mods remain engine-validation boundaries. No game tests were performed by Codex.

- CAI namespace migration (2026-10-06): full repository verification passes 119,681 assertions with 348 VFS files and 93 replacements. Test-CAINamespace.lua adds 94 checks for real caiUtils getters, shared native table identity, repeat inclusion without field resets, cross-context replacement/teardown, active-player message buffers and actual manager/audio initialization/shutdown. Existing suites now mock the CAI-owned fields and use the production accessors through test-support/CAIAccessors.lua. Getter callers join the syntax gate (285 formatting/syntax assertions); leading UTF-8 BOMs and all marked full replacements are handled explicitly. A one-time comparison preserves source outside 31 full-replacement accessibility blocks, with only the old CAI bootstrap comment in Options updated. Static verification rejects retired top-level CAI-prefixed ExposedMembers fields. This does not establish live Civ VI context loading or optional-mod integration.

- Scenario/mod queries (2026-10-06): full verification passes 119,941 assertions, 348 VFS files and 93 replacements. Test-ModSupport.lua adds 255 assertions for all ten scenario predicates, standard/expansion/custom rulesets, nil/API fallback, live optional-mod changes, all three BBG IDs and propagated registry errors. It executes actual ProductionPanel and WorldRankings bootstrap source to verify Heroes pack/mode combinations, BBG/base selection and eight scenario priorities over BBG. Existing Trade, Reports and Rankings suites now use real CAIModSupport with registry-boundary mocks. Static verification rejects direct scenario/active-mod detection in authored in-game Lua. Syntax/formatting coverage is 290 assertions. The Babylon ID/mode correction is verified against the native manifest and boolean configuration definition; live mod/VFS interaction and tutorial progression remain deferred game checks.
