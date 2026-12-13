# Lenses

[Documentation index](index.md)

## Water availability and modal lenses

- Vanilla's settler lens calls `Map.GetContinentPlotsWaterAvailability()`, which returns four explicit plot lists in this order: fresh water, coastal water, no water, and cannot-settle / blocked. `MinimapPanel.lua` colors those arrays directly for the `WaterAvailability` lens, and `ModalLensPanel.lua` / `UnitPanel.lua` supply the localized meanings.
- For Maya (`TRAIT_CIVILIZATION_MAYAB`), vanilla collapses the first three settler-lens meanings into a single "valid settling location" bucket and keeps only the blocked bucket separate.
- The shared decompiled UI still uses that same `WaterAvailability` path with expansions enabled; I did not find an XP1/XP2 branch that adds loyalty or coastal-lowland buckets to `Map.GetContinentPlotsWaterAvailability()`.
- Rise and Fall / Gathering Storm do add extra settlement information, but not by changing the four water-availability color buckets:
  - `DLC/Expansion2/UI/Additions/SettlerInfluenceIconManager.lua` listens for `Hex_Coloring_Water_Availablity`, calls `Map.GetContinentPlotsLoyalty()`, and draws numeric loyalty-pressure icons on top of the active settler lens. Tooltip loc key: `LOC_SETTLER_LOYALTY_WARNING_TOOLTIP`.
    - The settler-lens loyalty overlay is not a named category set like fresh/coastal/no-water/blocked. Firaxis displays the exact `loyaltyVal` returned by `Map.GetContinentPlotsLoyalty()` on each plot, and the tooltip says that nearby cities would apply that many loyalty-per-turn to a new city settled there.
  - `DLC/Expansion2/UI/Additions/SettlerWarningIconManager.lua` also listens for `Hex_Coloring_Water_Availablity` and overlays hazard icons for floodplains, volcano risk, and XP2 coastal lowlands. The coastal warning comes from `TerrainManager.GetCoastalLowlandType(plot)` plus `GameInfo.CoastalLowlands()[...]`, not from the water-availability array.
  - Those overlays are independent of the separate XP1 loyalty lens in `MinimapPanel_Expansion1.lua`, which uses `UILens.SetActive("Loyalty")` and `pCity:GetCulturalIdentity()` pressure waves / flag markers for existing cities.
- CAI now exposes the current supported modal lens through a single dynamic scanner category in `src/UI/InGame/WorldScanner/WorldScannerCategory_activeLens.lua`:
  - active-lens detection is registry-driven through the actual minimap layer state (`UILens.IsLayerOn(...)` for hashes such as `Hex_Coloring_Water_Availablity`, `Hex_Coloring_Appeal_Level`, `Hex_Coloring_Continent`, `Hex_Coloring_Owning_Civ`, `Hex_Coloring_Government`, and XP2 `Power_Lens`), rather than hard-wiring scanner rebuild logic to the settler water layer
  - currently supported scanner-backed lenses are `WaterAvailability`, `Appeal`, `Continent`, `OwningCiv`, `Government`, `Tourism`, and XP2 `Power`
  - the settler implementation remains the richest one so far: subcategories are `Water availability`, `Loyalty`, and `Disasters`
  - appeal uses a single subcategory grouped into breathtaking, charming, average, uninviting, and disgusting
  - continent uses a single subcategory grouped by continent name
  - owning-civ uses stance subcategories `My`, `Neutral`, and `Enemy`, then groups within those by owner
  - government also uses stance subcategories `My`, `Neutral`, and `Enemy`, then groups scanner results by government type. Each item remains a separately zoned government + owning civ + owning city territory and retains that complete label. The reliable city lookup for arbitrary owned plots is `Cities.GetPlotPurchaseCity(plot)` with `Cities.GetCityInPlot(x, y)` as a city-center fallback
  - tourism follows `TourismBannerManager.lua`: it scans only the local player's purchased city plots and keeps only plots where `player:GetCulture():GetTourismAt(plotID) > 0`
  - each vanilla tourism banner is one scanner item under the `Tourism` subcategory. Groups mirror Firaxis' visual strength thresholds: `High` at `>= 16`, `Medium` at `>= 8`, and `Low` otherwise. Items state the tourism value, strength, and international-tourist count and are not duplicated into alternate city and strength views
  - XP2 power uses four simple subcategories derived from `PowerLensManager.lua`: `Power sources`, `Power range`, `Powered city plots`, and `Unpowered city plots`. It rebuilds from local-player cities only, matching the vanilla power lens
  - loyalty groups are keyed by exact loyalty-per-turn value and sorted highest to lowest through a scanner-core subcategory comparator hook
  - disaster groups currently mirror the visual overlay types: flood risk, volcano risk, and coastal lowland 1 / 2 / 3
- Gathering Storm coastal-lowland state is exposed separately through `TerrainManager.GetCoastalLowlandType(plotIndex)` and `GameInfo.CoastalLowlands()`. That is a distinct API path from the settler water-availability lens.
- Settler-lens cursor info omits coastal-lowland warnings: `PlotToolTip_CAI.lua` already includes `coastalLowland` in cursor movement speech. The Active Lens scanner retains its three coastal-lowland disaster groups.
- Minimap modal-lens ownership is split across files:
  - base `Assets/UI/MinimapPanel.lua` toggles `Religion`, `Continent`, `Appeal`, `WaterAvailability`, `Government`, `OwningCiv`, `Tourism`, and `EmpireDetails`
  - XP1 `DLC/Expansion1/UI/Replacements/MinimapPanel_Expansion1.lua` adds `Loyalty`
  - XP2 `DLC/Expansion2/UI/Replacements/MinimapPanel_Expansion2.lua` adds `Power`
- Scanner-friendly lens data paths confirmed during minimap investigation:
  - `Appeal` uses `Map.GetContinentPlotsAppeal()` for five explicit plot buckets: breathtaking, charming, average, uninviting, disgusting
  - `Continent` uses `Map.GetVisibleContinentPlots(continentID)` and `GameInfo.Continents[...].Description`
  - `Government` colors each city's purchased plots via `Map.GetCityPlots():GetPurchasedPlots(city)` and the owner's `player:GetCulture():GetCurrentGovernment()`
  - `OwningCiv` / political colors each city's purchased plots via `Map.GetCityPlots():GetPurchasedPlots(city)` and the owner's player color; XP1 modal-lens key adds a distinct free-city entry
  - `Loyalty` is expansion-only and city-based: `MinimapPanel_Expansion1.lua` uses `city:GetCulturalIdentity():GetConversionOutcome()` plus `GetCityIdentityPressures()` for rising / falling city markers and pressure waves, while settler-lens loyalty uses the separate plot API `Map.GetContinentPlotsLoyalty()`
  - `Power` is XP2-only and lives in `DLC/Expansion2/UI/Additions/PowerLensManager.lua`; it rebuilds from `city:GetPower()` using `GetPlotsCoveredByRegionalPower()`, `GetPlotsProvidingPower()`, `IsFullyPowered()`, and `Map.GetCityPlots():GetPurchasedPlots(city)`
  - `Tourism` uses `Assets/UI/WorldView/TourismBannerManager.lua`; per plot it reads `player:GetCulture():GetTourismAt(plotID)`, `GetTouristsAt(plotID)`, and `GetTourismTooltipAt(plotID)` and creates banners only for owned plots with tourism > 0. CAI mirrors each local-player banner once in the Active Lens scanner, groups it by the vanilla High/Medium/Low animation threshold, and uses the official tourism tooltip as the detailed on-demand explanation. Scanner and Space summaries use the compact order `tourism, strength, international tourists` without a banner header; an explicit lens-information request on a plot without a banner says so
  - `EmpireDetails` does not expose a unique plot-bucket API in `MinimapPanel`; the visible effect is largely city / district banner detail and district-banner reveal, so it is a weaker scanner target than the other modal lenses

## Empire lens

- The accessible lens list intentionally omits the Empire lens. Cursor plot information, banner readouts, and ordinary Scanner categories already expose its useful city, district, wonder, worked-territory, and ownership information; presenting it again as a lens would duplicate those paths. The Lenses article still includes an Empire chapter so the omission is explicit rather than appearing accidental.
