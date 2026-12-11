# Barbarian Clans reward coverage

Static investigation, 2026-12-11. User requires camp coverage to include Clans mode, base/XP1/XP2 compatibility, no native hooks, and no guessed actor attribution or pairing floating text with unrelated events. No runtime behavior changed and no live game testing performed. Module hashes and research tooling are recorded in `floating-reward-binary-investigation.md`.

Implementation follow-up: the user subsequently authorized matching actor events to native text. The WorldViewPlotMessages replacement buffers camp activations/local clan-raid commands and pillage actor/target records; it speaks only uniquely matched native rewards with localized context. A live dispersal trace showed activation/command but no XP floater. The user then requested removal of the clan XP path; XP matching/formatting is excluded for clan dispersal, including coastal coalescing. Other matched bonuses remain, without recreated formulas. The one-second timing/position match remains a heuristic requiring game validation. Other-player clan raid attribution is unresolved and withheld; this implementation does not establish complete all-player camp coverage. Full pending checks are in `docs/verification.md`.

## Findings that change the implementation plan

- A clan outpost is not an ordinary gold-paying camp on entry. Normal camp activation explicitly delegates to the clan manager when the mode is active.
- **Raid Clan pays gold and leaves the outpost. Disperse Clan destroys it and awards eligible unit XP, not ordinary camp gold.** Dispersal can also grant separate faith, GS healing and configured replacement-goody rewards. Zero gold in its activation event is intentional, not missing normal gold.
- **Coastal Raid against a clan outpost uses the clan dispersal routine.** An implementation limited to the Disperse Clan command would miss this path.
- Own successful clan raids have a Lua command signal, but **that specific producer explicitly suppresses it for other players**. The clan native raid/dispersal events are not registered as named Lua events in the inspected executable.
- Native command help has an omitted third unit-context argument. It can provide the engine's own raid reward description, but is not a standalone numeric reward getter or an action-success signal.

## Own raid success signal and its limits

The raid command object's vtable at base VA `0x1807B2000` contains executor RVA `0x4E9290` and contextual help RVA `0x4E8F90`. Execution resolves the clan and tribe data, calculates gold with RVA `0x4A7050`, credits the treasury, formats the gold floater, updates conversion/cooldown/raid state, publishes native clan-raid metadata, then calls common command notification RVA `0x34410` at `0x4E94F3`. The failed unit-coordinate, clan lookup and tribe lookup branches bypass that notification. Zero calculated gold still permits the completed raid path; do not equate zero reward with failed execution.

Equivalent successful notification calls: XP1 RVA `0x57D543`, XP2 `0x662F93`. Common notification helpers are base `0x34410`, XP1 `0x352D0`, XP2 `0x3E410`.

Each common helper compares the unit owner against the native **local player** before emitting native message kind `0xFC7DB95E`. Base local getter RVA `0x3AD40` resolves to manager RVA `0x4C36C0`; gameplay Lua `Game.GetLocalPlayer` wrapper RVA `0x55E3D0` calls the same getter. This is a local-player test, not merely an active-turn or visibility check. Therefore it does not announce other players' successful clan raids, even if their outpost/unit is visible.

The executable maps that kind to `UnitCommandStarted` through adapter RVA `0x1556E0`, native event insertion RVA `0x12D010`, Lua callback RVA `0x4BCE50` and serializer RVA `0x15DAD0`. **Five** numbers reach Lua:

```lua
Events.UnitCommandStarted(playerID, unitID, commandHash, data1, data2)
```

Both data fields are zero for this common raid-completion producer. Neither is a gold amount or success flag. Other commands can supply command-specific values, and some have their own earlier/later emissions; do not generalize the clan-raid timing to all commands.

Thus filtering this event by `GameInfo.UnitCommands["UNITCOMMAND_TREAT_WITH_CLAN_RAID"].Hash` gives an actor-bearing post-execution route for the local raid path in these builds. This does not establish a general request/success contract for network rejection, command replacement, arbitrary mods, or every historical version. In-game observation remains needed before shipping.

## Reward amount and native help query

The raid calculator uses the actor's standard camp improvement gold adjustment plus that improvement's `DispersalGold`, followed by game-speed cost scaling. Its tribe/location arguments do not enter the traced arithmetic. Contextual command help calls the same calculator at base RVA `0x4E90C5`; execution calls it at `0x4E938B`. This avoids a separate hardcoded raid-gold amount.

The public Lua wrapper accepts:

```lua
UnitManager.GetCommandHelpText(commandHash, playerID, unit)
```

The third argument was missing from the IDE annotations. Base wrapper RVA `0x547D50` reads argument 3 through RVA `0x43B9F0` and passes the unit descriptor to RVA `0x99760`, which resolves the native unit and calls the command's contextual help method. XP1 RVA `0x5DC2F0` and XP2 `0x6C08E0` do the same. It does not first require CanStartCommand to succeed, so cooldown alone does not block help generation.

For Raid Clan, the help method reads that unit's coordinates and resolves the clan there. **Always supply a valid unit context still on the relevant outpost.** Calling this unit-dependent help override with only the two historically annotated arguments is unsafe: the traced method dereferences the unit pointer without a null check. Do not run a missing-unit probe. A moved/destroyed unit or no clan at its present position also prevents relying on the contextual description as the historical award.

The return is localized help containing gold, conversion-point reduction and interval, not a structured gold result. It can be read as native contextual help; extracting just the numeric reward by English matching or assuming every localization/template has the same structure is not justified. A concise independently formatted reward still needs the live adjustment value. No direct Lua getter for the accumulated treasury dispersal adjustment was found. `GameEffects` can expose applicable modifier definitions/subjects, but exact reconstruction of evaluated/conditional adjustment state remains to be validated.

## Dispersal, coastal raids and extra rewards

Base Disperse Clan executor RVA `0x4DD8F0` invokes shared clan manager RVA `0x4A5CF0`, then the common local command notifier. The manager also receives coastal raids: `Unit_Operations_CoastalRaid.cpp` execution checks Clans mode and the target camp type, then calls that same manager at RVA `0x4EE9EA`. This happens before returning to the generic operation continuation. XP2 shared coastal execution and its XP2 override call the same clan manager at RVAs `0x66705A` and `0x74BAAA`. The source-path strings and shared calls establish this rather than inferring behavior from the action name.

The shared manager:

- Publishes ImprovementActivated with the actor and original improvement, but default subtype/value zero. Its coordinates are taken from the **unit**, so an offshore ship's event coordinates are not necessarily the destroyed outpost coordinates. Do not use them to look up a clan name or target plot.
- Removes/replaces the outpost, publishes unit-entered-camp and native clan-dispersed signals, and updates camp-clear statistics.
- Grants optional speed-scaled faith from dispersal. XP2 additionally processes its healing-from-dispersal state. These are separate from the zero activation value.
- Reads `XP_EARNED` for `UNITCOMMAND_TREAT_WITH_CLAN_DISPERSE` (installed value 10), checks unit experience eligibility, and invokes the unit experience award routine. That routine has additional experience processing. The configured amount and command help are **nominal XP**, not independently proven to equal the final applied XP for every unit/state.
- Can trigger a configured replacement goody reward. The resulting GoodyHutReward should be handled by the village path, not counted a second time as camp gold.

The manager submits ImprovementActivated before these later bonus steps. A listener on it should not assume all bonuses/XP are already reflected in the live unit/player state when considering event timing. Lua UI delivery relative to sequenced state still needs live observation.

The executable contains the native names `GameCoreEvent::BarbarianClanRaided`, `GameCoreEvent::BarbarianClanDispersed` and `GameCoreEvent::UnitExperienceChanged`. Static scans find no corresponding plain Lua name/lCreate registration for these three, unlike UnitCommandStarted, ImprovementActivated and clan-conversion events. Merely listing UnitExperienceChanged in the IDE is not evidence that `Events.UnitExperienceChanged.Add` exists in the installed game. Do not invent or rely on those callbacks.

## Coverage decisions

- **Ordinary camp, unit entry:** direct ImprovementActivated GOLD/value path; additional faith/healing are separate bonuses. Combat XP from fighting the defender is not automatically a camp-clear reward.
- **Clan outpost, entering it:** no ordinary auto-clear/gold announcement solely from movement.
- **Raid Clan:** local post-execution command signal established; the reward calculator/native contextual help identified. Other players' reliable raid attribution and a structured Lua amount remain gaps.
- **Disperse Clan:** actor-bearing activation with no gold; announce dispersal as an action, and only announce bonus/XP amounts from a verified reader. Never substitute ordinary camp gold.
- **Coastal Raid on clan outpost:** same dispersal reward family, potentially offshore actor; a command-only listener misses it.
- **City-state conversion:** handle its existing conversion notification. Improvement disappearance is not evidence that a player's unit earned a camp reward.
- **Other removal, map editing, scenario/script replacement:** plain ImprovementRemovedFromMap supplies no reliable award/actor contract. Do not fabricate a reward from disappearance.
- **Hire, bribe, ransom, incite:** separate clan transactions already represented by native UI; they are not camp reward floaters and must not be included by a broad clan filter.
- **Repeated raids, hotseat/local-player changes, rapid actions:** preserve native success/cooldown rules, use the current local player, and never assign a floater to a globally cached last actor. No broad watcher/state-difference heuristic is proposed.
- **Fog and unmet players:** native event delivery alone is not authorization to disclose hidden actions. Preserve local visibility and existing name-visibility rules for any eventual other-player path.

## Verification and conclusion

`obj/reward-re/verify-clan-notify.py` emulates the extracted notification helpers in base/XP1/XP2, substituting deterministic external function returns in emulated memory. It checks owner/local-player combinations, IDs, event kind, command hash and both zero data fields, and verifies five numeric Lua arguments: **190 assertions pass**. It does not invoke the game, inject a hook, or test real event order. Source/diff checks pass; binaries are unchanged.

This establishes the clan success path and the important exclusions, but **does not establish complete attributed reward coverage** under the current Lua-only/no-event-pairing requirements. The remaining blockers are other-player clan raid observation, concise structured access to the evaluated raid adjustment, and exact extra faith/healing/XP handling. The confirmed local route must not be presented as all-player support or shipped as if every camp case were solved. Next implementation should be gated on resolving these gaps or explicitly accepting narrower behavior; no such scope reduction is assumed here.
