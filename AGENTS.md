# Working instructions

- Work on `beta`. At wrapup, review and commit completed work, excluding unrelated edits and local settings. Merge into `main` or push only on explicit request.
- The user is a blind programmer who uses a screen reader. Be concise and avoid pipe tables.
- Start with [architecture](docs/architecture.md) and the relevant [topic](docs/index.md). For ongoing work, check [open work](docs/todo.md) and the latest [devlog](docs/devlog.md) entry.
- Use Windows PowerShell or cmd and full command names. Keep `decompiled/` read-only. Write UTF-8 and check for garbled text.

## Development

- Verify APIs and loading order against the relevant game, DLC or scenario Lua. Follow the [screen replacement rules](docs/architecture.md#screen-replacements) and check [bindings](docs/input.md) before changing input.
- Use live game data and native callbacks. Preserve loading, modal, transaction, tutorial and multiplayer restrictions. Allow interaction as soon as the game is ready.
- When modifying UI, follow the [UI manager](docs/ui-manager.md) conventions. Refresh changed controls in place, preserve focus by stable key and let the manager handle closure and focus speech.
- Use `Speak()` or `SpeakLines()` for [speech](docs/speech.md). Prefer native wording and [localize](docs/localization.md) all player-facing text.
- Run applicable [checks](docs/verification.md). Distinguish automated results, log observations and player confirmation. The user performs in-game tests.

## Documentation and releases

- Keep [readme.md](readme.md) for players. Keep implementation, controls, audits and tests together in one indexed page per topic under `docs/`. Document new or rebound controls in the same change.
- Record actual changes and verification in the devlog under one `## YYYY-MM-DD` per date, newest first, with `###` topic headings.
- At wrapup, consolidate player-visible changes in [Unreleased](changelog.md). Order nonempty sections Added, Changed, Fixed. Put removals under Changed. Use past tense for changes and present tense for current behavior.
- Version only on an explicit merge and push to `main`. Before 1.0.0, increment minor and reset patch. Sync metadata, date the release and retain an empty Unreleased section.
