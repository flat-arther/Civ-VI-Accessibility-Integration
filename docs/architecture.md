# Architecture and source layout

[Documentation index](index.md)

CAI adds keyboard navigation and screen-reader output to Civilization VI through Lua UI replacements and a native bridge.

- [CivViAccess.modinfo](../src/CivViAccess.modinfo) registers virtual files, imports and UI replacements.
- [Front end](../src/UI/frontEnd/) contains full screen replacements. [In-game screens](../src/UI/inGame/) wrap the selected vanilla, expansion or scenario context.
- [Shared modules](../src/UI/shared/) provide common utilities. [UI manager](ui-manager.md) covers focus, events and widgets. [Lua annotations](../src/ideHelpers.lua) document their contracts.
- [Input](input.md), [speech](speech.md), [localization](localization.md) and [mod support](mods.md) describe shared integration points.
- [Setup](setup.md) covers the local environment. [Verification](verification.md) explains automated checks and links to game results.

## Screen replacements

- In-game screens use `{OriginalName}_CAI.lua`. Preserve scenario and mod precedence. Include `CAIModSupport` before querying activation. For DLC variants check `IsExpansion2Active()`, then `IsExpansion1Active()`, then base. Include the selected script before wrapping its named functions. Included locals are unreliable through `_G`.
- Front-end and shared screens use full vanilla copies. Keep changes between `--#Accessibility integration` and `--#End of accessibility integration` immediately before the final `Initialize()`.
- Register each replacement in the top-level file list and `ReplaceUIScript` in [CivViAccess.modinfo](../src/CivViAccess.modinfo). Preserve the original `LuaContext` and point `LuaReplace` to the new script. Add wildcard-resolved in-game scripts to `CAIInGame` imports. Give helpers unique names and import them in each required context.
- Keep scripts in `scripts/`, developer tools in `tools/`, vendored dependencies in `extern/`, documentation CSVs in `docs/data/` and local build products in `obj/`.

## Refactor review: current CAI integration boundaries (2026-10-01)

- Unit-browser extraction boundary: `CAIUnitList` is only referenced in UnitPanel's context. Next/previous unit cycling shares its sort state and fixed distance anchor, so that behavior belongs with the browser module. Its category filter applies only to browser rows, not cycling. Reopening currently selects table view while retaining filter/sort. `UnitFocusKey` duplicates `UnitRecordFocusKey` exactly (`unit:list:<owner>:<id>`); the shared helper can replace it without changing widget identities. UnitPanel retains the game/Lua event subscriptions and passes its live summary, activity-rank, adjacent-enemy, and park-charge functions to the module.
- Implemented 2026-10-02: `CAIUnitBrowser.Create(dependencies)` returns `Open`, `Close`, `Cycle`, `OnCursorMoved`, `OnUnitsChanged`, and `OnUnitStateChanged` callbacks. Browser widgets, records, sort/filter state, and cycling anchors are private per instance. `UnitPanel_CAI` owns one instance and keeps its original engine/event/input routing. The module imports existing shared record helpers; UnitPanel provides manager/cursor references, selected-unit and summary readers, park-charge and activity/enemy readers, and the optional Black Death property-key table. There is no longer a context-global `CAIUnitList`; the duplicate `UnitFocusKey` was removed in favor of `UnitRecordFocusKey`. The new helper is registered in both Files and CAIInGame imports, without an additional UI context.

- `caiUtils.lua` includes `textProcessing`; that file is registered for frontend and in-game imports. Its `ProcessText(text, tidy)` is already the final token/speech normalization entry point, with `tidy=false` preserving layout. Local `NormalizeText` in ClimateScreen and DiplomacyActionView currently only handles nil/string conversion; their `JoinNonEmpty` implementations repeat the same operation. Diplomacy's `SplitLines` normalizes CRLF/CR and drops empty lines, while `inGameHelpers_CAI.SplitFormattedLines` additionally trims ASCII whitespace. Consolidation must retain those intentional output differences and UTF-8 safety.

- `MinimapPanel_CAI.lua` formerly called the absent `mgr:HasWidget(m_caiLensList)` in its lens open/toggle paths. Repaired using `mgr:GetWidgetById(LENS_LIST_WIDGET_ID) == m_caiLensList`: default lookup searches stack roots, and identity comparison rejects stale references. Production Minimap/manager regression reproduces the old second-toggle failure and passes with the repair, including covered roots and external removal.
- Removed the obsolete `LeaderView_CAI.lua`, which used `CreateUIWidget`, `WidgetTemplateHelpers`, callback fields, and literal speech. It had no File/import/replacement registration, source Lua/XML reference, or vanilla LeaderView wildcard include. The decompiled vanilla `LeaderView.xml` owns its `LeaderView` context and `Popups/LeaderView.lua` has no include hook for this unregistered CAI file. Active diplomacy implementations are unchanged.
- WorldInput recommendation cleanup is present: `RegisterCAIEvents()` calls `CAIRecommendationLogic.Initialize()`, while the outer `OnShutdown` wrapper calls `CAIRecommendationLogic.Shutdown()` after `UnregisterCAIEvents()`. Refactoring lifecycle ownership must preserve both paths.
- Scanner return-focus audit completed (2026-10-05): category management and Settings use the public CaptureReturnFocus/RestoreReturnFocus token contract; see [scanner contracts](scanner.md).
- Scanner callback audit completed (2026-10-05): bundled callback errors propagate directly; the optional DMT lookup recovers at its external call boundary.
- `TechTree_CAI.RebuildTechViews()` and `CivicsTree_CAI.RebuildCivicsViews()` each rebuild tree, grid, and graph. This establishes repeated work, not a measured performance defect. Their tier calculations differ: technology derives prerequisite columns, while civics uses its supplied Column value.


- City-banner `CityBannerReadGrowthInfluence` (default 2) reads the owned city's live `city:GetYield(YieldTypes.PRODUCTION)` immediately before the production-item tooltip. Match vanilla `Assets/UI/CitySupport.lua` by flooring to one decimal; use the city-panel production icon and `toPlusMinusString` speech format. Foreign-city buckets omit this yield.

Documented APIs used by the CAI accessibility mod. Updated as new patterns are discovered.

## Shared CAI namespace

`caiUtils` aliases the always-present native `ExposedMembers.CAI` table as `CAI` and installs colon-style getters before including other utilities. CAI-owned systems and state live only under that table. External mod contracts such as `ExposedMembers.RMA` remain external.

- Consumers use `CAI:GetUIManager()`, `CAI:GetAudioManager()`, `CAI:GetCursor()` and `CAI:GetInfo()`.
- Other getters: `GetWorldBuilderVisibilityManager`, `GetWorldClimateHistoryManager`, `GetUnitNumbers`, `GetRealEraTracker`, `GetQuickDeals`, `GetReports`, `GetWorldRankings`, `GetTutorialState`, `GetTutorialWorldAnchor` and `GetMessageBuffer`.
- Owners publish/clear `CAI.UIManager`, `CAI.AudioManager`, `CAI.Cursor`, `CAI.Info` and the correspondingly named fields. Getters read the current field without creating or caching an instance. Existing context initialization/teardown and per-session rebuilding remain authoritative. Re-including caiUtils does not reset fields or native methods.
- `CAI:GetMessageBuffer()` returns the current player's buffer through `CAI.MessageBuffer.GetActive()`, not the provider table. It returns nil before the in-game provider is published.
- State variables are `CAI.Active`, `CAI.CloudSaveLoadPending`, `CAI.WorldBuilderInjectedMapPath`, `CAI.EspionagePopupDialogId` and `CAI.PlagueLensActive`. False Active means suspended; nil retains the previous active-by-default behavior. Frontend handoff fields remain shared into the world context.
- There are no compatibility aliases on ExposedMembers. WorldInput still initializes the manager before other in-game screens. The manager's existing foreign-context shutdown guard checks ExposedMembers availability and current manager identity before removing stale roots.

## Lua Context Notes

- Included Civ VI Lua panel files expose their top-level functions directly in the current chunk after `include("...")`, so wrappers can usually reassign names like `PopulateWonders = WrapFunc(PopulateWonders, ...)`.
- Do not rely on `_G` or `rawget(_G, ...)` for panel helper discovery in Civ VI UI contexts. These globals are not consistently available/mod-safe in this project; prefer explicit one-by-one capture/wrapping of the functions you need.

## Module ownership and release policy

- CAI owns all mod cross-context systems and state. caiUtils aliases ExposedMembers.CAI and supplies colon-style system getters; owners publish/clear CAI fields. Do not restore top-level CAI-prefixed ExposedMembers fields. External mod bridges retain their original contracts.
- Keep screen-specific code together unless demonstrated reuse or a concrete maintenance benefit justifies extraction. A separate responsibility or shorter host file alone is insufficient; the ProductionPanel queue extraction was reversed on this basis.
- `docs/ui-manager.md` defines the class-based framework; `src/ideHelpers.lua` defines annotations. Retired template APIs stay retired. Manager owns focus; screens use widget events, stable FocusKey identities, and public capture/restore operations.
- Preserve vanilla callbacks, input contexts, dialogs, DLC/scenario wrappers, live control text, and game state changes. Cross-context/local include behavior and VFS registrations constrain module extraction.
- New imported helpers require collision-safe names and appropriate File/ImportFiles registration; screen replacements also require their existing ReplaceUIScript mappings.
- Frontend/shared screen changes are restricted to accessibility blocks. Standalone shared utility modules may be refactored as explicitly requested. Generic utility modules belong in UI/shared; game-specific utilities retain in-game ownership. Screen ownership is a valid boundary; keep diplomacy behavior together.
- Before 1.0.0, releases increment the minor version and reset patch to zero.

## Migration history

- The class-based UI migration and subsequent gameplay, scenario, mod integration, scanner, speech, World Builder, and frontend corrections were implemented across the earlier sessions. All historical pending checks are now closed by the user's confirmation.
- Full former status retained in `docs/project-status-archive-2026-10-01.md` with an explicit test-closure notice. Its pending wording is historical, not an active work queue.
- Review added the refactor plan and API findings. Phase 1 repaired Minimap and removed obsolete LeaderView; Phase 2 extracted the browser, reused shared focus-key formatting, and consolidated widget-test setup. Frontend and localization remain unchanged; shared textProcessing is the explicitly authorized formatting exception. Changelog records the player-visible lens fix; browser extraction intentionally preserves behavior. Formatting comparison against pre-refactor helpers passed 320 representative cases. Verification docs explain test scope and the audio exception later resolved by the [cinematic audio work](cinematics.md).
