# Reveal announcements

[Documentation index](index.md)

## Visibility events and batching

- `WorldInput_CAI.lua` also drives `RevealAnnouncements_CAI.UpdateVisibility()` through a `ContextPtr:SetUpdate(...)` timer hook so visibility event speech can be throttled without speaking directly inside engine callbacks.
- `RevealAnnouncements_CAI.lua` subscribes to `PlotVisibilityChanged`, `UnitVisibilityChanged`, `ImprovementVisibilityChanged`, `ResourceVisibilityChanged`, `CityVisibilityChanged`, `DistrictVisibilityChanged`, and `LocalPlayerTurnBegin`.
- All visibility callbacks refresh the same 0.5 second quiet-period timer. Plot callbacks still own the reveal/revisit plot-state buffer, while the other visibility callbacks exist so late deferred object events can extend the burst instead of letting the queue flush early.
- If `LocalPlayerTurnEnd` fires while the timer is pending, the batch uses the while-moving setting immediately. Turn end still refreshes snapshots silently when idle. `scripts/Test-MapImprovements.lua` checks both movement settings and verifies that turn start never replays the batch.
- `PlayerStateManager` keeps the plot buffers, unit and improvement snapshots and timer separate for each viewing player.
- Reveal announcements now mirror the older Civ V-style split:
  - reveal tracks first-reveal plots separately from revisit-visible plots
  - first reveal is detected from a Lua-side `PlayerVisibility:IsRevealed(plot)` snapshot rather than a custom C++ hook
  - the reveal line speaks `<N> tiles revealed` when unexplored plots were involved, otherwise `Revealed`

## Snapshot changes and speech

- Unit reveal and hidden speech is snapshot-driven:
  - visibility events only refresh the shared timer
  - flush rebuilds the currently visible foreign-unit set from live unit state
  - reveal units are `current - previous`
  - hidden units are `previous - current`
  - destroyed or captured units are dropped from the hidden line by checking whether they still exist under the previous owner
  - this avoids noisy cross-map `UnitVisibilityChanged` callbacks from speaking units the player never locally saw
- First-reveal payload mirrors the older Civ V reveal model while using Civ VI's visibility APIs:
  - units can speak on first reveal or revisit, but only from the visible-unit snapshot diff
  - cities and resources speak only for first-reveal plots
  - foreign districts and foreign ordinary improvements speak only for first-reveal plots
  - city-center districts are skipped because they are redundant with city announcements
- Reveal-payload skip rules mirror the older mod logic:
  - natural wonders are excluded from the reveal payload
  - tribal villages are excluded from the reveal payload
  - barbarian outposts appear under Improvements on first reveal even without a known owner. `scripts/Test-MapImprovements.lua` checks discovery, revisit, disappearance and village exclusion.
  - own units, own cities, own districts, own improvements, teammates, and unmet foreign players are filtered out
  - foreign districts use live `plot:GetDistrictType()` / `GameInfo.Districts[...]` and skip `DISTRICT_CITY_CENTER` plus internal-only districts when detectable
  - foreign improvements use live `plot:GetImprovementType()` / `GameInfo.Improvements[...]`; ownership comes from `plot:GetImprovementOwner()`
- Gone speech is snapshot-driven for Civ VI's special removable improvements:
  - barbarian outposts are still the `IMPROVEMENT_BARBARIAN_CAMP` improvement with `BarbarianCamp="true"`
  - tribal villages are still the `IMPROVEMENT_GOODY_HUT` improvement with `Goody="true"`
  - both use `RemoveOnEntry="true"` in `decompiled/Assets/Gameplay/Data/Improvements.xml`
  - CAI seeds the snapshot from revealed plots and updates it on visible visits. `ImprovementRemovedFromMap(x, y, owner)` immediately forgets a tracked improvement in the viewing player's sight, even when entering the tile causes no visibility change. A removal under fog stays in memory until the player sees the changed tile again.
  - `scripts/Test-MapImprovements.lua` checks that visible removals stay silent on revisit and unseen removals produce one Gone announcement for each kind.
  - unlike the older Civ V-style file, this Civ VI version still cannot bootstrap from a revealed-improvement memory API because I did not find a Civ VI Lua equivalent to `GetRevealedImprovementType(...)`
- Flush grammar is line-oriented rather than queue-category-oriented:
  - reveal speaks either `<N> tiles revealed: ...`, `<N> tiles revealed`, or `Revealed: ...`
  - hidden speaks `Hidden: ...`
  - gone speaks `Gone: ...`
  - repeated labels aggregate to `count + label`
  - reveal payload section order is `Enemy`, `Units`, `Cities`, `Resources`, `Districts`, `Improvements`

## Exploration announcements

- Reveal announcements batch newly explored tiles and newly visible foreign cities, resources, districts, improvements, and units. They distinguish units becoming hidden from objects known to be gone, avoid duplicating natural-wonder and tribal village discoveries, append to the `reveal` message-buffer category, and respect the turn-start, while-moving, and outside-turn settings. Hotseat outside-turn announcements wait for the affected player's turn.
