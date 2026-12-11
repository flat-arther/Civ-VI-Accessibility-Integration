# Great people

[Documentation index](index.md)

## Great People Popup

- CAI formats the read-only Great Person biography edit box with the shared
  sentence-based, 75-character-target line splitter. Existing biography
  paragraph boundaries remain boundaries, and long sentences remain intact.

- Base popup files are `decompiled/Assets/UI/Popups/GreatPeoplePopup.lua` and `.xml`.
- The popup is opened from the Launch Bar via `LuaEvents.LaunchBar_OpenGreatPeoplePopup`, from the notification center via `LuaEvents.NotificationPanel_OpenGreatPeoplePopup`, and from the `ToggleGreatPeople` input action handled in `LaunchBar.lua`.
- Base game tabs are `Great People` and `Previously Recruited`. The popup uses `CreateTabs(...)`, but its own input handler only consumes `Escape`; all per-item interaction in the Lua file is wired through mouse callbacks (`Mouse.eLClick`) on the tab buttons and row controls.
- When opened from a `CLAIM_GREAT_PERSON` notification, the popup explicitly selects the `Great People` tab.
- The `Great People` tab is a horizontally scrolling strip of one card per currently available Great Person candidate. If any candidate is currently recruitable, the popup auto-scrolls to the first recruitable card on open or refresh.
- Each Great Person card contains:
  - class name, individual name, era, portrait, passive/active effect list
  - a `Biography` button that swaps the card into a biography view populated from Civilopedia history loc keys
  - a `Recruit progress` section with one collapsed local-player row plus expandable rows for all alive major players
  - per-player progress rows formatted as `current points / recruit cost`, with a progress bar and a tooltip containing that player's per-turn rate for the class
  - contextual action buttons: `Recruit`, `Pass`, `Gold patronage`, `Faith patronage`
  - a red `Cannot Recruit` label when `Game.GetGreatPeople():GetEarnConditionsText(...)` returns a restriction string
- Recruit / pass / patronage actions call `UI.RequestPlayerOperation(...)` and immediately close the popup.
- CAI Great Person tree rows bind Enter to the live Recruit action and Delete to the live Pass action. When Recruit is unavailable, Enter speaks the local player's localized progress row instead. The shortcut availability checks mirror the contextual buttons, including capability and read-only state.
- CAI's Great People tab defaults to a sortable comparison `DataTable`; Alt+2 selects the original detailed tree and Alt+1 returns to the table. The profile-global internal `UI/GreatPeopleViewMode` setting remembers `table` or `tree`, with missing and invalid values falling back to table. Civilization/player ids are stable row keys, while one dynamic column per current timeline entry uses its Great Person class id as stable identity so focus survives replacement of one individual by the next person in that class.
- The first table column identifies each civilization, keeps the local civilization first in natural order, and preserves vanilla's anonymous `Unmet Player` labels. Every Great Person column header contains that person's live name, class, era, passive and active effects, action charges and usage requirements, plus any local earn restriction; biography remains exclusively in the existing read-only edit box. Data cells contain that civilization's `PointsTotal / RecruitCost` and `PointsPerTurn`, and each Great Person header sorts the civilization rows by raw points for that class.
- Great People sort speech uses `A to Z` / `Z to A` for Civilization and `lowest progress first` / `highest progress first` for each class column. The alternate tree dropdown uses the shorter class name with the same direction description, while the table header retains the detailed person header.
- Great People table actions are column-directed rather than row-directed. The table does not register `row_activate`: Enter, Space, and Delete bubble from a data cell to table-level bindings, which resolve `GetFocusedColumn()` and apply Recruit/progress speech or Pass to that column's person. Sortable headers consume Enter/Space before they can bubble, the Civilization column has no person action, and `cell_focus_enter` updates the contextual Recruit, Pass, patronage, and biography controls from the focused Great Person column regardless of the civilization row.
- The `Previously Recruited` tab switches to a vertical history table showing earn date, Great Person, claimant civ/leader, and passive/active ability summaries.
- The popup listens for `Events.GreatPeoplePointsChanged` and refreshes live while open, and closes automatically on hotseat turn end.
- Expansion behavior is additive through the wildcard include at the bottom of `GreatPeoplePopup.lua`:
  - `Expansion1` overrides the gold / faith patronage tooltips when the player is not allowed to patronize with that yield (`IsNoPatronageWith(...)`).
  - `Expansion2` overrides `IsReadOnly()` so the popup becomes read-only during an active World Congress session.
  - `Babylon Heroes` adds a third `Heroes` tab instead of replacing the existing tabs. The screen title/tooltip become `Heroes & Great People`, and the extra tab is driven by `GreatPeopleHeroPanel.lua/.xml`.
- The Babylon `Heroes` tab reuses the same horizontal card metaphor but swaps in hero-specific controls:
  - hero portrait, stats, abilities, commands, status
  - `Look At` button for the current hero or origin city
  - `Civilopedia` button
  - `Faith Recall` button when the claimed local hero is dead and recall is allowed
  - hidden speaks as its own `Hidden: ...` line
  - gone speaks as its own `Gone: ...` line
- CAI's Heroes tab defaults to a sortable `DataTable` and remembers `table` or `list` in the profile-global internal `UI/GreatPeopleHeroesViewMode` setting. Hero-class index is the stable row/focus key. Columns are Name, Status, every field returned by `GetHeroUnitStats()` (Lifespan, BaseMoves, Combat, RangedCombat, and Range), Charges, Passive abilities, and Commands. Numeric columns retain resolved zeroes and sort nil-last; the final two cells contain every localized name and description and sort by entry count. Only discovered heroes are included. Status sorting uses five explicit numeric bands: discovered but unclaimed; recruited by the local player and alive; recruited by the local player and deceased; recruited by another player and alive; and recruited by another player and deceased. Ownership is present in the visible status as `you`, a known civilization, or the anonymous unknown-player fallback, so the sort introduces no hidden distinction. The reverse direction reverses all five bands.
- The alternate Heroes list retains the composite hero label and complete stats/abilities/commands tooltip. It has one list-only sort dropdown generated from the table column metadata and no filter. Table headers and the dropdown share the selected sort. Alt+1 selects the table and Alt+2 selects the list. Enter/Space preserves the vanilla Look At hero/origin-city action, Shift+Enter opens the Hero unit Civilopedia entry, and the existing contextual Recall with Faith button remains after either view.
- `GreatPeopleHeroPanel.lua` runs in the child context loaded by `ContextPtr:LoadNewContext("GreatPeopleHeroPanel", ...)`, so its global `RecallHero(...)` is not callable from a `GreatPeoplePopup_*` wildcard file. A parent-context recall action must reproduce vanilla's request: resolve the hero's current origin city, close through `LuaEvents.GreatPeopleHeroPanel_Close`, look at that city, and send `CityManager.RequestCommand(city, CityCommandTypes.PURCHASE, parameters)` with the hero unit hash, `STANDARD_MILITARY_FORMATION`, and the Faith yield index.
