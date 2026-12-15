# Civilization VI Accessibility Installer

A small Windows installer for Civilization VI Accessibility Integration.

## Version detection

The installed version is read directly from:

`Documents\My Games\Sid Meier's Civilization VI\Mods\CivVi-Accessibility-Integration\CivViAccess.modinfo`

The installer reads the root Mod element's version attribute. The ZIP contains `Mods/CivVi-Accessibility-Integration`, `Text/LocalizationDatabase_Data.sql` and the native runtime under `Base/Binaries/Win64Steam`. Epic uses the user folder ending in ` (Epic)` and the `Win64EOS` binary directory. The manifest records the selected mode, game directory and [language registration](../docs/localization.md#unofficial-language-registration-czech-cs_cz) for updates and removal.

Published release versions are also read from `src/CivViAccess.modinfo` at each GitHub release tag, so Git tags are not treated as the authoritative version source.

## Changes since installed version

The installer retrieves published GitHub releases, compares their modinfo versions with the installed modinfo version, and displays the combined release notes for every newer release.

## Build

```powershell
dotnet publish CivVIAccessInstaller.csproj -c Release
```
