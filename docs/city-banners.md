# City banners

[Documentation index](index.md)

## Banner types and expansion data

- `WorldView/CityBannerManager.lua` owns the floating map banners for cities and city-linked districts:
- It creates two full city-center variants: `TeamCityBanner` for the local player and `OtherCityBanner` for everyone else, plus mini-banners for aerodromes, missile silos, encampments, and other districts.
- Core city-center visuals for both variants are city name, population number, population meter, defense strength, district and outer-defense health bars when relevant, majority-religion or pantheon icon, and player-color styling. Foreign-city banners also show the owner's civilization icon.
- The name line can carry situational markers: capital icon, trading-post icon, disabled trading-post icon, under-siege icon, occupied icon, insufficient-housing icon, insufficient-amenities icon, and city-state quest icon. The quest tooltip lists each active quest from that city-state.
- Local-player city banners additionally show production directly in the banner: current production icon, progress meter, turns-left label, tooltip text, and a clickable production button. Foreign-city banners keep some of those controls in XML but vanilla hides the owner-only production visuals.
- Population always shows as a large number. For the local player only, the banner also shows turns until growth or starvation, color-codes that turns label, and adds a tooltip with growth, stagnation, or starvation details plus food surplus.
- Defense info comes from the city-center district: defense strength number, garrison hit points, optional outer-defense hit points, and color-coded health bars. A city-range-strike button appears only for the local player when the city can currently perform a ranged strike.
- Religion has two layers. The normal banner can show a majority-religion icon or pantheon icon with a tooltip. When the religion lens is active, an attached religion panel appears under the banner with religion icons present in the city, conversion-turns status, a detailed follower list with pressure values, outgoing pressure, and a follower pie chart.
- CAI no longer requires that religion lens panel to be visibly open for banner speech. `CityBannerManager_CAI.lua` now falls back to live `city:GetReligion()` data for conversion turns, follower-pressure lines, and outgoing pressure when the vanilla religion detail panel is hidden.
- `AerodromeBanner` shows stationed aircraft as `current/max`, a capacity tooltip, and a dropdown list of air units with icon, uppercase name, and dimmed styling for units that cannot move. When the plot is only revealed, the count bar is hidden and the dropdown is disabled.
- `WMDBanner` is local-player-only and shows nuclear and thermonuclear stockpile counts plus strike buttons that are enabled only when the silo has valid targets.
- `EncampmentBanner` shows district defense strength, district hit points, optional outer-defense hit points, and a district ranged-strike button when usable by the local player.
- `DistrictBanner` is normally force-hidden and becomes visible through the city-details or empire-details lens. When shown it displays the district or wonder icon, an under-construction overlay if incomplete, and a tooltip with the district or wonder name plus description.
- CAI now ignores that lens-only force-hide for `BANNERTYPE_OTHER_DISTRICT` when resolving banner info reads. For accessibility reads, generic district name/type/construction/description can be spoken even with the lens off, as long as the underlying mini-banner instance exists and the plot is not fully hidden by fog.
- Expansion 1 (`DLC/Expansion1/UI/CityBanners/CityBannerManager.lua`) keeps the base city-center and mini-banner inventory, but adds loyalty and governors to city-center banners:
  - A governor status widget in `CityStatusStack` with governor portrait/fill art, tooltip, turns-left label, and ambassador count.
  - A loyalty flyout under the city banner with a compact bar and an expanded panel. The compact panel shows owner civ icon, most-influential civ icon, a loyalty pressure icon, and a loyalty fill meter.
  - The expanded loyalty panel adds a loyalty percentage label plus per-source breakdown widgets for population pressure, governors, happiness, other modifiers, city-state bonus, and free-city bonus, and an `IdentityBreakdownStack` of detailed influence lines.
  - Expansion 1 also replaces the old center-row production display with `CityStatProduction` in the city status stack for city-center banners, alongside the population and governor widgets.
- Expansion 2 (`DLC/Expansion2/UI/CityBanners/CityBannerManager.lua`) keeps the Expansion 1 loyalty/governor city-center additions and adds:
  - Two new improvement mini-banner types: `BANNERTYPE_MOUNTAIN_TUNNEL` and `BANNERTYPE_QHAPAQ_NAN`, each rendered as a small icon-only improvement banner with the improvement-name tooltip.
  - A new `CityDetailsEffects` stack and `CityDetailEffect` instances at the top of the city banner. Firaxis marks this in code as the XP2 difference for the power menu.
  - New `CityInfoType` and `CityInfoCondition` instance managers in the city info row, including rising/falling condition overlays. These are the extra icon/condition slots Expansion 2 adds around the city name for city detail summaries.
- Click behavior is important for accessibility parity: clicking your own city banner selects the city, clicking a met major civ banner opens diplomacy, clicking a met city-state banner opens the city-state panel, clicking during trade-route mode sets that city as the destination, and clicking local mini-banners selects their district or triggers unit or strike actions.
- CAI extends vanilla through the wildcard include file `src/UI/inGame/CityBannerManager_CAI.lua` and exposes `CAI.Info:RequestCityBannerInfo(requestedKeys)` for on-demand cursor reads.
- The banner reader tracks the current cursor plot from `LuaEvents.CAICursorMoved`, resolves the active live city or mini-banner for that plot, and only speaks banner-backed information.
- Dedicated city-banner bucket actions are `CityBannerReadIdentityStatus`, `CityBannerReadGrowthInfluence`, `CityBannerReadReligion`, and `CityBannerReadDiplomacy`.
- The input-action bucket mapping is table-driven in `CityBannerManager_CAI.lua`, with separate `city` and `district` key lists so bucket order and banner-type variants can be edited in one place.

## City Banner XP1 / XP2

- `Civ6Common.lua` exposes `IsExpansion1Active()` and `IsExpansion2Active()`, and CAI can include it directly in in-game UI helpers when behavior needs to branch on Rise and Fall / Gathering Storm.
- Base `CityBannerManager.lua` stores local-city growth and production speech data on top-level controls such as `m_Instance.CityPopulation`, `m_Instance.CityProduction`, `m_Instance.CityPopulationMeter`, and `m_Instance.CityProductionMeter`.
- Expansion 1 and Expansion 2 move those reads into stat-row instance managers instead: `m_StatPopulationIM` allocates a `CityStatPopulation` row whose tooltip lives on `FillMeter`, and `m_StatProductionIM` allocates a `CityStatProduction` row whose tooltip lives on `Button` and whose progress meter lives on `FillMeter`. CAI hotkey reads must support both layouts.
- Expansion 1 and Expansion 2 also move governor info into `m_StatGovernorIM`, with governor detail tooltips on each row `FillMeter`.
- Expansion 1 and Expansion 2 shift city-state quest / trading-post status and city effect icons into instance-manager rows: `m_DetailStatusIM` for status icons such as quests and trading posts, and `m_DetailEffectsIM` for effects such as siege, occupied, housing, amenities, and XP2 power.
- `CityBannerManager` expansion loyalty data can be rebuilt from live `city:GetCulturalIdentity()` calls without the loyalty lens. Useful methods are `GetLoyalty()`, `GetMaxLoyalty()`, `GetLoyaltyPerTurn()`, `GetPotentialTransferPlayer()`, `GetPlayerIdentitiesInCity()`, and `GetIdentitySourcesBreakdown()`.
- Expansion loyalty mini-panel control names are stable enough for CAI tree labels/tooltips: `LoyaltyInfo.LoyaltyPercentageLabel`, `PopulationTop`, `GovernorTop`, `Happiness`, `OtherTop`, `CityStateTop`, `FreeCityTop`, and `IdentityBreakdownStack`.
- GS power banner text can be mirrored from `city:GetPower()` with vanilla loc keys. Firaxis uses `GetFreePower()`, `GetTemporaryPower()`, `GetRequiredPower()`, `IsFullyPowered()`, and `IsFullyPoweredByActiveProject()` together with `LOC_CITY_BANNER_POWERED_CITY`, `LOC_CITY_BANNER_POWERED_CITY_FROM_ACTIVE_PROJECT`, and `LOC_CITY_BANNER_UNPOWERED_CITY`.
