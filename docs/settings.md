# Settings

[Documentation index](index.md)

## Options

Each tab page announces its title. The settings list or Key Bindings tree keeps its role and omits the page title so it is heard only once when entering the page.

### Options (global)

- `Options.GetAppOption(category, key)` — reads an app-level option
- `Options.SetAppOption(category, key, value)` — writes an app-level option
- `Options.GetUserOption(category, key)` — reads a user-level option
- `Options.SetUserOption(category, key, value)` — writes a user-level option
- `Options.SetGraphicsOption(category, key, value, flag)` — writes a graphics option
- `Options.SetAudioOption(group, key, value, flag)` — writes an audio option
- `Options.GetAvailableDisplayAdapters()` — returns table of GPU names
- `Options.GetAvailableDisplayModes()` — returns table of `{Width, Height, RefreshRate}`
- `Options.SaveOptions()` — persists all options to disk
- `Options.RevertOptions()` — reverts to last saved state
- Vanilla `Assets/UI/Options.lua` treats the five audio volume sliders (`MasterVolSlider`, `MusicVolSlider`, `SFXVolSlider`, `AmbVolSlider`, `SpeechVolSlider`) as normalized continuous controls: it seeds them with `slider:SetValue(option / 100.0)` and writes back with `Options.SetAudioOption(..., value * 100.0, 0)`. There is no Lua-side step-count setup for those sliders, so CAI mirrors should use a `0.0..1.0` range rather than integer `0..100` percent steps.
- CAI raw audio is outside the game's normal audio buses, so `CAIAudioManager` reads `Options.GetAudioOption("Sound", "Master Volume")`, normalizes the stored `0..100` value to `0..1`, and uses it as the common base gain for every mod sound. The manager detects live master-volume changes in `Update()` and reapplies the effective gain to loaded handles.

## Platform

`CAI_Settings.Platform` is `Any` (the default), `Windows` or `Mac`. `CAISettings.GetDefinitions()`, which builds the settings tree, returns only rows for `Any` and the running build (`IsMacBuild()`). The only platform-specific row so far is the Mac's `SpeakThroughVoiceOver` in the Speech section; see [macOS](macos.md).

## Configuration identity

Configuration persistence note: `CAI.GetConfigValue(section, key, defaultValue)` and `CAI.SetConfigValue(section, key, value)` treat the section and key together as the persisted configuration identity. `CAISettings` passes each `CAI_Settings.Section` as the section and `SettingId` as the key. Moving a row to another section therefore leaves its old value under the former section and makes the new section read the row's default unless an explicit migration is implemented.

## Navigation and audio preferences

The former Navigation settings section is split into `Cursor`, `WorldScanner`, and `Events`. Cursor owns cursor audio, coordinates, and zone announcements; WorldScanner owns every scanner preference including `ScannerBeaconEnabled`; Events owns visibility-change and unit-movement announcements.

`cursorAudio_CAI.lua` listens for `LuaEvents.CAISettingsChanged`. When `AudioTagVolume_CURSOR` changes, cursor audio reapplies settings to the loaded handles, stops its active tags, and plays `CURSOR_GRASS` as a clean volume preview. The preview uses normal tag playback, so the cursor-audio enabled setting and window-focus mute policy still apply.
