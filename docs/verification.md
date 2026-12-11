# Repository verification

Run from PowerShell on Windows. No game deployment or global PATH change is required.

## Online pause dialog and overlay dismissal (2026-12-11)

`scripts/Test-PausePanel.lua` passes 59 focused checks using the real widget manager/helper and mocked native state, including a separate-context missing-helper regression: native pause priority, live button label/toggle, both keyboard slots, immediate key-down execution with no key-up toggle and no custom repeat suppression, live rebinding, modifier order/spacing, unbound gestures, Escape/options input ownership, modal input trapping, cleanup of elevated dismissible and CAI-only transient views, preserved handoff/end-game, no pause/unpause history entries, direct local-request speech, covered-context retention and deferred show, eligibility and shutdown. Full repository verification passes (57 XML files, 392 VFS files, 94 replacements); four modified shared replacements preserve their native code outside accessibility blocks. The final suspension input guard passes the focused suite; native callbacks/input rendering remain game-test boundaries.

Live missing-dialog repair: Lua.log showed nil CAIWidgetHelpers_InputHelp at RefreshPauseBindings before the root was pushed. PausePanel now includes the helper in its own context; the test no longer preloads it. Restart/reload UI contexts before checking the fix.

Pending native checks: request feedback occurs on key-down before release, both in world view (InputActionStarted) and modal raw bindings. Primary/alternate Ctrl+Shift+P and rebound keyboard gestures in the modal (including a translated UI), button toggling without falsely resuming a remote player's request, Escape opening options and returning to the same retained dialog despite native hide/show, preserved handoff/end-game/mandatory progress, and force-close of each Current overlay listed in game-api.md. Confirm map-pin rollback, governor/religion/government/World Congress confirmation cancellation without accepting, diplomacy's native rejection/force-close, kick-vote removal without a vote, and shared options/save/load/confirmation cleanup. Check inherited CAI help/settings ownership does not remain stuck. All pause-related feedback must stay out of history: local request/cancel uses direct speech, and there is no separate game-paused/game-unpaused announcement. Input event delivery and popup animations are unverified until played.

The previous broad per-command read-only/end-turn/T/unit-action refresh audit is retained in game-api.md; that implementation is separate from the current modal stage. New native overlays after initial pause cleanup are not globally intercepted; mouse/controller gesture mirroring is not provided by the keyboard adapter.

## Nuclear combat summaries (2026-12-11)

Fallout/casualty follow-up: launch context retains known blast-tile contamination baselines (including revealed tiles under fog for own strikes) and compares them at detonation without depending on the generic notification. Generic and per-launch baselines align so existing contamination is not accidentally counted as new. Nuclear headings now use `vs`; casualties read `Killed units: ...` with names/repeat counts matching the pillage/reveal lists and deduplication by unit id. Checks cover fog, absent/late notifications, existing fallout, duplicate records, unknown baselines, grouped deaths and empty casualty headings. Live validation must confirm fallout state at detonation and the final speech.

Live dump inspection: three successful AIR nuclear strikes and one ordinary MELEE event captured in `obj/nuclear-payload-investigation/Lua-76e642742f7c.log`. All nuclear events have `WMD_OK`, valid launcher/target, placeholder defenders, zero damage-member count and no damage-member array or blast totals. Each Combat precedes detonation in a separate publish batch, disproving the original collector's assumption. The correction retains launch context and known-city population baselines until detonation. Revealed-city headings no longer require current visibility; `partial results` wording is removed. All damage/unharmed/wall-destruction clauses are omitted. Runtime confirmation remains pending.

Recursive raw logging remains before either combat path. Checks cover raw hash/name annotation, unknown/nested fields, scalar types, escaped newlines, cycles/references, no mutation and disabled-log early exit. MESSAGE logging (default) writes `CombatPayload #N BEGIN/END Events.Combat` blocks to Lua.log.

`scripts/Test-NuclearCombatResults.lua` executes the production collector with the actual extracted UnitPanel formatting functions and native-boundary mocks. It covers city/unit/district/improvement/terrain headings without coordinates; damage, walls, defenses and killed launchers/victims; population, pillage and fallout changes; ordinary-combat regression; visibility/settings; unique-batch correlation, duplicate suppression, overlap, CITY/DISTRICT identity equivalence and local-player reset. Native delivery and ordering are not established by these tests.

Full automated verification passes with vanilla river fixtures (57 XML files, 391 VFS files, 93 replacements, 12 locale directories), including 85 nuclear assertions. The revealed target and population speech corrections pass 90 focused assertions, compilation and repository static verification; the full suite was not repeated for this localized target-visibility correction.

- [ ] Launch Nuclear and Thermonuclear Devices from bombers, nuclear submarines and missile silos. Check city, unit, district, improvement and empty-land/water targets. Headings should use `vs`, identify the actual launcher when its combat component is supplied, and otherwise name its civilization and device. Unrevealed target fallbacks should say `vs Unexplored`, while revealed city, district, improvement and terrain names remain available under fog; foreign units still require current visibility. No coordinates should be part of the heading.
- [ ] Hit multiple units, including your own and another civilization's, custom names/formations/numbered units, plus a city outside the blast center. Population losses and `Killed units: ...` should be reported without damage, unharmed or wall-destruction clauses. Group repeated casualty display names with counts, counting each distinct unit once despite duplicate native signals; omit an empty casualty heading. Defense participants should be named without amounts. A zero-health city must never be announced as captured. Destroyed objects must retain the right identity.
- [ ] Include already-pillaged improvements/districts and existing fallout. Report only newly observed pillaging in `Pillaged districts: ...` and `Pillaged improvements: ...`, grouping repeats like reveal announcements (`Farm`, `2 Farm`) rather than repeating names or reading category totals. Duplicate native events must not inflate counts; omit empty headings. Include multiple types and repeated objects; building events must not introduce spurious district names. Fallout should retain its new-tile count.
- [ ] Strike a revealed city and surroundings under fog. Confirm the final summary still includes the actual new fallout tile count, once, alongside city population and pillage lists. Compare with previously contaminated tiles and retain `NuclearTrace fallout` lines if the count is missing; do not substitute the theoretical blast footprint for measured new contamination.
- [ ] Test a bomber attacked by fighters/anti-air: both a successful detonation despite defense and a prevented strike, including launcher death. Check actual WMD status payloads against native outcome text; do not presume every delivery method can be intercepted.
- [ ] Check visible foreign-only strikes with `AnnounceUnownedCombatResults` on/off, your units/cities caught in a foreign blast with it off, revealed city targets without current line of sight, unseen blast perimeters and invisible units. Revealed cities should be named, and no `partial results` phrase should be added. District damage should still qualify an affected local city for an announcement without speaking its damage. Unrevealed city or invisible-unit identities should not leak.
- [ ] Repeat with quick combat on/off, base/Rise and Fall/Gathering Storm, simultaneous multiplayer actions, overlapping or rapid successive strikes, save/load and local-player changes. Confirm one summary at detonation, no early success message, and no stale/cross-strike effects. Retain `NuclearTrace` and `NuclearTrace city` lines to verify the retained launch context and before/after city state across publish boundaries.
- [ ] Verify that a unit removed for another reason during the same batch and blast footprint is not falsely attributed to the blast. Removal records lack a cause; the current unique-footprint inference must be checked against actual native nuke removals and simultaneous actions.

## Floating reward announcements (2026-12-11)

Cause established from the ordered screen-reader history: "59" is the Historic Moment ID spoken by a stray `Speak(m_CurrentMoment)` before the History panel, not the XP award. That line is removed. The latest flushed trace records clan activation/command and the History panel, but no dispersal XP WorldTextMessage, reward announcement or numeric history-ingress line. The earlier claim that the number was XP was mistaken; the captured case has no XP text for the matcher. The user subsequently requested removal of the clan XP path; ordinary camp XP tests remain. `Test-HistoricMoments.lua` executes the real screen/widgets with moment ID 59, checks normal title/description/score/date/focus, native close/empty history, and rejects numeric ID speech (15 assertions).

- [ ] Repeat this clan destruction/Historic Moment flow: verify the History panel still opens to the moment and the stray "59" is gone. At user direction, clan dispersal XP matching/formatting is removed; no clan XP announcement is expected. Do not assume the tooltip's nominal 10 XP is an observed award.

Follow-up tests pass 168 assertions: clan XP is excluded for both standard and amount-only native templates, coastal signal coalescing excludes XP but retains faith bonuses, and ordinary camp XP/promotion formatting remains. Historic Moments passes 15 assertions; final full repository verification passes after removing the clan XP path. This does not establish live confirmation of the ID-speech fix.

`scripts/Test-PlotRewards.lua` executes the actual UI replacement and gameplay bridge with mocked engine boundaries. It covers reversed event streams, delayed ambiguity, multiple/identical rewards, source/target positions, coalescing, lifetime/turn/player reset, overflow, audience/visibility, missing actors, localized placeholder ordering and six-language text completeness. Live event delivery and gameplay/UI shared-state access are not established by these tests.

Automated result: full repository verification passes (57 XML files, 390 VFS files, 93 replacements). Reward checks now pass 168 assertions, including the real shared name formatters, numbered local/foreign units, custom names, exact improvement/building/district targets, event-time target ownership and fog/unknown/unowned fallbacks. Namespace provider checks pass 99 assertions. No live game checks were performed.

- [ ] Base, Rise and Fall, Gathering Storm: collect villages with gold, faith, relic, unit grant, upgrade, healing, experience, free technology and population where available. Confirm one context-bearing announcement per native floater, in native order, with history coordinates. Rewards without floaters should remain silent.
- [ ] Observe a visible foreign village reward: civilization and identifiable unit are named; native first-person unit text becomes third-person. Unmet civilizations remain unnamed; invisible units use owner-only context. A merely revealed plot must not disclose a foreign actor.
- [ ] Clear an ordinary camp by land; confirm credited gold and optional faith/healing bonuses match native text after removal of the improvement.
- [ ] Clans mode in each supported ruleset: raid successfully, repeat after cooldown, try a blocked raid, disperse by land, and disperse with Coastal Raid. Confirm raid gold and matched faith/healing or replacement-village rewards stay distinct; clan dispersal XP is intentionally excluded. Hiring, bribery, ransom, incitement and city-state conversion must not create attributed reward speech. **Other-player clan raids remain unsupported when no actor signal arrives; silence is expected.**
- [ ] Pillage improvements and districts, and Coastal Raid both: confirm source-unit and target-plot floaters match, including multiple yields/bonus healing. Check policies, difficulty/game speed and supported scripted/mod rewards against actual native messages; unsupported descriptions should be withheld rather than guessed.
- [ ] With two units of a type, confirm announcements use the same numbered civilization/unit name as the Unit Panel and scanner (for example, "English Horseman 2 pillaged French Mine. +180 Gold"). Include named veterans and formations, foreign actors, unowned targets, buildings pillaged before their district, ownership changes during the delay, and a coastal target hidden while the ship remains visible. Missing/hidden targets retain generic pillage context.
- [ ] Check rapid actions at the same/adjacent plots, simultaneous multiplayer actions, fog changes, a unit moving/dying/upgrading before speech, Hotseat changes, turn transitions, save/load and UI reload. Confirm the one-second delay is acceptable, no stale attribution/replay occurs, and no combat damage or unrelated routine yield text is announced. Matching remains a heuristic because WorldTextMessage has no actor/correlation ID.

## Popup return focus (2026-12-10)

Full repository verification passed with 120,181 assertions. Focused checks include Play by Cloud completion and failure, join-code acceptance and rejection, and terminal join recovery, alongside the earlier popup handoffs. The previous scenario wait-widget implementation fails the shutdown check.

The user reported testing Trade Route Chooser, Espionage, wonder and district placement, Governors, Government, the pause menu, Pantheon, World Congress, Staging Room, and Scenario Setup. The report identifies screens and leaves individual branches unspecified.

- [ ] Found a religion or add beliefs in Religion and listen for an obsolete screen announcement during the result. Pantheon confirmation has its own path.
- [ ] Confirm an action in Diplomacy or a deal screen. Check that focus reaches the surviving view. Include Declare War if available.
- [ ] Confirm Load Game and Quick Load. Check the handoff to loading, and Cancel back to the owner.
- [ ] Check frontend confirmations for Advanced Setup and Host Game warnings, Lobby join-code entry, and multiplayer kick/vote prompts.
- [ ] Smoke-test the End Game exit confirmation, the Play by Cloud end-turn prompt, and frontend exit or launch-error popups when available.
- [ ] In Play by Cloud, check join-code acceptance and rejection, and a failed join that triggers recovery. On a disposable test match, check Quit Game and End Game from Staging Room and the in-game pause menu. Confirm that progress goes straight to the surviving screen or result dialog, and that Escape stays within progress while the request is pending.
- [ ] Close a screen while its dialog is active in Map Pin List, World Builder Map Editor, Chat, Options, or the Mods group editor. Check that the closing owner is skipped and ordinary Cancel still returns to it.
- [ ] Cover any branches outside the reported tests that apply to the player's setup, including the other trade implementation, same-city counterspy versus spy travel, governor replacement versus appointment, district purchase, and joining versus leaving Staging Room.

## Message-buffer current-plot wording (2026-12-07)

GetEntryLocationText now supplies the complete location phrase: localized "here" for matching live cursor coordinates, otherwise localized "at" plus direction/distance. Speech and Notification Center history templates consume the same phrase in all six UI languages.

Full Verify-Repository.ps1 passes; final XML/localization static checks pass (57 XML, 389 VFS, 93 replacements, 12 locale directories). A focused temporary harness loading the real MessageBuffer and six XML translations passes 32 assertions for current/other plots, speech, history composition and entries without locations. git diff --check passes.

Pending in game: read a located message from its plot using buffer speech and Notification Center history; confirm "here" alone, then move the cursor away and confirm the normal direction prefix.

## Consistent 18 dB cinematic effects ducking (2026-12-07)

All 13 WEM music/effects streams and both embedded movie soundtracks now duck 18 dB under descriptions. Fade timing and description levels are retained. All 20 speech WEM/bank assets remain byte-identical, including the base intro's two background-vocal fixes. A shared EFFECTS_DUCK_DB constant drives all three builders.

Verified all gain floors/unchanged phrase masks, four cached/full M&E entries against their stream bytes and decoded PCM, unchanged bank metadata and installed output hashes. Both remixed Bink movies retain all 450 original compressed video packets/timestamps and original audio format; their decoded audio matches the prepared mix above 0.98 correlation. Python compilation and static repository checks pass (57 XML, 389 VFS, 93 replacements, 12 locales). Before the beta commit/push, the full repository behavior suite was rerun successfully: 120,117 assertions.

Staging: Downloads/CivVI-cinematic-duck18/remaining and /gs; movie build/verification reports: obj/cinematic-audio-investigation/consistent18/movies. Pending: restart and listen for the new effects balance across the existing cinematic checklist. Narration/description volume and language selection behavior are unchanged.

## Base intro additional background voices (2026-12-07)

User reports another vocal section around 2:05. Added description-triggered 18 dB original-vocal ducking from 123-149 s, retaining the first 68-94 s region, description volume and effects mix. Full-frame comparison confirms only the added source-vocal attenuation changes, with max normalized error 1.3e-7 and exact unchanged-region samples. Original format/frame count, cached/full decoded opening and installed speech hashes pass; other 40 cinematic files are unchanged. Python compiles and static repository checks pass (389 VFS). No Lua changed.

Pending: restart and listen around 2:05 for description clarity. Latest staged output is Downloads/CivVI-base-intro-vocal-duck-2.

## Base intro battle-vocal masking correction (2026-12-07)

User reports screaming in 936544401 around 1:10. Rebuilt the vocal stem to dip 18 dB while description speaks in the 68-94 s battle section, with 200 ms boundary fades. Earlier character dialogue and description volume are unchanged; effects retain the previous balance. Full-frame PCM comparison confirms only the original vocal contribution changes, with maximum normalized error 1.3e-7 and exact samples outside active ducking. The loud measured original burst at 85-87 s is covered.

Verified original format/target length, matching decoded cached opening, installed speech hashes and unchanged other 40 cinematic assets. Initial installation encountered a running-game lock; completed after the user closed Civ VI. Python compile and static repository checks pass (389 VFS). No Lua changed. Output/report: Downloads/CivVI-base-intro-vocal-duck. Pending: restart and confirm battle vocals no longer drown the description.

## Base intro effects/description balance correction (2026-12-07)

User reports loud effects drowning the base intro description. Center-only narration matching missed speech spread across the original surround channels. Full narration measures -27.45 LUFS versus center -30.20; the rebuilt description residual measures -27.44 LUFS, 2.75 dB louder than the first batch. Base intro effects now duck 18 dB instead of 9 dB. Phrase/ramp timing is unchanged, with the same 38 intervals.

Rebuilt and installed only the base intro's two WEMs/two banks. Native format/target length, cached/full decoded opening equality, unchanged bank metadata and installed hashes pass. All 38 other cinematic assets are byte-identical to their pre-fix versions. Python builder compiles; static repository checks pass (389 VFS files). No Lua changed; the prior full behavior suite is not rerun. New staged report: Downloads/CivVI-base-intro-rebalanced. Reproduce using Build-CinematicAudio.py --base-intro-only; default full builds retain this base-only calibration.

Pending: restart and listen to the base intro's loud passages for description clarity and acceptable effects level. Other cinematic checks below remain open.

## Complete English cinematic audio batch (2026-12-07)

Installed the remaining 12 voice/M&E pairs (24 WEMs, 12 banks) with per-track narration loudness matching and the user's preferred short -9 dB ducking. Existing Gathering Storm assets are unchanged. Rebuilt streamed, prefetched and complete embedded media, preserving native format/routing and padding tails where necessary without stretching source audio. Eight embedded/prefetched entries match their stream bytes and decoded PCM; all 24 WEMs decode at their original rate/channel count and target frames; all 12 banks parse with wwiser. Only complete-source memory-size fields may change in bank hierarchy, and unrelated metadata is preserved. Original game assets are untouched.

Black Death and War Machine have new English-only BK2 filenames containing their complete ducked/described soundtracks. Both retain all 450 original compressed video packets/timestamps, duration, one audio track and original Bink DCT audio codec. Decoded soundtrack correlation with the prepared mix exceeds 0.995. Native end-game View selects these filenames by spoken language and preserves original styles, callbacks, replay and skip paths. Non-English/unknown language and unrelated/function-valued movie selection retain the native path.

Full Verify-Repository.ps1 passes: 120,117 assertions, 57 XML files, 389 VFS files, 93 replacements, 12 locales. The new 29-assertion movie test executes the production View wrapper, including live language changes, fallback, immutability and native return/callback preservation. EndGameMenu_CAI.lua compiles. Python builders compile and execute successfully. This does not establish in-game playback acceptance.

Rebuild tools: Build-CinematicAudio.py stages remaining WEM/bank pairs; Build-CinematicMovies.py prepares the two embedded mixes and verifies RAD mixer outputs. Build-Exp2DescribedIntro.py retains the accepted GS mix. The installed RAD UI mixer works; its CLI dispatch did not, so movie rebuilding includes a manual Mix in sound step. Reports: Downloads/CivVI-remaining-cinematic-audio and ignored obj/cinematic-audio-investigation/bink/movie-build-report.json.

### Pending game playback checklist

For every new movie, check the first description, synchronization, readable volume, preferred ducking and clean skip/replay. The earlier Gathering Storm acceptance applies to its unchanged files; a regression check after loading all banks is useful.

- [ ] Base opening cinematic.
- [ ] Rise and Fall opening cinematic.
- [ ] Tutorial opening and closing cinematics.
- [ ] Culture, Domination, Religion, Science and Time victory movies.
- [ ] Standard defeat movie.
- [ ] Diplomatic victory movie.
- [ ] Climate defeat movie.
- [ ] Black Death: described English movie loads, stays synchronized, skips and replays correctly.
- [ ] War Machine: described English movie loads, stays synchronized, skips and replays correctly.
- [ ] With non-English spoken audio, these two Bink movies use their original filenames/soundtracks.
- [ ] Gathering Storm retains the previously accepted behavior.

Descriptions are English only. Shared M&E WEM fades affect other spoken languages too; Bink fallback leaves those two original movies intact. These checks are separate from the completed historical refactor checklist.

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

## Gathering Storm ducking restored (2026-12-07)

User requested restoration of the original 29-phrase ducking. Description stays at -5.95 dB. All four mod files match previous recorded hashes, and the restored builder reproduces its saved gain envelope exactly. The slower 16-passage revision below is superseded. No new subjective improvement is claimed.

## Gathering Storm steadier ducking revision (2026-12-07)

User reports excessive fluctuations in the first ducked mix. Rebuilt M&E with pauses up to 2.5 seconds joined into 16 passages, constant -9 dB through each passage, a 750 ms hold, 1.25 s release and 200 ms preroll. Cosine fades in dB ease the endpoints. Speech WEM/bank are byte-identical to the prior volume-matched mix. Original M&E dynamics remain; only the added ducking is smoothed.

Verified constant attenuation across all internal passage gaps, full level in a long gap, smooth ramps, all-frame six-channel gain multiplication within 1.2e-7 quantization error, exact frame counts, matching decoded cached/full openings, unchanged bank metadata and installed output hashes. Static checks pass (57 XML, 351 VFS, 93 replacements, 12 locales). No Lua changed. Staged output: Downloads/CivVI-Exp2-described-intro-steady-ducking. Prior mix preserved separately.

Pending game listen: confirm volume no longer rises and falls between nearby description phrases, and fades recover naturally in longer gaps. Native source dynamics can still be audible.

## Gathering Storm volume matching and effects ducking (2026-12-07)

Description gain is reduced by 5.95 dB to match original narration center-channel gated loudness (-24.98 LUFS). The description residual in the pre-encoded mix independently measures -24.98 LUFS. Music/effects are reduced by 9 dB during 29 description phrases, using a smooth 100 ms preroll ramp, 160 ms hold and 400 ms release. All six channels follow the same gain. Original narration gain is unchanged.

Added the music/effects WEM and matching bank to the mod's Audio root; refreshed the English speech pair. All four files are registered under Files/frontend UpdateAudio. Static checks pass with 351 VFS files, 57 XML files, 93 replacements and 12 locales. No Lua changed. Both WEM/bank pairs retain exact original headers/lengths/frame counts; decoded caches match the first 96,000 stream frames exactly; all non-DATA bank bytes are unchanged; wwiser parses both. Full-frame pre-encoding M&E verification matches the intended envelope within 1.2e-7 normalized quantization error, including full level in speech gaps and smooth transitions. Wrong-bank selection is rejected before output, and staged/mod hashes match.

Rebuild using scripts/Build-Exp2DescribedIntro.py; the mix report records levels and phrase times. Prior accepted audio remains in Downloads/CivVI-Exp2-described-intro-test/patched; new staged files/report are in Downloads/CivVI-Exp2-described-intro-ducked.

Pending game check: restart Civ VI, hear comparable description/narration volume, smooth music/effects reduction under descriptions and recovery in gaps, and no seam at two seconds. The user's acceptance of the first mix predates these balance changes.

## Gathering Storm cinematic audio experiment (2026-12-07)

The formerly missing `225557858.wem` is now supplied as original English vocals mixed with the description-only recording, together with a matching `XP2_Cinematic_Intro_Speech.bnk`. Both are registered in the VFS file list and the existing frontend Expansion2 UpdateAudio action. The verifier now fails for every missing registered file; the old packaging exception is removed.

Static repository verification passes: 57 XML files, 349 VFS files, 93 replacements, 12 locale directories. No Lua changed, so Lua behavior tests were not rerun. Wwise v2015.1.9 encoded the replacement as original-format 48 kHz six-channel ADPCM, exactly 8,096,000 frames. Original and replacement WEM headers and file lengths match exactly. wwiser parses the patched bank; all bank bytes outside DATA remain identical. The cached 324,064-byte prefix exactly matches the replacement WEM and decodes to the same first 96,000 frames. Patch-script negative checks reject unchanged audio and an incompatible header before writing outputs. Mod asset hashes match the verified output report.

Pending game checks: completely restart Civ VI with CAI enabled and opening cinematics enabled. Check the Gathering Storm description begins immediately, remains audible across the two-second cache/stream transition, stays synchronized through the movie, preserves original narration/music/effects, and stops cleanly on skip. These are new checks, separate from the completed refactor checklist. No in-game success is claimed.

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
