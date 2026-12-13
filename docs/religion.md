# Religion

[Documentation index](index.md)

## Belief selection and founding

After choosing a pantheon and before founding a religion, the first row announces progress toward a religion, the next step for earning or using a Great Prophet, then the pantheon name and effect once. The row says My Pantheon both before and after founding a religion. Other religions use Pantheon. The widget supplies the row position.

- `ReligionScreen.lua` / `ReligionScreen.xml` (decompiled/Assets/UI/):
  - Mainline base, Rise and Fall, and Gathering Storm all register the same `ReligionScreen` context. Base `Assets/UI/InGame.xml`, XP1 `DLC/Expansion1/UI/InGame.xml`, and XP2 `DLC/Expansion2/UI/Replacements/InGame.xml` each declare `<LuaContext ID="ReligionScreen" FileName="ReligionScreen" Hidden="1"/>`; there is no separate XP1/XP2 religion-screen replacement in the decompiled UI mirror.
  - Mainline base, Rise and Fall, and Gathering Storm also keep the same standalone `PantheonChooser` context. `Assets/UI/InGame.xml` registers `<LuaContext ID="PantheonChooser" FileName="PantheonChooser" Hidden="1"/>`, and there is no separate XP1/XP2 pantheon-chooser replacement in the decompiled UI mirror.
  - Opening path is split across three vanilla entry points:
    - `LaunchBar.lua` opens `PantheonChooser` instead of `ReligionScreen` when the local player can found a pantheon and has none yet; otherwise it raises `LuaEvents.LaunchBar_OpenReligionPanel()`.
    - `NotificationPanel.lua` routes both choose-pantheon and choose-religion notifications into the religion flow (`OpenPantheonChooser` for pantheon, `OpenReligionPanel` for religion).
    - `PantheonChooser.lua` closes after founding the pantheon, then immediately raises `LuaEvents.PantheonChooser_OpenReligionPanel()` so the full religion screen opens next.
  - `PantheonChooser.lua` / `PantheonChooser.xml` (decompiled/Assets/UI/Choosers/) is a separate compact left slide-out chooser:
    - `PantheonChooserSlideAnim` slides a 495px-wide panel in from the left.
    - Top panel: decorative religion frame plus either the generic `Choosing a Pantheon` title or a selected-belief summary card.
    - Body panel: one scrollable vertical stack of pantheon belief buttons; each row is a large card with icon, uppercase belief name, and wrapped description.
    - Bottom drawer: `Found this Pantheon` confirm button plus `Reselect Pantheon` clear-selection button.
    - Interaction model: single-select only. Clicking a belief highlights it and reveals the confirm drawer; clicking the selected summary card or the reset button clears the selection; Escape or the close button closes the chooser.
    - Confirm path: `ConfirmPantheon()` submits `PlayerOperations.FOUND_PANTHEON`, closes the chooser, then raises `LuaEvents.PantheonChooser_OpenReligionPanel()` to open the full religion screen.
  - The religion screen is a single stateful popup that swaps whole-page containers on one shared context. `ViewMyReligion()` is the state router and chooses among:
    - `WorkingTowardsPantheon()`
    - `WorkingTowardsReligion()`
    - `ChooseReligion()`
    - `SelectPantheonBeliefs()`
    - `SelectReligionBeliefs()`
    - `ConfirmPantheonBeliefs()`
    - `ConfirmReligionBeliefs()`
    - `ViewReligion(religionType)`
    - `ViewAllReligions()`
  - XML top-level sections are:
    - `WorkingTowards`: progress/instructions before founding
    - `SelectBeliefs`: choose beliefs for a pantheon or first-time religion founding
    - `AddBeliefs`: add beliefs to an existing founded religion
    - `ChooseReligion`: icon-grid religion picker plus optional custom-name edit box
    - `ViewReligion`: one religion detail page with beliefs, pantheon, unit icons, and city table
    - `ViewAllReligions`: scrollable multi-card summary of every founded religion
  - Tab strip behavior:
    - Tabs are rebuilt every open from live religion state.
    - First tab is always the local player's current religion/pantheon state (`My Religion` or `My Pantheon`).
    - One tab is added for each founded non-pantheon religion other than the player's own.
    - Final tab is `All Religions` only when at least one religion has been founded.
    - When tabs do not fit, middle religion tabs collapse to icon-only buttons and expose the religion name by tooltip instead of visible text.
  - `ViewReligion(...)` is the main sighted-information page. It shows:
    - Religion identity block: large icon, religion name, founder civ, holy city, dominant-city count
    - Unit icon strip: all religious-strength units the local player can own/build in the current ruleset, including scenario-added units; the count badge shows how many are owned, and alpha dimming indicates none owned
    - Pantheon summary block: pantheon icon plus full belief description
    - Beliefs list: unlocked beliefs first, then gray `Locked belief` placeholders up to `NUM_MAX_BELIEFS` (4)
    - Cities table: city name, follower counts for each founded religion, and the active pantheon belief description for that city
    - City filter pull-down with two modes: cities following the selected religion, or cities where the religion is merely present
  - `ViewAllReligions()` is not interactive beyond scrolling; it renders one card per founded religion with religion icon, founder, dominant-city count, and a compact list of equipped beliefs.
  - `ChooseReligion()` uses a grid of clickable religion icons (`ReligionOption` instances). Selecting one updates the big preview icon/title on the left and may enable a custom-name `EditBox` when `RequiresCustomName` and `CAPABILITY_RENAME` are both true.
  - Belief-picking behavior:
    - Available beliefs are displayed as large button rows with icon, uppercase name, and description.
    - Clicking a belief disables its source row and adds it to the selected-beliefs list.
    - When the player has no equipped religion beliefs yet, vanilla forces the first pick to be a follower belief before broader religion beliefs become available.
    - Confirm/reselect buttons swap in only after the required number of beliefs is selected.
    - Pantheon founding is single-belief-only in both the standalone chooser and the religion-screen pantheon state.
  - Input/lifecycle:
    - Escape closes the popup.
    - The screen is a low-priority popup queued at the current parent, not a full hard modal over everything.
    - `Events.BeliefAdded`, `PantheonFounded`, and `ReligionFounded` refresh the screen, except during the short post-confirm blocking-state window guarded by `m_isConfirmedBeliefs`.
  - Scenario exceptions:
    - `DLC/PolandScenario/UI/ReligionScreen.lua` and `DLC/VikingsScenario/UI/ReligionScreen.lua` each ship their own full `ReligionScreen.lua` copy, including pantheon-selection states (`SelectPantheonBeliefs`, `ConfirmPantheonBeliefs`) and `FOUND_PANTHEON` handling inside the full-screen religion UI rather than the standalone chooser.
    - `DLC/Indonesia_KhmerScenario/UI/Replacements/ReligionScreen_Indonesia_KhmerScenario.lua` is only a thin wrapper around base `ReligionScreen` that overrides `AddLockedBeliefs`; it does not replace the pantheon-founding interaction model.
  - Accessibility-shape implication: this is fundamentally a tabbed multi-state information-and-picker screen, not one flat list. CAI should preserve the state model and expose explicit widgets for tab strip, current page body, religion icon grid, belief lists, and the per-city follower matrix rather than flattening everything into one monolithic reader.
  - CAI's current `GetSetupState()` deliberately exposes only founding a religion after a pantheon exists and adding beliefs to an existing religion. It never returns the legacy in-screen `PANTHEON` state, because mainline pantheon selection belongs to the standalone `PantheonChooser`. Religion Screen tutorials must therefore begin with religion founding or enhancement and must not instruct players to select a pantheon there.
