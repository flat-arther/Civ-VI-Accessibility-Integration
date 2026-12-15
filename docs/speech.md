# Speech and the native CAI bridge

[Documentation index](index.md)

## CAI Custom API

### CAI (C++ bridge)

- `CAI.output(text, interrupt)` — sends text to screen reader. Always use `Speak()` wrapper instead.
- `CAI.onCharInput` — callback property. Assign a `function(char)` to receive raw character input. Called by the engine when a character key is pressed (operates alongside the regular input system). Return true to consume.
- `CAI.enableCharInput(bool)` — enables or disables the character input callback.
- `CAI.IsGameWindowFocused()` — returns whether the Civ VI game window is currently focused. CAI raw-audio code can combine this with `Options.GetAudioOption("Sound", "Mute Focus")` to suppress custom sounds while the game is unfocused or minimized.

## Speak(text, interrupt)

Wrapper for `CAI.output`. Use this for all TTS output.

- `ProcessText(text, tidy)` (in `src/UI/shared/textProcessing.lua`, formerly `ProcessIcons` in `iconsProcessing.lua`) is the single text-filtering entry point for speech. It resolves/strips bracket tokens (`[COLOR]`, `[NEWLINE]`, `[ICON_...]`), transliterates common accented Latin characters and ligatures to ASCII when `Locale.GetCurrentLanguage().Type` identifies an English display language, and finally applies an ASCII-safe whitespace/comma tidy-up. `Speak()` calls it by default; the edit-box `SetText` path calls it with `tidy=false` to preserve multi-line layout. Individual screens must not strip tags or normalize whitespace themselves. All whitespace handling uses explicit ASCII byte sets (`[ \t\r\n]`), never `%s`/`%S`, which are locale-sensitive and corrupt UTF-8 byte `0xA0` under Simplified Chinese.

## macOS

On the Mac the same `CAI` speech functions are implemented by the native layer, which speaks through VoiceOver (opt-in), a Prism plugin backend or its own system voice. See [macOS](macos.md#speech).
