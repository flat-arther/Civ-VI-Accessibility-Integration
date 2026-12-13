# Installed game Lua comparison, 2026-11-07

No CAI compatibility change is required by the observed Lua differences.

## Scope and verification

- Installed game: `C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization VI`.
- Steam appmanifest reports build `26407122`, last updated `2026-11-06 01:46:52 UTC`.
- Compared every installed `.lua` file recursively against the corresponding baseline file: `decompiled/Assets` maps to installed `Base/Assets`, and `decompiled/DLC` maps to installed `DLC`.
- Both sides contain 646 Lua files with identical relative path sets. SHA-256 confirms 641 identical files and five changed files. No added or removed Lua files; no additional line-ending-only differences.
- `decompiled/mods` and `decompiled/Sid Meier's Civilization VI SDK Assets` are outside the installed-game baseline and were excluded.
- Exact unified diff: [game-lua-update-2026-11-07.diff](game-lua-update-2026-11-07.diff). Left side is the baseline; right side is the installed game.

## Changes and mod impact

- `Assets/UI/FiraxisLive/FiraxisLiveMessaging.lua`: one blank line added after the defines heading. No behavior change; CAI does not replace this script.
- `Assets/UI/InGame.lua`: one blank line added after `GetMessageType()` in `OnInputHandler`. No behavior change. CAI imports its own `UI/inGame/InGame.lua`; no update needs merging from this base script. Expansion variants are unchanged.
- `Assets/UI/Popups/AdvisorPopup.lua`: the diagnostic `print("Context "..tostring(isContextVisible).." advisor "..tostring(isAdvisorVisible).." meta "..tostring(isMetaVisible))` was removed from `IsBlockingInput()`. Input-blocking logic and return value are unchanged. CAI includes the native script and wraps `ShowAdvisorPopup`; its hooks remain valid. The only observable difference is removal of that Lua.log output.
- `Assets/UI/TutorialUIRoot.lua`: `if #m_queue > 0 then` became `if 0 < #m_queue then` in `DeActivateItem`. These conditions are equivalent. CAI includes the native tutorial script; its hooks and input gating are unaffected by this change.
- `DLC/Expansion2/UI/Additions/WorldCongressBetweenTurns.lua`: one blank line moved from below `RELOAD_ID` to below the include block. No behavior change. CAI includes this script and wraps `OnShow`/`OnHide`; those functions and event contracts are unchanged.

## Limits

This is a comparison against the current local baseline, not a reconstructed official previous build. Baseline provenance is not sufficient to attribute each difference specifically to the latest Steam update; local baseline edits could also account for differences.

No runtime compatibility regression is indicated by these Lua changes. Game executables, native API implementation, XML, databases, assets and other non-Lua files were not compared. The game was not launched, so this does not establish compatibility with changes outside Lua. No mod runtime code or baseline files were changed.


## Installed Lua audit (2026-11-07)

- Installed Steam build `26407122` versus the local `decompiled/Assets` and `decompiled/DLC` baseline: all 646 installed Lua paths match; SHA-256 confirms 641 identical and five changed files. Three differences are blank-line formatting (`FiraxisLiveMessaging`, base `InGame`, XP2 `WorldCongressBetweenTurns`); `AdvisorPopup.IsBlockingInput` loses a debug print; `TutorialUIRoot.DeActivateItem` reverses the equivalent comparison `#m_queue > 0` to `0 < #m_queue`. No callback, input, event or API contract changes were found. Existing CAI imports/wrappers require no adaptation for these differences.
- Full scope, baseline provenance limits and exact diff: `docs/game-lua-update-2026-11-07.md` and its linked `.diff`. Non-Lua/native changes and in-game behavior were not checked.

## Outcome

- Installed Lua update audit (2026-11-07): build `26407122` versus local decompiled game baseline covers all 646 Lua files; 641 SHA-256 identical, five changed, none added/removed. Only whitespace, one removed advisor debug print and an equivalent tutorial comparison differ; no CAI code adaptation needed. Report and exact patch: `docs/game-lua-update-2026-11-07.md`. Non-Lua/native changes and game runtime were not tested. No implementation or new game-test requirement created.
