# Development log

## 2027-01-01

### Spanish cinematic descriptions

Merged PR #20 into beta after resolving the changelog and devlog conflicts. Full local Windows verification passed, including 35 movie selection assertions and the vanilla river fixture. No new in-game tests were run during the merge.

### Popup button verification

Merged the popup button fix from PR #21 and kept all tests added on beta. Full Windows repository verification passed, including all six popup button checks and the vanilla river fixture. In-game behavior remains unconfirmed.

## 2026-12-31

### Multiplayer turn announcements

Limited automatic network waiting speech to the first local end turn each round. Added default-on [Action Panel announcements](turns.md) for other humans ending and resuming, with an independent Events checkbox in all 13 locales.

Full repository verification passed, including the new mocked turn speech test. All 15 deployed files matched. The deployment script could not locate the executable. Live multiplayer callback timing and speech still need player confirmation.

### Moving Detailed Map Tacks

Added Shift+M to preview a move or swap using normal tack speech. Enter commits the preview and Escape returns to the source. The temporary plan leaves saved pins alone and bookmarks follow committed moves. See [map pins](map-pins.md).

Full repository verification passed, including 28 Detailed Map Tacks checks. A separate run with DMT's local UpdatePinYields loop and simulated yield and placement functions passed the same checks. All 21 changed source files matched the deployed copies. The deployment script did not locate the game executable. Live adjacency speech, swaps and multiplayer visibility still need in-game confirmation.

Enter now reads both tiles at confirmation, so edits after a preview carry through and the destination determines whether to move or swap. Repaired characters lost to ASCII conversion in ten translations and checked all 13 deployed locales. Full verification passed with 29 tack checks, including changes to either tack and destinations becoming occupied or empty.

Shift+M now announces only "Move map tac mode". Cursor previews omit the "Map tacks" header while ordinary map speech keeps it. Full verification passed with 31 tack checks. All 15 changed mod files matched deployment, including titles in 13 languages. In-game speech confirmation is pending.

## 2026-12-30

### Disabled widget input

The shared dispatcher now allows navigation and inspection by default. Disabled widgets suppress activation events, direct action bindings and value changes. Removed the submenu-specific navigation exceptions. The new disabled widget suite passed 28 assertions. The research tree tests confirmed that revealed disabled items allow Civilopedia lookup and block selection and queuing. Full repository verification passed. All 15 changed source files matched their deployed copies. In-game confirmation is pending.

### Diplomacy submenu navigation

Disabled submenus now pass Up, Down, Home, End, Page Up and Page Down to the parent list. Enter and Right still respect native availability. The widget test reproduced the stuck Up key before the fix and passed afterward. Full repository verification passed. Verified the deployed script matches the source. In-game confirmation on Casus Belli is pending.

## 2026-12-29

### River bends on B

Reproduced the Nile and Barada announcement on a mocked map. Replaced the initial local flow fallback with a shared cursor direction when both routes are verified. The Nile fixture now says "SW, upstream and downstream both southeast" in both ordering modes. Barada retains its southeast continuation. Added the phrase in all 13 locales.

Full repository verification passed, including 117,076 river assertions with the vanilla fixture and a hidden exit check. The change awaits in-game confirmation.

### Spanish cinematic description script

A player using Spanish voices heard the cinematic volume dip without any description. The mod replaces only the English voice tracks, while its ducked music and effects tracks apply to every language. Drafted a [Spanish script](cinematic-descriptions-es.md) of 128 timed lines for all 15 cinematics from the shipped English description.

A script checked every line against the speech measured in the Spanish tracks: no overlaps. The timing has not been checked against the video. No audio, Lua or manifest changed.

Listening to the base intro showed that some shortened lines were unclear, so 17 lines were reworded. Generated all 15 movies with the voice the user chose and mixed them with the original Spanish voice, music and effects tracks, ducked 18 dB under each phrase. Local Whisper transcripts match the script apart from spelling variants and text it adds in silence. The user listened to the mixes and approved them.

### Spanish cinematic audio in the mod

Added the approved descriptions to all 15 cinematics for Spanish voices. The 13 Wwise movies have a described voice track and their own copy of the music and effects, ducked with the Spanish timing, both in the `Spanish(Spain)` folder. The shared MusicSFX banks lost their duplicate cinematic events so that the spoken language's bank decides which music plays; see [cinematics](cinematics.md#spanish-descriptions). The two Bink movies have `_es_ES` copies, and the end-game wrapper selects them by spoken language. New builders encode IMA ADPCM and Bink audio themselves, without Wwise or RAD Video Tools.

Converted the Spanish set for the Mac with the new `scripts/Convert-MacCinematicAudio.py` and removed the same events from the Mac shared banks; see [macOS](macos.md#cinematic-audio). Applied to the 14 existing Windows banks, before the event removal, the conversion reproduced the Mac game's own bank structure byte for byte. Decoded Mac audio is 26 to 49 dB above the conversion noise. No one has heard it on a Mac.

Checks: the 13 decoded pairs correlate with the approved mixes at 0.995 or better, and the movies at 0.995 and 0.997. Encoding noise is 35 dB or more below the signal for Wwise media. Cached openings match their streams. Every event removed from a shared bank is present and identical in the described English bank and in all the game's language banks. Compressed video is unchanged. The full `Verify-Repository.ps1` passed after merging `beta`, including the vanilla river fixture and 35 movie-selection assertions. The user then heard the Spanish descriptions in the Windows game and reported that they sound very good, without naming the cinematics. English voices, tried afterwards with the changed shared banks, sound perfect too. Other spoken languages and the Mac have not been heard yet.

### Show handler of the historic moments screen

The macOS log showed an error from the last line of `HistoricMoments_CAI.lua` at every game load. It registered `OnShow`, which neither this file nor vanilla `HistoricMoments.lua` in either expansion defines. The line is gone. The panel opens through the `DisplayTimeline` wrapper and never depended on it. The change has not been tried in the game yet.

### Popup buttons clicked with the mouse

The World Congress introduction stayed in front of the map after its Begin Voting button was clicked, and keys went to a window that no longer existed. Vanilla registers its own `OnClose` on the button while the include runs, so a click closed the window without the wrapper that removes the mod's dialog. `WorldCongressIntro_CAI.lua`, `EventPopup_CAI.lua` and `ExpansionIntro_CAI.lua` now register the wrapped function again, as `EraReviewPopup_CAI.lua` does.

`Test-PopupButtons.lua` failed before the fix and passes after it. The macOS log showed the fault for the World Congress introduction; the other two were found by reading the code. The change has not been tried in the game yet.

### Levied unit announcements

Shared the native unit flag timer with selection, Ctrl+U, maintenance rows and both Better Report Screen Units views. Detailed speech includes the original owner when available. Compact flags retain promotion levels. The shared Levied column appears last in Ctrl+U and every BRS unit filter. It sorts by remaining turns with permanent units last. Table names stay plain and list labels retain the countdown.

Full repository verification passed including the vanilla river fixture and 76 unit browser assertions. The tests simulate the native timer. In-game speech remains unverified.

## 2026-12-28

### Keys in the espionage chooser

The macOS log showed "function expected instead of nil" from `EspionageChooser_CAI.lua` at every key that the UI manager left unhandled. The file wrapped `OnInputHandler`, but vanilla `EspionageChooser.lua` and its expansion versions define no such global: they register the handler of their local slide animator. The wrapper now returns false when there is nothing to call, so the key goes on to the game. The other screens that wrap `OnInputHandler` have one in vanilla.

`Test-EspionageInput.lua` failed before the fix and passes after it. The change has not been tried in the game yet.

### Patch 2.0.2 verification

Merged PRs #15 through #18 and kept both new Lua tests in the repository check list. Full repository verification including the vanilla river fixture and the Windows installer tests passed locally. No in-game tests were run for this release.

### False city captures in combat results

Combat results said a city was captured whenever its health was at zero. A capital under barbarian attack was announced as captured four times in one turn and never fell. Payloads recorded in the running game showed which fields tell a capture apart; see [combat](combat.md#city-capture-in-results). `DidCombatTakeCity` now requires an attacker that advances and excludes barbarians against a capital. `Test-NuclearCombatResults.lua` covers ranged, melee and barbarian attacks. Hearing the corrected results and a real capture in game is still pending.

### Detailed Map Tacks yields

The macOS log showed `dmt_mappinsubjectmanager.lua` failing at every game load with the mod active. Since the shared CAI namespace was introduced it used the `CAI` global of `caiUtils`, which does not exist in the context of DMT's yield calculator. The error stopped the calculator at its include. The file now goes through `ExposedMembers.CAI`. `Test-DetailedMapTacks.lua` loads it without a `CAI` global. A game load without the error, and yields heard on a map tack, are still pending.

### Reveal timer between turns

With announcements outside our turn switched off, which is the default, the reveal timer never stopped once something was revealed or hidden during the other players' turns. It logged the same two lines in every frame until our turn, 11,000 lines in two minutes in one macOS log. It now stops after a deferred batch, which is still kept for the start of the turn, and the next event starts it anew.

`Test-RevealTimer.lua` covers this. The change has not been tried in the game yet.

## 2026-12-27

### Strategic resources from tribal villages

A Gathering Storm game on the Mac logged a village granting 20 Horses with a match count of zero, so nothing was announced. `LOC_GOODYHUT_MILITARY_RESOURCES_DESCRIPTION` takes three arguments and `MatchDescription` supplied two, for which the engine returns an empty string. The matcher now supplies a third. The text is marked neutral, so other civilizations' resource villages are announced too, under the existing visibility rules.

Queries in the running game showed the empty string with two arguments and the full sentence with three. The other village and experience templates checked were unchanged by the extra argument. The new reward test failed before the fix and passed after it. In-game confirmation of the announcement is pending.

## 2026-12-18

### Rise and Fall emergencies and shared expansion screens

The supplied 2.0.0 log showed the Rise and Fall tracker opening without a corresponding accessible dialog and a World Rankings shutdown error. Captured the native emergency lookup in Rise and Fall and kept Gathering Storm's delayed display path. Restored the base rankings script for Rise and Fall.

Compared expansion UI registrations, function references and shared popup controls against the installed Firaxis scripts. Both expansions now load their off-turn tutorial listener extension. Diplomatic favor inventory requires the native Gathering Storm click handler. The ten shared addition screens with CAI wrappers had no other missing function hook like the emergency popup. The two Gathering Storm victory labels on that popup already have control guards.

The full repository checks passed. The new emergency fixture exercised keyboard responses, failed lookup and cleanup with mocked game callbacks. Rankings passed 169 assertions including Rise and Fall selection and native shutdown. In-game confirmation is pending.

## 2026-12-17

### Windows installer for 2.0.0

Enabled mod major version 2 at release lookup and again before download. The installer now matches the versioned Windows ZIP by full name. Release tests check that the installer accepts the packaged mod version and recognizes its archive name.

The Windows publish and installer tests passed. A live GitHub lookup accepted v2.0.0 and selected the Windows ZIP with macOS listed first. No game installation was performed.

### Installer Patreon button

Changed the button label and accessible name to Visit Patreon, widened the button and updated the browser target and fallback message. The Release build passed with no warnings or errors. Browser launch and screen-reader output were not tested.

## 2026-12-16

### Mac detection on Windows

Key help on Windows said Option and Command, because `IsMacBuild()` tested `UI.GetAspyrAppVersion`, which the Windows build exposes too. It now tests the dylib-only `CAI.IsCommandDown`. The full copies of `MainMenu.lua`, `Options.lua`, `PopupDialog.lua` and `My2K.lua` had the same test, which also hid crossplay and borderless window mode on Windows; they now call `IsMacBuild()`, and Main Menu adds crossplay in `Initialize()` because `caiUtils` loads at the end of the file.

Full repository verification passed with Lua 5.4.8. `Test-CAINamespace.lua` now covers detection with and without the dylib API and fails against the old check. Windows and Mac in-game confirmation is pending.

## 2026-12-15

### Camp and village sightings

Reveal announcements now remember visible camps and villages immediately. New camps on explored tiles are announced on first sight. Loading a save restores explored terrain but seeds improvement memory only from visible tiles. A camp hidden at load can announce again on return.

Full repository verification passed. Map improvement tests covered fog at load, both visibility callback orders, loss of sight before speech, repeat visits and removal before speech. In-game confirmation is pending.

### Turn-end reveal announcements

Ending a turn during the half-second delay now delivers pending discoveries using the while-moving setting. The new regression test reproduced the dropped announcement before the fix and passed afterward with movement speech enabled and disabled. It also checked for replay at turn start. Full repository verification passed. In-game confirmation is pending.

### Stale reveal announcements

Visible village and camp removals now clear the viewing player's remembered entry immediately. Previously, clearing one without a plot visibility change could trigger a delayed “Gone” announcement on a later visit. Removals under fog still announce once when the tile becomes visible again.

Full repository verification passed, including visible and unseen removal tests for both improvements in `Test-MapImprovements.lua`. In-game confirmation is pending.

### macOS support

Added support for the Aspyr macOS build. A native library under `mac/` replaces the Windows DLL for speech, sounds, settings, typed text, the clipboard and SQLite, and Steam loads it through a launch option. Speech uses VoiceOver when the new Mac-only setting is on, then any installed speech plugin, then the system voice. Option works as Alt, Ctrl+arrow commands use Command, and edit boxes use the Mac editing keys. A Mac-only Civilopedia page lists these differences in every language. The described cinematic audio ships in the Mac game's format. Releases include a macOS zip with signed, notarized binaries that are committed in `mac/bin`. `docs/macos.md` has the details.

The main menu and intro screen now run the UI manager's per-frame update, which a nil `mgr` reference had prevented on both platforms.

Full repository verification passed. The Mac page's Windows removal and the Mac edit-box keys passed one-off Lua checks. The package script built a working zip, and install and uninstall worked against a test home folder. The native code has been in daily play on the Mac for months. An in-game check of this branch's build is pending.
### City center movement costs

Move To previews now use the connecting road for a city center without a route row. The new test reproduced a 2-point charge for a simulated 0.5-point city entry before the fix. Full repository verification passed with ten movement cases covering both directions, mixed roads, bridges, pillaging and unconnected tiles. Live city route data and spoken costs still need player confirmation.

### Main menu language warning

Added a dismissible warning when the English locale has at least two changed menu labels. The instructions use live option names. Confirming the checkbox saves the preference in the mod configuration.

Full repository verification passed, including 230 UI layering assertions. The tests simulate replacement text and saved preferences. In-game speech and persistence still need player confirmation.

### Manual installation instructions

Checked the README against the release workflow and separated the Steam and Epic runtime instructions from the shared user-folder steps. The unofficial languages section now explains registration for all supported languages, lists Czech with its translation link and omits uninstall instructions.

### Czech registration in the user folder

The player confirmed that startup SQL in the Documents game folder exposes Čeština after the modinfo load-order attempt failed. Restored the earlier installer UI and removed the game database replacement. The release ZIP now puts `Mods` and `Text` side by side. Both installer modes use those paths and track the SQL they add for removal.

Full repository verification, local Windows installer publishing and Steam and Epic temporary-folder tests against a locally built ZIP passed. SQLite loaded the packaged SQL twice against the installed game schema and data without duplicates. The player tested the user-folder method manually. The new installer has not been tested in game.

### Player color descriptions

Advanced Setup and multiplayer staging now name the emblem and background for each numbered color choice in all 13 languages. Both screens share the option builder. Full repository verification passed, including staging tests for color order, approximate shade matching, missing alternates and selection values. In-game speech confirmation is pending.

### National parks and barbarian outposts

The scanner groups revealed national park tiles into named zones under Improvements. First-reveal speech includes barbarian outposts regardless of ownership and still reports cleared camps on revisit. Full repository verification passed, including the new map improvement tests. In-game confirmation is pending.

### Front-end exit confirmation

Options, Mods, Tutorial, Scenarios, Load Game and Save Game now keep their panels and native state while covered. Actual exits still release the panels. File menus delay initial focus if results arrive under the dialog. Full repository verification passed, including 222 UI layering assertions. In-game confirmation is pending.

The main menu now stops current speech before opening the exit confirmation, matching the in-game top options menu. Full repository verification passed, including 182 UI layering assertions. In-game confirmation is pending.

### Civilopedia history focus

Alt+Left and Alt+Right now restore the last focused article item for each history entry. Added regression tests for nested rows, leaving the body for sections and separate visits to the same page. Full repository verification passed, including 179 UI layering assertions. In-game confirmation is pending.

### Tutorial Setup focus

Both leader choices now shut down the frontend manager when Tutorial Setup hides for launch. Added UI layering tests for both leaders, duplicate starts, failed launches and focus speech. Full repository verification passed, including 175 UI layering assertions. In-game confirmation is pending.

### Tutorial quick save and quick load

Blocked both CAI and native quick actions during the on-rails tutorial using Civ6Common's IsTutorialRunning(). The shortcuts announce the existing localized failure messages. Added regression tests for tutorial restrictions, normal dispatch and native permission failures. Full repository verification passed. In-game confirmation is pending.

### Czech registration in the installer

Added an optional Czech replacement file and the README to the release ZIP. Documented both manual replacement and the installer shortcut (Alt+R). Verified the optional file in a local test ZIP matched the working game file byte for byte. SQLite loaded all 13 languages with no foreign key errors. Repository static checks passed.

Merged PR #12 into beta. The game logged a missing Languages table for UpdateDatabase. UpdateText loaded the SQL but Czech was still absent. The player confirmed that editing the startup SQL made Czech appear. Moved registration into the installer behind Register unofficial languages (Alt+R). Uninstall removes the marked block independently of the settings choice.

Repository verification and the Windows release build passed. Installer tests covered backup, repeat registration, conflicts, encoding and preservation of later edits. Removing the test registration from a copy of the installed file reproduced the original backup byte for byte. The installer UI and full uninstall have not been tested interactively.

## 2026-12-14

### Localization review and Czech (`cs_CZ`) translation

Audited and corrected the six new localizations on this branch (`de_DE`, `it_IT`, `ja_JP`, `ko_KR`, `ru_RU`, and `zh_Hant_HK`) against the official Civ VI `Assets` and `DLC` translations. Fixed official terminology mismatches (such as `it_IT` `LOC_CAI_KEY_SLASH` literal `/`, `Ricerca sulla mappa`, `Luogo Santo`, and `clan di barbari`; `de_DE` World Rankings/Lobby terms, `Boni`, and `Tab-Steuerelement`; `ko_KR` `바로 시작`, `만족도`, `접근 수준`, and `카테고리`/`초점` unification; `zh_Hant_HK` `導彈發射井`, `歷史任務`, `城市詳情`, `幸福感`, `高興`, `營地`, and `選定` unification), a Russian `1?` plural bug where 21+ turns hardcoded `1`, Japanese placeholder spacing/punctuation and polite register consistency, and localized Civilopedia search examples in `ja_JP`, `ko_KR`, and `ru_RU`.

Localized CAI into Czech (`cs_CZ`) across all ten files in `src/Text/cs_CZ/` using the community Czech translation (`cz/`) as terminology reference, registered `cs_CZ` in `src/CivViAccess.modinfo`, and added `src/data/languages.sql` (registered under `FrontEndActions` `UpdateDatabase`) modeled on Polish (`pl_PL`) with English (`en_US`) fallback and default audio and Czech 3-form plural rules (`PluralRule = 9`). A clean-context fresh-eyes review of `cs_CZ` aligned scenario and relic names (`Rudá smrt`, `Piráti`, `Morová epidemie`, `Virgule`) and cross-file UI/key labels (`Lišta obrazovek`, `Akce blokující tah`, `Numpad`).

Verification: `python .claude/skills/localize-language/scripts/verify_language.py` passed for `cs_CZ`, `de_DE`, `it_IT`, `ja_JP`, `ko_KR`, `ru_RU`, and `zh_Hant_HK`. `scripts/Verify-Repository.ps1 -StaticOnly` passed (107 XML files, 457 VFS files, 94 replacements, 13 locale directories; local test Lua binary was absent in this worktree). Verified `src/data/languages.sql` plus both Czech SQL files against `LocalizationDatabase_Schema.sql`, `LocalizationDatabase_Data.sql`, and `LocalizationDatabase_PostProcessing.sql` in SQLite with `PRAGMA foreign_keys = ON` cleanly (all 116 `cs_CZ` rows inserted). In-game speech and UI checks in Civ VI remain untested.

### Remaining language localizations

Merged `beta` into `localization/remaining-languages` (`55e25a1`) and synced the delta in `cai_text_ui.xml` (52 added, 1 removed, 5 changed) and `TutorialText_CAI.xml` (7 added). Updated `de_DE` and `it_IT` for the added and revised entries. Completed `ja_JP` (`cai_text_ui.xml` plus recent tutorial additions), `ko_KR`, `ru_RU`, and `zh_Hant_HK` across all ten localization files per language and registered `ja_JP`, `ko_KR`, `ru_RU`, and `zh_Hant_HK` across the file list, front-end update text, and in-game update text sections of `src/CivViAccess.modinfo`.

Clean-context fresh-eyes reviews covered all ten files for `it_IT`, `ja_JP`, `ko_KR`, `ru_RU`, and `zh_Hant_HK`, fixing Civ VI official terminology mismatches, cross-file key-name and UI label discrepancies, Korean and Russian grammar agreement, Mainland-vs-Taiwan phrasing in Traditional Chinese, and punctuation conventions. After final edits, `python .claude/skills/localize-language/scripts/verify_language.py` passed for `de_DE`, `it_IT`, `ja_JP`, `ko_KR`, `ru_RU`, and `zh_Hant_HK`. `scripts/Verify-Repository.ps1` passed all static checks (99 XML files, 446 VFS files, 94 replacements, 12 locale directories) and 18 Lua test suites before failing on `scripts/Test-ProductionQueue.lua` line 14 (pre-existing section marker mismatch from merged `beta` commit `a97b567`). In-game speech and screen checks in Civ VI remain untested.

## 2026-12-12

### City management tutorial

Added a first-open tutorial and Civilopedia entry in six languages. Revised the walkthrough to teach citizen locks, specialist slots, purchases and swaps directly on the map. It closes with how City management groups tiles by status and Yields ranks them by output. Repository verification passed. A mocked catalog check matched city management once and ignored district placement. In-game speech remains untested.

### City actions

City actions now share the unit action completion event. Manage city keeps focus on the list until WorldInput pushes city management. Corrected the English tile purchase tooltip. Repository verification passed. A mocked delayed mode change confirmed one activation and no intermediate map focus. In-game speech remains untested.

### Targeting confirmations

Kept the accessibility dialog above the targeting widget while the native mode exits after a regular or declare-war confirmation. WorldInput now lets the manager destroy the old mode once and releases the dialog afterward. Normal focus announcements remain enabled. Repository verification passed, including 169 UI layering assertions with mocked native callbacks. In-game speech remains untested.

### Unit actions

The game log showed the action list returning to GameView before WorldInput pushed the movement widget. All unit action rows now share a callback that keeps the list open until the new widget is pushed or WorldInput updates without a pending supported mode. Immediate panels such as View Abilities open first. Focus speech remains enabled.

Repository verification passed, including 49 unit browser and action assertions. Mocked mode events exercised two delayed modes, duplicate activation, immediate popups, normal map return and stale completion after reopening. The new behavior has not been tested in game.

## 2026-12-11

### Options

Removed repeated page titles from the six option lists and the Key Bindings tree. Removed the unused tree label from all six UI translations. A Lua check ran the page builder for all seven tabs with mock widgets and confirmed each list or tree retained its role without a label. Repository verification passed. In-game speech was not tested.

### City Details and Production

Removed the City Details tree label and changed the Production panel title to "Manage production for" followed by the selected city in all six UI translations. Tab and queue labels are unchanged. Repository verification passed. A Lua check confirmed the title for Bursa and Ankara and the fallback without a city. In-game speech was not tested.

### Religion screen

Moved religion progress and the Great Prophet instruction ahead of the pantheon name and effect. A focused Lua check confirmed the order and single name for Dance of the Aurora with and without a Prophet. Repository verification passed. The founded religion row now also uses My Pantheon. Three follow-up Lua checks covered both personal states and the generic Pantheon wording for other religions. Repository verification passed again. In-game speech was not tested.

### Nested widget labels

Gave nested controls distinct labels in menus, game setup, multiplayer, in-game screens and World Builder. Kept Available Pantheons on the list and used the native Choose Pantheon title for its panel. Updated all six UI translations and documented the [label convention](ui-manager.md#5-speech-model).

Repository verification passed. A separate Lua check confirmed the save tree labels for games, World Builder maps, tiled maps and configurations. No in-game speech check was performed.

### GameView and InterfaceMode speech

Muted the GameView and InterfaceMode roles. With global role speech enabled, the widget harness confirmed both labels remained audible without their roles and a button still announced its role. Repository verification passed. The user confirmed both changes in game.

### Documentation

Rewrote the [working instructions](../AGENTS.md) and retired the duplicate instructions. Split the project notes and API reference into [topic pages](index.md). Moved December game checklists alongside the relevant implementation notes. The [open work list](todo.md) tracks unresolved work separately.

Shortened the working instructions and moved screen replacement details into [architecture](architecture.md). Restored the player README and clarified that the player runs in-game tests. Checked local links, UTF-8 and the README against the committed version.

### Game testing

The user confirmed that everything works and closed all outstanding game checks, including online pause, nuclear results, rewards, popup focus, location speech, cinematic audio and anti-air combat. See [verification](verification.md). No new game session was run for this documentation change.

### Verification

At wrapup, repository verification passed again with the vanilla river fixture. The staged changes passed whitespace and UTF-8 checks.

Checked the index against all 84 Markdown pages in the docs folder, verified local links and compared the migrated notes and 43 previously unchecked checklist items with their originals. The full repository suite passed with the vanilla river fixture, 57 XML files, 392 VFS files, 94 replacements and 12 locale directories.
