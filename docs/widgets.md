# Widget behavior and historical API notes

[Documentation index](index.md)

GameView and InterfaceMode announce their labels on focus and suppress their roles even when role speech is enabled globally.

Use the [current UI manager API](ui-manager.md) and [Lua annotations](../src/ideHelpers.lua) for implementation. Earlier examples below use retired names such as CreateUIWidget and Treeview. New code uses CreateWidget and the class-based framework.

## Table sorting and navigation

- `DataTableWidget:_SortRows()` must branch explicitly on `SortAscending`. The compact expression `ascending and comparison < 0 or comparison > 0` is invalid for this purpose because, when ascending is true, Lua allows either comparison direction to return true. That violates `table.sort`'s ordering contract and makes every ascending table sort inconsistent.
- Every sortable `DataTable` column supplies `sortAscendingDescription` and `sortDescendingDescription` localization tags describing the actual player-facing order. Active headers append semantic wording such as `A to Z`, `nearest first`, `ready first`, or `strongest first` instead of exposing the implementation terms ascending and descending. Companion sort dropdowns are generated from those same column descriptions wherever the alternate view shares both sort directions; fixed-direction dropdowns state their actual direction explicitly.
- `DataTableWidget` reserves Shift+Home and Shift+End for moving to the first and last visible column on the focused row. The same bindings apply to header and data rows; plain Home/End remain first/last data-row navigation in the current column.

## Historical tree navigation

- CAI `Treeview` / `TreeviewItem` widgets:
  - `Treeview` provides shared Left/Right/Return bindings. Right expands the focused node or moves to its first child; Left collapses the focused node or moves to its parent; Return toggles the focused node.
  - Screens should not add their own expand/collapse bindings. Use `TreeviewItem.OnToggleExpanded` to synchronize vanilla visual state when expansion changes.
  - `TreeviewItem:GetValue()` announces `LOC_CAI_TREEVIEW_EXPANDED`, `LOC_CAI_TREEVIEW_COLLAPSED`, and `LOC_CAI_TREEVIEW_ITEM_COUNT` for expanded nodes.

## Historical widget identifiers

- CAI widgets require an id at construction: `mgr:CreateUIWidget(id, type, props)`.
  - Use stable semantic ids or focus keys for widgets that need direct lookup, for example `yield:economy`.
  - Use `mgr:GenerateWidgetId("CAIScreenWidgetType")` for repeated rows/items that must be unique but do not need stable lookup.
  - Widget ids are expected to be globally unique among live widgets.
  - `widget:GetId()` returns the widget id assigned at construction.
  - `widget:GetChildById(id, recurse)` returns a direct child by id, or recursively searches descendants when `recurse` is true.
  - `mgr:GetWidgetById(id, recurse)` returns the live widget or nil, searching from the active stack root backward.
  - `mgr:RemoveFromStack(id)` closes and destroys a pushed stack-root widget by id.
  - `mgr.CAISettings.ValidateWidgetIds = true` enables attachment-time duplicate-id warnings for debugging without adding normal runtime lookup-table state.

## Edit boxes

- Shared UI-manager edit-box note: `EditBoxWidget` now exposes `CommitOnFocusLeave` and defaults it to `true` for writable `AlwaysEdit` parity. StagingRoom chat, `UI/inGame/ChatPanel_CAI.lua`, and the CAI end-game chat in `UI/inGame/EndGameMenu_CAI.lua` all set it to `false` so leaving the input field does not auto-send or auto-commit partially typed chat; Enter remains the explicit send path.

## CAI shared dropdown focus restoration

- Dropdown option rows use the widget-owned focus key `<dropdown focus key or id>:option:<index>`, preferring the dropdown's stable `FocusKey` over its runtime `Id`. This distinction matters in `HostGame.lua`, where parameter dropdowns have generated widget IDs on every rebuild but stable `param:<parameter id>` focus keys; using the generated ID makes refresh restoration miss and fall back by path, which can announce a bare numeric option label. Building any focus path to a dropdown descendant silently opens its dropdown ancestor, matching the manager's existing behavior for descendants of collapsed trees and submenus. During `CaptureFocusKey` / `RestoreFocus`, this preserves the open dropdown and option position across passive parent-list refreshes such as staging-room player-state updates and Play By Cloud HostGame parameter refreshes.
- Dropdown commit is distinct from passive refresh: it must write through the selected value before closing so the closed control reads live state, but the setter may synchronously rebuild while focus remains on an option. During `Commit(...)`, `FocusRestoreKeyOverride` makes capture prefer the outer dropdown's stable key while the setter and `value_changed` handlers run. The rebuild therefore restores to the closed replacement dropdown instead of reopening the option row; ordinary passive refresh still restores inside an open dropdown.

## Tab-control initial focus setting (2026-09-21)

- `FocusTabStripOnFirstEntry` is a default-disabled UI checkbox in `settings_CAI.sql`. `TabControlWidget:GetDefaultChild()` uses `CAIWidgetHelpers_Navigation.DefaultChild` when enabled: child 1 is the strip, and the manager's existing child/key cache restores subsequent focus. History is per widget instance, not persisted per screen. Explicit descendant focus and directional Tab/Shift+Tab entry retain their existing behavior. No vanilla API or input bindings change.
- `SimplifyTreeNavigation` is a default-disabled UI checkbox. When enabled, shared Tree Right and Enter expand the focused item and focus its first visible child in one press; pressing either key on an already expanded item enters its first child. An item with an `activate` listener keeps its screen-specific Enter action. Left from a child focuses and collapses its parent. Left on a focused expanded item still collapses that item. The parent collapse emits the ordinary `collapsed` event for screen visual synchronization, while focus speech announces the collapsed parent once. The default mode retains separate Right expand/descend presses and Enter toggle behavior.
- `SpeakTreeItemCount` is a default-enabled UI checkbox. The shared `TreeItemWidget` value getter returns only `LOC_CAI_TREEVIEW_EXPANDED` when this setting is disabled, or appends the visible-child count through `LOC_CAI_TREEVIEW_ITEM_COUNT` when enabled, in either navigation mode. Simplified Right and Enter call `Expand(false, true)` to keep the `expanded` event but skip the immediate expansion announcement before focusing the first child. Normal focus on an expanded item still announces its value. Collapsed-state speech remains. No vanilla keys or controls are involved.

## Descriptor and column contracts (2026-10-04)

- CityBannerManager and PlotToolTip expand ordered descriptor arrays using strings, conditional `when(context)`, a single `key`, or nested `keys`. The first applicable field wins (`key` before `keys`); duplicates and encounter order are intentional. Only plot descriptors resolve named `bucket` readers. Missing optional definitions/groups contribute no keys; predicate/reader errors must propagate. Banner city/district/barbarian-clan selection stays screen-owned.
- Accessible sort menus share column metadata but not policy: diplomacy action view lists descending first; city-states/ribbon/action view use NEWLINE separators; other reviewed menus use comma-space. Natural order is `{column=nil, ascending=false}` where offered, except Quick Deals uses `{column="natural", ascending=true}`; Better Reports and Extended Policy Cards omit natural order.
- Great People/global resources prefer `sortLabel` over `header`; other reviewed menus use `header`. Global resources selects columns 1, 3 and 4 onward explicitly; Heroes includes every declared column. Unit browser tests `sortKey ~= nil`, whereas most menus test truthiness. Policies omit the already-grouped type column; Better Reports city-states omit category. Keep these choices at the callers.
- Column lookup returns the first matching key by identity, or nil; Extended Policy Cards instead falls back to its first column. Cell readers, game-record resolution, comparator/tie-break rules, defaults, dropdown synchronization and widget focus remain screen-owned. No game API or key-binding changes are required for this extraction.
