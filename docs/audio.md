# Audio

[Documentation index](index.md)

## Sound

- `UI.PlaySound(soundKey)` — plays a UI sound effect
  - `"Main_Menu_Mouse_Over"` — standard hover sound

## CAI plot-based raw audio

- `CAI_AudioDefinitions.IsPositional` marks raw sounds that must be played through `CAIAudioManager:PlayAtPlot(...)` / `QueueSoundAtPlot(...)`; ordinary `Play(...)` / `QueueSound(...)` reject them so a plot-based handle cannot reuse stale plot parameters. `SCANNER_BEACON` resolves `UI/scanner_beacon.wav` under the `BEACONS` tag and is the first such definition. `CAI_AudioDefinitions.RelativePath` values are resolved beneath the `SOUNDS_ROOT` folder (`"sounds"`), a variable in `audioManager_CAI.lua`, so definition paths no longer include the `sounds/` prefix.
- Plot-based playback deliberately does not use the DLL spatialization system. The audio manager never enables sound spatialization and never sets source/listener position, direction, velocity, or attenuation model. There is no spatial initialization lifecycle. `WorldInput_CAI.lua` includes `hexCoordUtils_CAI` directly for the in-game plot math, while the shared audio manager and load-screen sounds continue initializing normally.
- `CAIHexCoordUtils.displacement(...)` applies nearest-map-wrap folding and odd-row half-column correction. `plotAudioParameters(...)` maps that displacement to ordinary per-handle properties using the Civ V beacon model: pan is `clamp(dcol / 12, -1, 1)`; pitch is one semitone per row capped at one octave through `2 ^ (clamp(drow, -12, 12) / 12)`; volume fades linearly from 1 to 0 over the requested maximum `Map.GetPlotDistance(...)`, defaulting to 30 hexes.
- `PlayAtPlot(soundId, sourcePlotOrId, options)` accepts a Plot or plot id. `options.ListenerPlot` may supply a Plot/id scan origin; otherwise the manager resolves the current CAI cursor live. `options.MaxDistance` overrides the 30-hex default. Active plot sounds recompute ordinary pan, pitch, and volume from live plot ids during the manager update. Queued plot sounds cache ids, not Plot objects, and resolve the default cursor listener at dispatch time.
- Unless `SkipIfPlaying` is explicitly requested, `PlayAtPlot(...)` stops an already-playing handle, applies the new plot's ordinary pan/pitch/volume after that stop, and then calls `PlaySound(...)`. The order matters because stopping may reset per-handle parameters.
- Effective plot volume is the game's live master-volume gain multiplied by the sound's base gain, live tag-setting volume, and current plot-distance gain. `SetSoundVolume(...)` changes the per-sound base gain, so later master, tag, or cursor updates preserve all four components.
- World Scanner item focus plays `SCANNER_BEACON` at the current item's plot, falling back to the current group's plot when needed. Direct item/group cycling, category focus, subcategory focus, search-result injection, and configured auto-focus categories share the same focus helper. Playback captures the current CAI cursor plot as an explicit listener before `ScannerAutoMoveCursor` can snap the cursor to the result, preserving the directional cue instead of immediately recentering it. Silent focus restoration during ordinary rebuild/resort does not replay the beacon.
- `ScannerBeaconEnabled` is a World scanner checkbox setting, enabled by default and sorted before the other scanner settings. `AudioTagVolume_BEACONS` is a 0–100 slider immediately after it and controls the inherited volume of the `BEACONS` audio tag. The shared scanner beacon helper reads the enabled setting live, so disabling it suppresses item-focus beacons, End-key beacon replays, and volume previews without suppressing scanner speech.
- When `AudioTagVolume_BEACONS` changes, World Scanner reapplies audio settings and previews `SCANNER_BEACON` with the source and listener both at the current cursor plot. This produces centered pan, neutral pitch, and full distance gain so the preview demonstrates only the newly selected tag volume.
- `CAIWorldScanner:SpeakCurrentDirection()` is the scanner End-key repeat path. After successfully speaking the current item's direction, it calls the same positional beacon helper so End repeats both the verbal and audio direction. An unavailable/plotless current item retains the existing unavailable speech without playing a beacon.

## CAI navigation wrap audio

- `CAIWidgetHelpers_Navigation.Navigate` can determine a real wrap by comparing the resolved visible-child index with the focused starting index. It emits `navigation_wrap` only after a wrapped focus move succeeds.
- `TabControlWidget:NextPage` / `PreviousPage` emit the same event when Ctrl+Tab page cycling crosses the first/last page boundary. Left/Right tab-strip wrapping uses the generic container path.
- `UIScreenManager:CreateWidget` installs the default event listener and plays raw audio definition `UI_MENU_WRAP` at half the live `UI_NAVIGATION` tag volume; widgets remain responsible only for reporting the navigation event.
- The non-widget world scanner reports category, subcategory, group, and item boundary crossings to the same `UIScreenManager:HandleNavigationWrap(...)` policy method. Initial group or item selection from index `0` is not a wrap.
