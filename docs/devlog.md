# Development log

## 2026-12-11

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
