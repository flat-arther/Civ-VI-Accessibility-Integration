# Observer mode

[Documentation index](index.md)

## Observer-mode integration audit (2026-09-17)

The UI tree contains 104 Lua files with 549 direct references to local/observer player ids, `PlayersVisibility`, diplomacy, met state, war state, or the observer sentinel. These are not all defects: gameplay action screens must remain tied to the actual local player. The recurring defect is that several read-only systems use one id for five different concepts that diverge in observer mode:

- **state key:** whose cursor/scanner/message state bucket CAI stores; `PlayerTypes.OBSERVER` is valid here
- **ownership perspective:** whose objects are "mine" or enemies; this is absent for an observer, so every owner resolves neutral
- **identity knowledge:** which player names may be disclosed; a see-all observer knows all configured identities
- **visibility perspective:** local player, observed player, see-all observer, or the World Builder Set Visibility player's reveal model
- **action authority:** the real playable local player allowed to issue commands; this is absent for observers and must never fall back to the state/visibility id

Integration plan:

1. **Central viewer policy in `caiUtils.lua`.** Add one context resolver returning `StateKey`, `IsObserver`, `IsWorldBuilder`, `OwnershipPlayerID`, `VisibilityPlayerID`, `IsSeeAll`, and `ActionPlayerID`. Add shared queries for plot reveal/visibility (with the World Builder gate first), unit visibility, player identity knowledge, relative ownership stance, and resource visibility. Keep the existing small helpers as compatibility wrappers during migration, then remove duplicate local implementations.
2. **Core navigation/read surfaces.** Migrate cursor zones/audio, plot tooltip, surveyor, World Scanner utilities/categories, hex/range utilities, focused-widget Civilopedia lookup, Map Search, and World Input's passive plot descriptions. Observer policy: all ownership stances neutral, all identities/resources knowable in see-all mode, and no `PlayersVisibility[1000]` lookup. Set Visibility continues to override see-all plot access for the selected player.
3. **Ambient/event systems.** Migrate reveal announcements, unit movement logging, climate-history collection, unit-flag details, and other background readers. Generic see-all observers can read visible world events but classify every owner as neutral; World Builder should suppress turn/gameplay event streams that the editor does not meaningfully produce. Event caches remain keyed by `StateKey`, never by `ActionPlayerID`.
4. **Action versus inspection separation.** Audit UnitPanel, WorldInput interactions, city/production/research/government/trade/espionage screens, diplomacy, reports, and launch-bar actions. Read-only inspection may use viewer/visibility helpers; commands, selections that mutate gameplay, purchases, diplomacy, and player operations must require `ActionPlayerID`. An observer should get an unavailable/read-only result rather than dereferencing `Players[1000]` or silently borrowing an observed player.
5. **Scenario and followed-player semantics.** Test generic observer, World Builder, autoplay/followed-player observation, hotseat, and Pirates/Civ Royale separately. Ownership remains neutral whenever `IsObserver` is true, but visibility follows `VisibilityPlayerID` when observing a real player and becomes see-all only when `IsSeeAll` is true. Scenario-private information keeps its existing scenario-specific disclosure rules unless the mode is explicitly see-all.
6. **Regression enforcement.** Add a repository audit script that flags new direct `PlayersVisibility[Game.GetLocalPlayer()]`, `Players[Game.GetLocalPlayer()]:GetDiplomacy()`, and raw observer-sentinel branches outside an allowlist. Test ordinary local play for fog/met-state privacy, observer read-only behavior, World Builder with and without Set Visibility, and hotseat state isolation.

Highest-confidence remaining gaps found in the audit: `PlotToolTip_CAI` and `CAIWidgetHelpers_PediaLookup` duplicate observer visibility/resource gates; `MapSearchPanel_CAI` dereferences an observer visibility object without a nil/see-all path; `interfaceInfoHelpers_CAI` mixes action-unit visibility with passive viewer visibility; `UnitMoveLog_CAI` cannot see units through observer id `1000` and classifies from an observer player object that does not exist; `WorldClimateHistoryManager_CAI` builds an empty snapshot for the observer; and `RevealAnnouncements_CAI` has state-key support but no World Builder selected-player reveal policy. Player-action surfaces using `Game.GetLocalPlayer()` are not automatically gaps and must be reviewed under step 4 rather than mechanically converted.
