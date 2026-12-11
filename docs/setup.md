# Development setup

Use 64-bit Windows and PowerShell. See [player installation](../readme.md) for the packaged mod.

## Local checkout

Check the Steam library for Civilization VI. The default game directory is `C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization VI`.

Before deploying, check whether the game's Mods directory already links to this checkout's [src](../src/) folder and exposes [CivViAccess.modinfo](../src/CivViAccess.modinfo). Linked Lua changes need no copy step. Avoid duplicate installations.

Follow [verification](verification.md) to build the local Lua interpreter and run checks. Use the fixture-free option when local game sources are unavailable.

The player runs in-game tests. For diagnostics, check `Lua.log`, `Modding.log` and `Database.log` under `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs`.

## References

- [Source layout](architecture.md) and [topic index](index.md)
- [Civ VI API documentation](Civ-6-Documentation/Civ6Docs.html) and [IDE helpers](civ6%20ide%20helpers/)
- [Input and safe bindings](input.md) and [UI manager](ui-manager.md)
