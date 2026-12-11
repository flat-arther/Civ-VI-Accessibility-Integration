# Floating reward binary investigation

Static investigation, 2026-12-11. No game binaries or runtime mod code changed; no live game verification performed. The Lua-only follow-up below supersedes the initial native-bridge proposal. User requires base/expansion compatibility and rejects native hooks.

Implementation follow-up: the user subsequently authorized the event/text matcher. `WorldViewPlotMessages_CAI.lua` now buffers actor signals and native text, with a bounded Lua gameplay pillage queue, localized actor context and conservative audience/visibility/ambiguity handling. No binary hook or reward-formula recreation was added. See `docs/game-api.md` for implementation details and `docs/verification.md` for outstanding game checks. The static findings below remain evidence, not live validation; other-player clan raid attribution is still unresolved.

## Build and method

User-specified installation: `C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization VI`.

- `Base/Binaries/Win64Steam/CivilizationVI.exe`, SHA-256 `080928a2820d341f4dfaa07877d7b11a6a1a007752c39f09330a70993b10456b`.
- `DLC/Expansion2/Binaries/Win64/GameCore_XP2_FinalRelease.dll`, SHA-256 `4de40abf7c739f53c1f3f825863ace84dc220e5a42d87620e56fceaf3fbd4dc8`.
- Also scanned base GameCore and XP2 Release strings/references. Detailed traces below concern the executable and XP2 FinalRelease above; do not generalize their addresses to other builds, DX12, XP1, Mac, or base gameplay.

Used pefile and Capstone, installed only under ignored `obj/reverse-tools`. ASCII string references were located through RIP-relative loads and followed through Lua registration, event callbacks, argument serialization, native text generation and reward calculation. PE exception ranges can describe only a fragment of a function; adjacent fragments were inspected explicitly where needed. Anonymous routine descriptions below are inferred roles, not recovered C++ symbol names.

Research scripts and disassembly evidence remain under ignored `obj/reward-re`: `fastscan.py`, `broadscan.py`, `dump.py`, `constants.py`, JSON string-reference reports, and named trace text files. These are investigation artifacts, not runtime dependencies. Addresses below are RVAs (subtract the preferred image base); add the actual module base when debugging.

## Lua event payloads: confirmed serialization

The executable's event registration leads through the native callback to a serializer that pushes precisely these arguments:

- `WorldTextMessage`: serializer RVA `0x15DCE0` pushes message type, floating-point delay, x, y, text, visibility, target player. Payload offsets are `0`, `4`, `8`, `0xC`, `0x10` (text), `0x110`, `0x114`. The callback at RVA `0x4BFEE0` calls this serializer. There is no eighth actor or amount parameter hidden beyond the vanilla Lua function signature.
- `GoodyHutReward`: callback RVA `0x4BF460` uses serializer RVA `0x15C200`, which pushes four numbers from offsets `0` (signed 16-bit), `4`, `8`, `0xC`. Official Pirates/Red Death UI establishes their meaning as player, unit, reward type, reward subtype. No fifth amount parameter is serialized.
- `UnitEnteredBarbarianCamp`: callback RVA `0x4BB6E0` uses serializer RVA `0x15D450`, which pushes two numbers: signed 16-bit owner/player at offset `0`, unit ID at offset `4`. This resolves the previously undocumented camp-event arguments. The exact gameplay coverage (camp dispersal versus clan raid, coastal raid, conversion, etc.) still needs producer tracing or live verification; the event name alone does not prove it covers every reward.

The camp `Call` binding at RVA `0x3C0350` also reads those two arguments through RVA `0x15BB10`. Such bindings must not be invoked to simulate actual rewards during normal play.

## World text carries more data before Lua

XP2's `Game.AddWorldViewText` registration at RVA `0x6D632A` binds RVA `0x6D64A0`.

- The table overload reads the known message type/text/plot/visibility/target/delay fields and submits them through native parameter objects to RVA `0x5FC0A0`.
- The positional overload additionally accepts an optional sixth object. Its code recognizes a unit, city or another component-bearing object and constructs an eight-byte component reference: owner/player, component type, object ID. It calls RVA `0x5FB420` with this reference, coordinates, text and timing values.
- The common native helpers at RVAs `0x5FB2A0` and `0x5FB420` take a message descriptor, component reference, coordinates and already formatted text. They attach component metadata to the native visualization message. The latter also attaches timing values. Unit and city component cases have distinct metadata keys.
- Native pillage text explicitly constructs this component reference from the rewarding unit's owner at unit offset `0x128`, ID at `0xB0`, and component type `1`. It uses the unit position for that text call; the reward calculation separately receives the target plot. This independently explains why matching only the raid target against floater coordinates is unsafe.
- A native yield grant text path at RVA `0x2C377A` constructs a city component reference (type `2`) alongside its formatted yield description and city position. A bridge must interpret the component type rather than assume every message refers to a unit.

The executable registers native message kind `0x45B517D6` with WorldTextMessage construction at RVA `0x15A210`. This copies text/position/type/delay and reads visibility (`0xF36F4928`) and target (`0x26E75D17`) independently, defaulting them to `0` and `-1`. Component references are retained in native dispatch context, while the seven-field Lua serializer above exposes none of them. Therefore a missing target does not mean an absent native source object, and the target is not an implicit copy of the source owner. Correction from the first pass: the registration loop stores each handler after inserting its key; RVA `0x142EF0` belongs to the preceding key, not this message.

No Lua accessor for that native dispatch context was established. `UI.AddWorldViewText` in the executable also has table and positional producer paths (binding RVA `0x1A2F60`); being a producer does not make it an observer of engine-generated messages.

## Pillage calculation and formatting

XP2 native routine RVA `0x14FC90` receives a unit and target coordinates. Calls were found at RVAs `0x667422`, `0x66E256`, and `0x74BE64`. These converge on one reward routine rather than constructing all rewards independently in UI Lua.

Observed steps:

1. Resolve the target plot and its district/improvement, and obtain the rewarding player from the unit owner.
2. Determine the target's primary plunder type, then iterate reward types. Ordinary non-healing base rewards call the district/improvement helpers at RVAs `0x366BE0` / `0x366CC0`; healing takes a separate branch.
3. Those helpers read the base amount, obtain two player progress values, select their maximum, call generic scaling RVA `0x36FC80` with scaling mode `1`, then a game-speed-related conversion through RVA `0x36EFB0`. The two progress getters' exact identities and global scaling field still require complete mapping; do not publish a final tech/civic equation from this partial trace.
4. Apply player percentage adjustments and additional reward calculations. The main path includes target/player-dependent additions through RVA `0x158D90`; healing has additional handling; separate faith-on-plunder paths are visible as well. Percentage divisions use integer arithmetic with truncation, so rounding order matters.
5. Credit the relevant player balance, then construct localized text using the credited integer. The gold path passes `EBX` both into the treasury update and `LOC_PLUNDER_GOLD` / `LOC_KILL_GOLD` formatting. Parallel branches use culture, science, faith and unit-healing strings.
6. Submit formatted world text with the rewarding unit component reference. There is also a separate player-oriented report using `LOC_PLUNDER_*`; it must not be mistaken for an additional yield award.

The gameplay `OnPillage` wrapper at RVA `0x5A8E90` pushes six integers: unit owner, unit ID, improvement, building, district, plot index. This confirms the official Pirates signature and contradicts the old IDE `isPillaged` annotation. It does not push a computed amount or text. Some wrapper calls use indirect dispatch, so absence from a direct-call search does not establish that an event is unused.

## Villages and camps: reconstruction limits

Village reward subtype supplies a live `GoodyHutSubTypes` row and its `ModifierID`; it is not itself an awarded quantity. Installed `GoodyHuts.xml` assigns gold amounts 120/75/40 with `Scale=true`, for example. A native yield-grant path formats the final applied integer into a localized description. Enumerating the database argument alone does not establish its final amount, scaling, or every modifier/script reward.

Camp rewards are also affected by more than a fixed gold constant: installed `Leaders.xml` attaches `BARBARIAN_CAMP_GOLD_SCALING`, a human-only `MODIFIER_PLAYER_ADJUST_GOLD_DISPERSAL`, whose Amount uses `LinearScaleFromDefaultHandicap` with `Extra=-5` and Prince as the reference. Native strings include `m_axGoldDispersalChange`, `m_iHealingFromDispersal`, and `m_iFaithFromDispersal`. These strings plus database evidence identify further state to trace; they do not yet establish a complete camp formula or the precise event timing.

## Lua-only follow-up: base, Rise and Fall, Gathering Storm

Additional module hashes:

- Base GameCore FinalRelease: `1acf899d816bc99dad52b87b3e99a4176fcbcd3c4d638ca9505e40017095487d`.
- XP1 GameCore FinalRelease: `7bee65da2f815f5118c8e1e8b4ddf437e67c1ac3f8f69a3eae94e5230a4188d1`.

These are three installed ruleset implementations, not evidence about every historical game build. Addresses remain research references only; the proposed Lua implementation must use database/API names, never addresses or DLL inspection.

### Camp clearing: Lua already receives the awarded gold

`Events.ImprovementActivated(x, y, unitOwner, unitID, improvementType, improvementOwner, activationType, activationValue)` has **eight** arguments. Vanilla `TutorialUIRoot.lua:2055` also names the eighth argument. The IDE previously omitted it.

Executable chain: registration RVA `0x46B907` -> creator `0x3D6620` -> event binding `0x34D660` -> Add `0x3AA1D0` -> callback registration `0x36E390` -> callback `0x2F1B50` -> dispatch `0x4BDA20` -> serializer `0x15D0C0`. The serializer pushes eight numbers from offsets `0`, `4`, `8` (signed owner word), `0xC`, `0x10`, `0x14`, `0x18`, `0x1C`. Native message adapter RVA `0x148D10` copies the eighth field from native payload offset `0x58` without recalculation.

The normal unit-entry improvement activation routines are base RVA `0x276F90`, XP1 `0x2E6F40`, XP2 `0x375E00`. All three:

1. Read the improvement's `DispersalGold`, add the player's per-improvement dispersal adjustment (native fixed-point value shifted right eight bits), then apply game-speed scaling.
2. Credit that integer to the treasury and format `LOC_BARB_CAMP_DISPERSAL_DESCRIPTION` with it.
3. Submit native message kind `0xD857B21B` with the actor, improvement and owner, subtype `0x8EC30F1A`, and **the same scaled integer** as its final value. Submission RVAs: base `0x277401`, XP1 corresponding block around `0x2E73B1`, XP2 `0x3762F1`.
4. Remove/replace the improvement and later raise the separate unit-entered-camp gameplay event. Thus the improvement type supplied by the event is useful after the live plot has changed.

`0x8EC30F1A` is `DB.MakeHash("GOLD")`. Verified from the native string hash routine (CRC table, initial `0xFFFFFFFF`, no final XOR) and the binary's `GOLD` string; use the Lua hash function rather than the numeric literal in implementation.

**Result:** normal camp-clearing gold needs no formula reconstruction, treasury snapshot, floating-text matching or hook. Use `ImprovementActivated`'s original improvement type, actor, gold subtype and eighth argument. Filter other-player speech by live local visibility/name-visibility rules; an event being delivered is not sufficient permission to announce unseen information.

Limits: the event carries the gold, not every attached bonus. Base/XP1 faith dispersal is separately speed-scaled and announced; XP2 additionally heals through its dispersal-healing state and emits a separate healing description. Neither is carried in this eighth gold field. Clan-mode dispersal emits another activation with subtype/value defaulting to zero (base block `0x4A5D7E`, XP2 `0x61FA2E`); clan raiding is also a separate operation. Do not turn every camp activation or `UnitEnteredBarbarianCamp` into a gold award.

Clan-mode follow-up: base raid execution RVA `0x4E9290` credits the integer returned by RVA `0x4A7050` and formats it with the camp gold localization key. The same helper is used by the clan raid command description (call RVA `0x4E90C5`). It reads the actor's treasury dispersal adjustment for the camp improvement, adds its DispersalGold, and speed-scales the sum. Thus the vanilla raid tooltip has a useful authoritative amount source; no independent fixed raid-gold constant is warranted. This execution path does not emit the normal GOLD ImprovementActivated message. It emits native clan-raid kind `0x35EE54B9` with player/tribe/location after updating raid state. The executable contains native `GameCoreEvent::BarbarianClanRaided` / `BarbarianClanDispersed`, but no corresponding named Lua registration was found. Do not invent `Events.BarbarianClanRaided` as an available API. The subsequent full clan audit establishes a local-player-only post-execution UnitCommandStarted signal, its five arguments, contextual help's unit argument, coastal dispersal and remaining all-player/bonus gaps: see `barbarian-clans-reward-investigation.md`. The normal-camp gold shortcut still does not cover clan rewards.

### Villages: recover the native formatter, not a guessed award formula

Actual village text routines: base RVA `0x2060F0`, XP1 `0x268250`, XP2 `0x2D9980`. This supersedes treating the earlier generic city-yield formatter as the village implementation.

All three follow this pattern:

1. Select the `GoodyHutSubTypes` row. Its `Description` is the localization template and `ModifierID` identifies its modifier definition. Base helper RVA `0x702B40` returns the exact SQL: `SELECT ModifierId from GoodyHutSubTypes where SubTypeGoodyHut = ? ORDER BY ModifierId;`.
2. Read that definition's `Amount`, `UnitType`, `YieldType` arguments. The amount reader uses the engine's fixed-point argument value shifted right eight bits. It does not discover the quantity by comparing player balances.
3. If the yield type is Gold or Faith, apply the game-speed cost multiplier to the amount. The comparisons were matched against the same native yield globals used by the named gold/faith formatter branches. This formatting branch does not consult a `Scale` argument; it explicitly checks the yield type.
4. If `UnitType` is present and amount is positive, format `Locale.Lookup(description, amount, GameInfo.Units[unitType].Name)`; otherwise format `Locale.Lookup(description, amount)` for a positive amount, or the description alone if no positive amount exists. Preserve empty descriptions (e.g. some boosts) instead of inventing reward text.
5. Submit the text. At the end, submit GoodyHutReward native kind `0xC08FC0F9` with the actor and hashes of the selected reward type/subtype strings (base `0x2067CA`-`0x206812`). These are hashes, not an assumed sequential reward index.

**Result:** built-in village reward descriptions can be reconstructed from the single `GoodyHutReward` event and live database definitions, with the same parameters vanilla uses. Lookup the subtype by its hash (or match `DB.MakeHash(row.SubTypeGoodyHut)`), rather than interpreting the hash as a row index. No floating-text pairing is necessary. A modifier tree with unusual arguments or external scripts still needs explicit support; matching vanilla's displayed description is not proof that it describes every additional scripted award.

### Pillage and coastal raids: recovered arithmetic and remaining inputs

Let `trunc(a/b)` mean integer division toward zero. For nonnegative ordinary reward values this equals floor. Native helpers use this rounding order:

```text
p = max(civicProgressPercent, techProgressPercent)
endAmount = trunc(baseAmount * GAME_COST_ESCALATION / 100)
progressAmount = baseAmount + trunc((endAmount - baseAmount) * p / 100)
scaledAmount = trunc(progressAmount * speedCostMultiplier / 100)
```

`baseAmount` comes from the target district/improvement `PlunderAmount`. The global parameter is confirmed by its base initialization at RVA `0x158993` writing field `0x298` from `GAME_COST_ESCALATION` (default 1000). The corresponding XP1/XP2 helper reads global fields `0x310` / `0x37C`. The speed multiplier is read from the current game-speed row's cost multiplier; the base conversion finishes in the integer multiply/divide helper RVA `0x48F680`.

Progress is already quantized before this formula. Base culture RVA `0x1BBFB0` and tech RVA `0x240400` each count researched/completed **enabled tree entries**, compute integer `100 * count / databaseRowCount`, cap above 100 and return 100 for an empty database. The denominator is the complete corresponding database collection, while disabled entries do not contribute to the numerator. Do not replace this with an unrounded fraction or assume `PlayerStats` lifetime counters are identical. `UITree.GetAvailableCivics/Techs`, `HasCivic/HasTech` and the live database collections are the Lua candidates for reproducing the same membership; equivalence on altered/scenario trees still requires verification.

Primary-amount helpers: base RVAs `0x269FD0` / `0x26A0B0`; XP1 `0x2D90C0` / `0x2D91A0`; XP2 `0x366BE0` / `0x366CC0`. Each applies the same progress/scaling path. The main reward routine differs materially:

- **Base**, RVA `0xF8FD0`: if the stored district/improvement pillage bonus `m` is positive, multiply the scaled amount by `m`; otherwise leave it unchanged.
- **Rise and Fall**, RVA `0x1184E0`: if `m > 0`, use `trunc(scaledAmount * (100 + m) / 100)`; otherwise leave it unchanged.
- **Gathering Storm**, RVA `0x14FC90`: uses the percentage rule for the primary reward, then includes additional reward vectors and separate faith/healing paths. Additional entries are filtered by target district/improvement and plunder type, individually passed through scaling when requested, then summed and adjusted. Scaling the summed raw additions instead can differ because each entry truncates separately.

These `m` fields are the player's serialized `m_iModifiedPillageDistrict` and `m_iModifiedPillageImprovement`, not unit damage or plot ownership. Native `EFFECT_ADJUST_UNIT_PILLAGE_DISTRICT_MODIFIER` / `EFFECT_ADJUST_UNIT_PILLAGE_IMPROVEMENT_MODIFIER` names are misleading about scope: installed DynamicModifiers use `COLLECTION_OWNER` for the player modifiers. Read live applicable effects, not a hardcoded Raid policy or leader list.

Healing does not use the ordinary progress/speed amount path. The base healing branch obtains the raw target amount through RVA `0x1024F0` with its scale flag false, applies its bonus rule, then changes unit damage. GS includes additional healing handling. Announcing an actual amount healed also needs to respect the unit's remaining damage, not just the nominal reward.

Lua-access audit:

- Available: actor/target/type identifiers through the official six-argument gameplay `OnPillage`, live `PlunderAmount`/`PlunderType`, game speed, global escalation value, research completion APIs, active runtime modifier definitions/arguments/subjects through `GameEffects`.
- No direct named Lua getter was established for the two accumulated pillage bonus fields, the GS `m_aPillageAdditionals` vector, or the faith-on-plunder accumulators. Recovering them means reproducing effect accumulation and eligibility from `GameEffects`, including player/unit subjects and duplicate instances. Existing district preview code demonstrates access to live argument definitions and subject ownership, but does not validate these particular effects.
- No amount-bearing `ImprovementActivated` emission occurs in the traced ordinary pillage reward routine. That event's camp gold shortcut cannot simply be reused for coastal raids.
- The event's target identifiers remain available after pillaging, but current requirements/subjects can have changed as a result of the action. A post-action modifier scan has not been proven to represent every pre-award condition. No synchronization or snapshot workaround is implemented here.

**Result:** the common arithmetic is recovered and reproducible. A universal exact post-raid announcement is not yet justified: the unresolved work is the live modifier/effect accumulation and action-time eligibility, particularly GS extras and scripted additions, rather than the basic scaling equation. No approximate amount should be announced as the awarded total.

### Verification and implementation direction

Installed Unicorn only under ignored `obj/reverse-tools` and emulated the extracted x64 arithmetic without loading the game. `obj/reward-re/verify-formulas.py` compares a separate implementation against actual instructions: 3,232 progression cases and 56 bonus cases per ruleset, plus 56 base speed-conversion cases; **9,920 assertions pass**. This verifies the arithmetic branches, not complete reward execution, effect accumulation, event delivery or live speech. Disassembly also confirms the eight-field activation serializer and all three normal camp producers. Original module hashes remain unchanged.

Proceed with Lua event/data APIs only. Camp-clearing gold has a direct amount-bearing event; built-in village text has a recoverable formatter. Coastal raid totals require a separate modifier reconstruction/validation stage before implementation can claim exactness. Native hooks and DLL bridges are rejected by the user's compatibility requirement. No runtime code or player-facing behavior changed in this research stage.

## Current user direction: event-to-text matching

User subsequently chose the original event-to-text matching approach and deferred formula reconstruction. This is a design decision, not an implemented matcher. Use actor-bearing village/pillage/camp/local-clan events as attribution candidates and native text as the localized content. Capture event-time source-unit and target positions, buffer both orders of arrival, and match only supported reward messages against an unambiguous action record using position, observed sequence and a bounded lifetime. One action may generate several messages; do not consume its record after the first yield. A live ordering/type/position trace must determine the actual matching rules and lifetime before claiming reliability.

Format a new localized attribution wrapper around the original text rather than parsing translated sentences into amount/yield/reason. Existing Speak defaults to ProcessText, which handles Civ VI markup/icons through the shared text processor. Preserve audience/visibility gates and player-name visibility. No targetID/selection/plot-owner/turn guesses. Ambiguous or unsupported messages should be omitted from automatic attributed speech (or explicitly unattributed if that behavior is chosen). Matching does not create a missing actor event: other-player clan raids remain a known coverage gap.

Village wording check: installed `Base/Assets/Text/en_US/Improvements_Text.xml` contains numeric/icon-only gold/faith messages, but full first-person sentences for recon-unit grants, upgrades, experience and healing (e.g. "Your unit has been healed."). A contextual introduction such as "Your Scout explored a tribal village." can precede unchanged local-player text. Merely prefixing a foreign player name would misattribute the pronoun in those full sentences. Any third-person equivalents must be explicitly localized and selected from the matched reward subtype, not produced by replacing words inside translated text. This wording is proposed design, not implemented or user-approved copy.

User clarification: include the foreign actor's unit name too when identifiable/visible, e.g. "Norway's Scout explored a tribal village." Retain player/unit IDs from the actor event, resolve the live visible unit through existing unit-name/visibility readers, and fall back to player-only context if it cannot be identified. Do not infer the actor from whichever unit currently occupies the floater plot. WorldViewPlotMessages is not universally visible-only: VISIBLE uses IsVisible, REVEALED uses IsRevealed, and other visibility values do not enter either test. A message passing its native filter does not by itself establish that its source unit is visible; preserve audience gating and separately check unit visibility before disclosing its identity.
