# Compatibility

[Documentation index](index.md)

## Epic Games Store build differences

The Epic build ships an OLDER game version than Steam and omits the online 2K Challenge / Game-of-the-Month system. This matters because the mod ships Steam-based full copies of front-end/shared screens but replaces only the Lua context (not the XML), so on Epic the Steam Lua runs against Epic's older XML/runtime. Findings from diffing the Epic base `UI/` folder against the Steam `Base/Assets/UI` install:

- Every **in-game** replaced screen is byte-identical Epic vs Steam. Only front-end/shared full-copy screens diverge.
- `MainMenu.xml` on Epic omits ALL Challenge carousel controls (`ChallengeStack`, `ChallengeIndicatorStack`, `ChallengeContainer`, `ChallengeScroll`, `ChallengeLButton`, `ChallengeRButton`) and both instance templates (`CarouselEntry`, `CarouselEntryIndicator`). The Steam-based Lua's `InstanceManager:new(..., Controls.ChallengeStack)` at load and its per-frame `OnUpdate` carousel block index nil controls → aborts the menu. CAI gates all carousel logic behind `m_hasChallengeCarousel = Controls.ChallengeStack ~= nil`. (Separate pre-existing Epic issue: Epic's MainMenu.xml also omits the `<MakeInstance Name="PopupDialog"/>`, handled by the `Controls.PopupRoot` guard that builds the instance via `ContextPtr:BuildInstance`.)
- The `Challenges` Lua global's presence on Epic is unconfirmed; guard it (`Challenges ~= nil`) or gate on challenge data (`g_CurrentRuleset.ChallengeIds`, which is nil on Epic).
- Three newer Lua APIs are used by Steam's Lua but avoided by Epic's vanilla (Epic uses older equivalents), so likely absent on Epic — feature-detect and fall back: `UI.GetNetworkVersion` → `UI.GetAppVersion`; `Events.SetGameEntryMethod` (launch telemetry) → skip; `HallofFame.GetLocalizedVictoryTypeText(name)` → `LocalizeAndSetText(name)`.
