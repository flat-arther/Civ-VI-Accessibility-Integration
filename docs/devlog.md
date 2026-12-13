# Development log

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
